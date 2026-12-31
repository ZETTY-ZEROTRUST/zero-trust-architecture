# ZETTY 로컬 런타임 설계

![C2 실행 서비스와 연결 경계](architecture/c2-compose-containers.png)

[C4 아키텍처 목차](architecture/README.md) · [Compose 실행·검증](../compose/README.md)

## 서비스와 네트워크

| 경계 | 서비스와 통신 |
| --- | --- |
| `zetty-policy-finance` 기본 네트워크 | Nginx가 `backend:80`에 API를 전달한다. Backend는 `postgres:5432`와 `redis:6379`에 접속한다. |
| `zetty-monitoring` 기본 네트워크 | Alloy와 Grafana가 `loki:3100`에 연결한다. UBA 확장을 올리면 Worker도 이 네트워크에서 Loki tail에 접속한다. |
| 공유 `zetty-grafana-proxy` | 두 프로젝트의 Nginx와 Grafana를 연결한다. Nginx는 `/grafana/`를 `grafana:3000`에 전달한다. |
| 내부 `uba_database` | UBA Worker와 전용 `uba-db` 사이의 JDBC 연결에 사용한다. |
| `uba_pgadmin` 및 루프백 포트 | 분석 DB의 호스트 접속을 제공한다. 기본 `127.0.0.1:25432`를 사용한다. |

Nginx의 호스트 포트는 기본 `127.0.0.1:8080`이다. 업무 PostgreSQL과 Redis는 개발자 접속용으로 각각 `15432`, `6379`를 루프백에 공개한다. 업무 DB와 UBA DB는 각각 독립된 PostgreSQL 컨테이너와 볼륨을 사용한다. 연결 경계와 볼륨 분리는 동일 개발 호스트의 장애를 격리하지는 않는다.

브라우저 업무 권한은 Backend의 세션·CSRF·인가 검사가 결정한다. Grafana는 자체 로그인과 접근 권한을 사용한다. 개발 Compose는 Nginx에서 로컬 HTTP로 제공하며, Loki의 인증은 개발 설정에서 비활성화되어 있다. 다이어그램의 분리는 로컬 구성의 책임을 설명한다.

## 로그 파일과 Loki 스트림

| 생성 주체 | `${ZETTY_LOG_ROOT}` 아래 경로 | Loki의 `service` / `stream` |
| --- | --- | --- |
| Nginx | `nginx/access.jsonl` | `zetty-nginx` / `access` |
| Backend | `backend/zetty-security.log` | `zetty-backend` / `security` |
| Backend | `backend/zetty-backend.log` | `zetty-backend` / `operations` |
| UBA Worker | `uba/zetty-operations.log` | `zetty-uba` / `operations` |
| UBA Worker | `uba/zetty-detection.log` | `zetty-uba` / `detection` |

생산자는 자신의 마운트 경로에 쓰고 Alloy는 같은 호스트 경로를 읽기 전용으로 연다. 접근·보안·UBA 파일은 줄 단위로 읽고 Backend 텍스트 운영 로그만 ISO 시각 기준 멀티라인 처리한다. 최대 128줄 또는 1초 대기 제한이 적용된다. 모든 소스는 `loki.write.local`로 전달한다.

Alloy의 파일 읽기 위치는 `alloy_data` 볼륨에 저장한다. `tail_from_end=false`라 새로 발견한 파일에 사용 가능한 위치 기록이 없으면 파일 앞부분부터 읽을 수 있다. Loki 쿼리의 시간은 현재 설정에서 수집 시각을 사용한다. Nginx `time`과 Backend·UBA의 로그 시각은 본문에 보존된다.

## 요청 ID와 주소의 해석

- Backend가 생성한 `X-Request-ID`를 Nginx가 업스트림 응답 헤더에서 읽어 `request_id`로 기록한다. Backend 응답이 없는 접근이나 Grafana 요청은 Nginx의 `edge_request_id`를 사용해 추적한다.
- `peer_ip`는 Nginx가 관측한 직접 연결 상대 주소다. Docker나 WSL 경유 시 실제 브라우저 출발지와 다를 수 있다. `forwarded_claim`은 클라이언트가 보낸 `X-Forwarded-For` 원값이며 검증되지 않은 주장이다.
- Nginx의 API 경로는 표준 전달 주소 헤더와 클라이언트의 요청 ID 헤더를 제거한다. 관측 주소와 주장값은 각각 `X-Zetty-Observed-Peer`와 `X-Zetty-Forwarded-Claim`으로 Backend에 제공한다. 이 값은 로그 관측에 사용한다.
- 요청 ID·주소·세션 정보는 Loki 로그 본문 필드로 다룬다. 스트림을 구분하는 라벨은 `service`와 `stream`이다. 앱 요청량은 Backend의 `HTTP_ACCESS`를 기준으로 센다.

[한 건의 요청을 추적하는 시퀀스](architecture/request-log-flow.png)

## UBA와 Grafana 알림

UBA Worker는 Loki에서 Backend의 `security` 스트림을 구독해 세션별 5초 창을 만든다. 옵션으로 전일 KST의 단기 집계에서 일일 작업을 등록한다. Jev가 켜진 경우 Worker는 선점한 작업의 최소 행동 집계로 판정을 요청하고 자체 PostgreSQL에 결과를 저장한다.

처리 결과는 운영 로그에서 조회하며, DB에 커밋된 의심 세션은 전용 WARN으로 남는다. [알림 규칙](../compose/monitoring/grafana/alerting/uba.yaml)은 `zetty-uba/detection`에서 `ANOMALY_DETECTED`, `SUSPICIOUS`, `alertSchemaVersion="2"`를 만족하는 최근 5분의 이벤트를 센다. Grafana는 20초 간격으로 평가하고 값이 0을 넘으면 추가 대기 시간 없이 경보 조건을 만족한다. 운영 INFO 로그는 Explore에서 별도로 본다. 외부 통지는 별도 연락처와 알림 정책 설정이 필요하다.

판정 커밋, WARN 파일 쓰기, Alloy 수집, Loki 저장, Grafana 평가가 각각 다른 단계다. 알림을 검증할 때는 먼저 탐지 파일과 Loki에서 해당 `jobId`를 확인한다. 의심 판정은 관제 검토 기준이며 Backend의 세션 차단은 이 운영 경로의 범위 밖이다.

## 저장과 보존

| 저장 위치 | 용도 |
| --- | --- |
| `postgres_data`, `uba_postgres_data` | 업무·분석 PostgreSQL의 데이터 디렉터리 |
| `alloy_data`, `loki_data`, `grafana_data` | 파일 읽기 위치, Loki 파일 저장소, Grafana 상태 |
| `${ZETTY_LOG_ROOT}` | Nginx, Backend, UBA가 기록한 호스트 로그 |

Loki는 로컬 파일 시스템과 TSDB v13을 사용한다. 24시간은 인덱스 주기이며 보존 정책은 별도로 168시간이다. Loki 보존 기간과 호스트 로그 파일 보존은 독립적이다. Nginx 접근 파일의 회전은 Compose에 포함되어 있지 않다. Redis의 별도 명명 볼륨과 백업 정책도 이 Compose에는 정의되어 있지 않다.

로그 공유와 상태 볼륨 배치는 [피드줍줍 로그 모니터링 구축기](https://yeong0jae.tistory.com/43)를 참고했다. ZETTY의 실제 통신 경로와 마운트는 저장소의 Compose 파일을 기준으로 한다.

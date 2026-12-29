# ZETTY 로컬 런타임 설계

## 서비스 배치

```text
브라우저 → Nginx 127.0.0.1:8080
             ├─ /api/... · /swagger-ui/... · /v3/api-docs → Spring Boot :8082
             │                            ├─ PostgreSQL :15432
             │                            └─ Redis :6379
             └─ /grafana/ → Grafana :3000 (Docker 내부) → Loki

Nginx 접근 로그 ─┐
Spring 운영 로그 ├─→ Alloy → Loki
Spring 보안 로그 ─┘
```

[런타임 Compose](../compose/dev/compose.yaml)는 PostgreSQL·Redis·Nginx를 관리한다. 현재 Spring Boot는 WSL이나 IntelliJ에서 `SERVER_PORT=8082`로 별도 실행한다. PostgreSQL은 업무 데이터를, Redis는 로그인 세션을 관리한다. Nginx는 API와 Swagger 요청을 Spring에, `/grafana/` 요청을 Grafana에 전달한다. 인증·권한·소유권 검증은 Spring이 담당한다.

[모니터링 Compose](../compose/monitoring/compose.yaml)의 Alloy는 두 서비스가 쓰는 로그를 읽고 Loki에 전송한다. Grafana는 Loki를 조회한다. Nginx와 Grafana는 공유 네트워크 `zetty-grafana-proxy`로 연결한다. Grafana는 모니터링의 기본 네트워크로 Loki를 조회한다. 브라우저는 Nginx의 `/grafana/` 경로를 사용하고, Alloy는 공용 호스트 로그 파일을 읽는다.

## 로그 계약

| 생성 주체 | 호스트 로그 경로 | 기록 범위 |
|---|---|---|
| Nginx | `${ZETTY_LOG_ROOT}/nginx/access.jsonl` | Nginx 요청 ID, Spring 응답의 요청 ID, Nginx가 관측한 연결 상대 주소, 메서드, 상태, 처리 시간 |
| Spring | `${ZETTY_LOG_ROOT}/backend/zetty-backend.log` | 일반 운영 로그 |
| Spring | `${ZETTY_LOG_ROOT}/backend/zetty-security.log` | HTTP 접근과 인증·인가·세션 이벤트를 담은 구조화 로그 |

Spring의 `RequestLoggingFilter`가 생성한 ID는 MDC의 `request_id`와 응답의 `X-Request-ID` 양쪽에 들어간다. Nginx는 Spring 응답 헤더를 읽어 같은 `request_id`를 기록한다. `edge_request_id`는 Nginx가 생성한 별도 값으로, 백엔드 응답 헤더를 받지 못한 경우에도 프록시 요청을 식별할 수 있다. Grafana 요청도 Nginx 접근 로그에 기록되며 Spring 요청 ID 대신 `edge_request_id`로 식별한다.

Nginx의 `peer_ip`는 Nginx가 본 직접 연결 상대 주소다. Docker와 WSL을 경유하면 브라우저 출발지와 다를 수 있다. Nginx 접근 로그에는 원본 경로, 쿼리, 쿠키, 본문을 기록하지 않는다. 경로 분석에는 Spring의 `uriPattern`을 사용한다. Alloy의 `service`와 `stream`은 라벨로, 요청 ID·IP·세션 키는 로그 본문 필드로 다룬다.

## 파일과 보관

서비스는 각자 로그 디렉터리에 쓰고 Alloy는 읽기 전용으로 마운트한다. Alloy의 읽기 위치, Loki 데이터, Grafana 상태는 각각 영속 볼륨에 둔다. Loki의 초기 보관 기간은 7일이다. Nginx의 호스트 접근 로그는 별도의 파일 회전 정책이 필요하며 압축된 과거 로그의 소급 수집은 별도 검증 범위다.

## Spring 컨테이너로 전환할 때

추후 Spring 서비스를 런타임 Compose에 추가하면 Spring에 `SERVER_PORT=80`을 지정하고 호스트 포트 매핑 없이 같은 네트워크에 연결한다. Nginx의 `ZETTY_BACKEND_UPSTREAM`을 `backend:80`으로 바꾼다. 브라우저에 안내하는 API와 Swagger 주소는 Nginx의 8080을 사용한다. 컨테이너 내부 Spring은 PostgreSQL과 Redis에 같은 네트워크의 서비스 이름을 사용해 연결한다. 호스트 로그 디렉터리의 `backend/`를 컨테이너의 로그 경로에 쓰기 가능하게 마운트하고 실행 계정의 권한을 확인한다. Alloy는 같은 호스트 파일을 계속 읽는다.

UBA Worker는 후속 단계에서 Loki의 최근 이벤트를 세션별로 집계하는 방향이다. 대기 상태·재시도·판정 관리와 실제 차단 검증은 별도 범위다. 현재 연결을 확인하는 기준과 명령은 [Compose 실행 문서](../compose/README.md)에 있다.

## 수집 설정과 참고 사례

피드줍줍의 구축기에서 로그 생산자와 Alloy가 파일을 공유하고 Loki 데이터와 Grafana 상태를 영속화하는 구성을 참고했다. 피드줍줍은 WAS와 모니터링을 서로 다른 EC2에 배치해 모니터링 앞에 Nginx를 뒀다. ZETTY 로컬에서는 Alloy·Loki·Grafana가 한 Compose 네트워크를 사용하므로 Alloy와 Grafana가 서비스 이름으로 Loki에 연결한다. 런타임의 Nginx는 Spring과 Grafana에 요청을 전달하고 접근 로그를 남긴다. [피드줍줍 로그 모니터링 구축기](https://yeong0jae.tistory.com/43)

| 로그 형식 | Alloy 처리 |
|---|---|
| Nginx 접근 및 Spring 보안 JSON | 한 줄을 한 이벤트로 읽는다. 원문의 요청 ID와 시각은 보존하고, JSON 필드는 Grafana에서 조회할 때 파싱한다. |
| Spring 일반 운영 텍스트 | 현재 로그의 ISO 시각을 이벤트 시작점으로 인식한다. 예외의 스택 트레이스를 직전 줄과 묶고, 최대 128줄 또는 1초 단위로 블록을 제한한다. |

Loki의 시간 범위 조회에는 Alloy가 부여한 수집 시각을 사용한다. Spring의 `@timestamp`·`occurredAt`과 Nginx의 `time`은 원문으로 보존한다. 후속 분석에서 사건 시각과 수집 시각을 구분할 수 있다. [Alloy 파일 수집 설정](https://grafana.com/docs/alloy/latest/reference/components/loki/loki.source.file/) · [Alloy 멀티라인 처리](https://grafana.com/docs/alloy/latest/reference/components/loki/loki.process/#stagemultiline)

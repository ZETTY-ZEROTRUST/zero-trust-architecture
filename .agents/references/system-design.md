# ZETTY 로컬 인프라 작업 기준

## 현재 구조

이 저장소는 개발용 Compose, Nginx 라우팅, Alloy 수집, Loki 저장, Grafana 조회와 경보 설정을 소유한다. 실제 변경 범위는 [Compose 실행 문서](../../compose/README.md), [런타임 설계](../../docs/local-runtime-design.md), [C4 다이어그램](../../docs/architecture/README.md)을 기준으로 확인한다.

| 경계 | 책임 |
| --- | --- |
| 개발 런타임 | Nginx, Java Backend, Redis 세션, 업무 PostgreSQL |
| 모니터링 | Alloy, Loki, Grafana 및 외부 공유 프록시 네트워크 |
| UBA 확장 | Java UBA Worker, 분석 PostgreSQL과 내부 DB 네트워크 |

Backend는 업무 API·인가·업무 스키마, UBA는 로그 소비·집계·판정과 분석 스키마를 각각 소유한다. 로그는 공유 파일에서 Alloy로 전달되고, UBA는 Loki의 Backend 보안 스트림을 구독한다. Jev 호출은 설정을 켠 UBA에서 수행한다. UBA 경보를 Backend의 인가 결정이나 세션 차단과 동일하게 설명하지 않는다.

## 변경과 검증

- 중첩 체크아웃을 포함해 실제 작업 저장소와 Compose 빌드 경로를 확인한다. 기존 비밀값, 영속 볼륨과 사용자 편집을 보존한다.
- HTTP 경로는 Nginx와 Grafana의 서브패스 설정을, 서비스 연결은 Compose의 서비스 이름·네트워크·포트를 대조한다.
- 포트 노출, 읽기 전용 로그 마운트, 파일 위치 유지, Loki 스트림과 보관 설정을 바꿀 때 실제 소비자 설정까지 확인한다.
- `request_id`는 같은 HTTP 요청의 로그를 대조한다. 관측 상대 주소와 클라이언트의 전달 주소 주장값을 구분한다. 요청 ID·주소·세션 ID를 Loki의 적재 분류 라벨로 확장하지 않는다.
- 로그 적재, 작업 저장, 모델 판정, 탐지 WARN, Grafana 알림을 각각 검증한다. 정상 HTTP 응답이나 Health UP을 탐지 결과의 증거로 사용하지 않는다.
- 문서 변경은 PlantUML 렌더링, 설정 대조, 로컬 링크 검사로 검증한다. 승인된 런타임 검증에서만 Docker 실행·DB 데이터 변경·유료 API 호출을 한다.

## 저장소 경계

[Backend](https://github.com/ZETTY-ZEROTRUST/backend/tree/develop)의 인증·인가와 보안 로그 계약, [UBA Analyzer](https://github.com/ZETTY-ZEROTRUST/uba-analyzer/tree/develop)의 수집·판정·DB 계약을 각 저장소에서 읽는다. 로컬 체크아웃이 있으면 작업 트리의 설정을 우선 확인한다. 참조용 원본 저장소는 읽기 전용으로 다룬다. Git 브랜치·커밋·푸시를 실제로 수행하는 범위는 사용자 지시를 따른다.

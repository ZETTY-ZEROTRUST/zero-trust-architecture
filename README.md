# ZETTY 로컬 인프라

브라우저는 Nginx를 통해 Spring Boot와 Grafana에 접속한다. PostgreSQL은 업무 데이터를 저장하고 Redis는 로그인 세션을 관리한다. Alloy가 Nginx와 Spring 로그를 읽어 Loki에 전송하면 Grafana의 Explore에서 같은 요청을 찾아볼 수 있다.

| 구성 | 위치 | 로컬 진입점 |
|---|---|---|
| Nginx · PostgreSQL · Redis | [런타임 Compose](compose/dev/compose.yaml) | Nginx `127.0.0.1:8080`, PostgreSQL `127.0.0.1:15432`, Redis `127.0.0.1:6379` |
| Alloy · Loki · Grafana | [모니터링 Compose](compose/monitoring/compose.yaml) | Grafana `http://127.0.0.1:8080/grafana/` |
| Spring Boot | 별도 `backend` 저장소에서 실행 | WSL·IntelliJ 실행 시 `8082`, Swagger `http://127.0.0.1:8080/swagger-ui/index.html` |

- [기동 및 요청 추적 검증](compose/README.md)
- [런타임 설계와 컨테이너 전환](docs/local-runtime-design.md)
- [커밋 규칙](COMMIT_CONVENTION.md)

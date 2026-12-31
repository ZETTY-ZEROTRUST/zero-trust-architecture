# ZETTY 로컬 인프라

정책금융 Backend와 UBA Analyzer를 로컬 Docker Compose에서 실행하고, Nginx로 요청을 받으며 Alloy·Loki·Grafana로 접근과 판정 로그를 관찰한다. Backend는 인증·인가와 업무 데이터를 소유한다. UBA는 별도 PostgreSQL에 분석 작업과 판정 이력을 저장한다.

![ZETTY 로컬 인프라 C2](docs/architecture/c2-compose-containers.png)

## Compose 구성

| 구성 | 파일 | 실행 서비스 |
| --- | --- | --- |
| 업무 런타임 | [`compose/dev/compose.yaml`](compose/dev/compose.yaml) | Nginx, Java Backend, PostgreSQL, Redis |
| 모니터링 | [`compose/monitoring/compose.yaml`](compose/monitoring/compose.yaml) | Alloy, Loki, Grafana |
| UBA 확장 | [`compose/monitoring/uba.compose.yaml`](compose/monitoring/uba.compose.yaml) | Java UBA Worker, 전용 PostgreSQL |

개발 런타임과 모니터링은 별도 Compose 프로젝트다. Nginx와 Grafana는 공유 네트워크 `zetty-grafana-proxy`로 연결한다. UBA 확장은 모니터링 Compose와 함께 읽는다. Jev 판정과 일일 검토는 각각 설정을 켰을 때 실행된다.

## 로컬 접속점

| 접속 목적 | 기본 주소 |
| --- | --- |
| Backend API와 활성화된 Swagger | `http://127.0.0.1:8080` · Swagger `/swagger-ui/index.html` |
| Grafana | `http://127.0.0.1:8080/grafana/` |
| 업무 PostgreSQL | `127.0.0.1:15432` |
| Redis | `127.0.0.1:6379` |
| UBA PostgreSQL · 확장 실행 시 | `127.0.0.1:25432` |

API와 Grafana의 브라우저 진입점은 Nginx다. Backend 컨테이너의 `80`, Grafana의 `3000`, Loki의 `3100`은 컨테이너 내부 포트다.

## 문서

| 주제 | 위치 |
| --- | --- |
| 구성과 책임 경계 | [PlantUML C1~C4, 요청 추적 시퀀스](docs/architecture/README.md) |
| 실행·정상 요청 검증 | [Compose 실행 안내](compose/README.md) |
| 포트·네트워크·볼륨·알림 | [로컬 런타임 설계](docs/local-runtime-design.md) |
| 커밋 규칙 | [COMMIT_CONVENTION.md](COMMIT_CONVENTION.md) |

[Backend 저장소](https://github.com/ZETTY-ZEROTRUST/backend/tree/develop) · [UBA Analyzer 저장소](https://github.com/ZETTY-ZEROTRUST/uba-analyzer/tree/develop)

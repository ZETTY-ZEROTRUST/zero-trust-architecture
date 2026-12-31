# 로컬 Compose 실행

명령은 이 저장소의 `compose/` 디렉터리에서 실행한다. 기존 워크스페이스에서는 `~/projects/zetty/zero-trust-architecture/zero-trust-architecture/compose`다. Backend와 UBA의 Docker 빌드 경로는 이 중첩 배치에서 형제 저장소를 참조한다.

| 구성 | 목적 |
| --- | --- |
| [`dev/compose.yaml`](dev/compose.yaml) | 업무 PostgreSQL·Redis·Backend·Nginx |
| [`monitoring/compose.yaml`](monitoring/compose.yaml) | Alloy·Loki·Grafana |
| [`monitoring/uba.compose.yaml`](monitoring/uba.compose.yaml) | 모니터링 프로젝트에 선택적으로 추가하는 UBA Worker와 전용 PostgreSQL |

## 1. 환경과 로그 경로 준비

[개발 환경변수 예시](dev/.env.example)를 기준으로 `dev/.env`에 실제 값을 설정한다. `ZETTY_LOG_ROOT`는 Docker 호스트에서 사용할 절대 경로다. `ZETTY_DB_PASSWORD`는 업무 DB에 초기화된 `zetty_admin` 계정의 실제 비밀번호와 일치해야 한다. 기존 PostgreSQL 볼륨의 비밀번호는 Compose 설정을 바꾸는 것만으로 변경되지 않는다.

같은 파일에 `ZETTY_AUDIT_HMAC_SECRET`과 `ZETTY_GRAFANA_PASSWORD`를 설정한다. 로그 루트 아래에 `nginx/`, `backend/`, `uba/` 디렉터리를 만들고 생산자가 해당 디렉터리에 쓸 수 있도록 준비한다. 여기서 `uba/`는 모니터링 Compose의 Alloy가 읽기 전용으로 참조하므로 기본 모니터링을 실행할 때도 준비해 두는 편이 명확하다.

개발 Compose의 보호정보 키는 합성 데이터용이다. 이미 다른 키로 만든 합성 데이터가 있다면 [Backend 시드 안내](https://github.com/ZETTY-ZEROTRUST/backend/blob/develop/scripts/README.md)의 적용 조건과 검증 절차를 먼저 확인한다.

## 2. 개발 런타임과 모니터링 실행

```bash
docker network inspect zetty-grafana-proxy >/dev/null 2>&1 ||
  docker network create zetty-grafana-proxy

docker compose --env-file dev/.env -f dev/compose.yaml config --quiet
docker compose --env-file dev/.env -f monitoring/compose.yaml config --quiet

(cd ../../../backend && bash gradlew :bootstrap-app:bootJar)
docker compose --env-file dev/.env -f dev/compose.yaml up -d --build backend nginx
docker compose --env-file dev/.env -f monitoring/compose.yaml up -d
```

기존 업무 DB와 기존 볼륨을 그대로 사용하는 실행 순서다. 상세 경로와 포트는 [런타임 설계](../docs/local-runtime-design.md)에 있다.

## 3. 선택 사항 · UBA 실행과 로컬 DB 확인

`uba-analyzer/.env`를 준비하고 실제 모델을 호출할 때만 `TYPESAFE_API_KEY`에 키를 설정한다. 부트스트랩 스크립트는 UBA 쪽 `.env` 파일이 있는지 기본 기동에서도 검사한다. 의존성이 캐시에 준비돼 있으면 `--offline bootJar`로 실행 JAR를 빌드하고, 로컬 분석 DB 비밀번호 파일을 최초 한 번 만들며, 모니터링과 UBA의 합성 Compose를 실행한다.

```bash
bash monitoring/up-uba.sh
```

기본 기동 상태에서는 Jev 판정과 일일 검토 스케줄이 비활성화된다. 실제 판정을 실행할 때 `UBA_JEV_ENABLED=true`로 스크립트를 호출한다. 일일 작업이 필요하면 별도로 `UBA_DAILY_ENABLED=true`를 함께 설정한다. 새 분석 DB 볼륨의 최초 실행은 스키마를 초기화한다. 기존 DB에서 일일 분석을 켜기 전에는 [UBA 스키마 문서](https://github.com/ZETTY-ZEROTRUST/uba-analyzer/blob/develop/docs/uba-database.md)의 날짜 고유 인덱스 적용 상태를 확인한다.

pgAdmin에는 호스트 `127.0.0.1`, 기본 포트 `25432`, 데이터베이스 및 사용자 `zetty_uba`를 입력한다. 비밀번호는 로컬 `monitoring/.uba-db.env`의 `ZETTY_UBA_DB_PASSWORD`를 사용한다. 포트는 `ZETTY_UBA_DB_PORT`로 조정할 수 있다.

## 4. 정상 요청과 Grafana 확인

- Grafana는 [Nginx의 /grafana/](http://127.0.0.1:8080/grafana/)로 접속한다. `/grafana/api/health`로 기본 연결을 확인할 수 있다.
- Swagger는 `ZETTY_SWAGGER_ENABLED=true`일 때 [Swagger UI](http://127.0.0.1:8080/swagger-ui/index.html)에서 연다. 가입·로그인 같은 POST 요청은 같은 브라우저에서 `GET /api/v1.0/auth/csrf`로 받은 값을 `X-CSRF-TOKEN`에 넣는다. 로그인 뒤 POST 전에는 토큰을 다시 받는다.
- [정상 로그 확인 도구](dev/smoke_normal_logging.py)는 게이트웨이에 CSRF 조회 요청 한 번을 보내고 HTTP 상태와 `X-Request-ID`를 출력한다.

```bash
python3 dev/smoke_normal_logging.py
```

Grafana Explore의 `ZETTY Loki` 데이터소스에서 표시된 요청 ID를 조회한다.

```logql
{stream=~"access|security"} | json | request_id="확인한_요청_UUID"
```

같은 ID로 Nginx 접근 행과 Backend의 `HTTP_ACCESS` 행이 보이면 프록시와 앱의 로그가 연결된 것이다. 실제 요청이 없다면 시간 범위와 Alloy 볼륨을 확인한다. UBA는 `{service="zetty-uba",stream="operations"}`에서 저장된 정상 판정을, `{service="zetty-uba",stream="detection"}`에서 의심 WARN을 확인한다. Alerting의 `UBA suspicious verdict`는 탐지 스트림의 조건에 맞는 이벤트만 평가한다.

## 중지

```bash
# Backend와 Nginx만 중지
docker compose --env-file dev/.env -f dev/compose.yaml stop nginx backend

# UBA 확장을 올린 환경이면 Worker와 분석 DB를 별도로 중지
docker compose --env-file dev/.env --env-file monitoring/.uba-db.env \
  -f monitoring/compose.yaml -f monitoring/uba.compose.yaml stop uba uba-db

# 기본 모니터링 중지
docker compose --env-file dev/.env -f monitoring/compose.yaml stop
```

기존 데이터와 정지한 서비스의 볼륨은 유지된다. 필요 시 이름과 상태는 각 Compose의 `ps`에서 확인한다.

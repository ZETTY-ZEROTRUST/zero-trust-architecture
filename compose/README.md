# 로컬 Compose 실행

`compose/dev/compose.yaml`은 기존 PostgreSQL과 Redis에 Nginx를 더한 런타임이다. `compose/monitoring/compose.yaml`은 Alloy, Loki, Grafana를 실행한다. 명령은 이 저장소의 `compose/` 디렉터리에서 실행한다.

## 환경 준비

두 Compose는 같은 `dev/.env`를 읽는다. [환경변수 예시](dev/.env.example)를 `dev/.env`로 복사하고 실제 로그 경로와 Grafana 비밀번호를 설정한다. `ZETTY_BACKEND_UPSTREAM`은 Nginx 컨테이너가 도달할 Spring의 `호스트:포트`다.

```dotenv
ZETTY_LOG_ROOT=/home/your-user/zetty-logs
ZETTY_BACKEND_UPSTREAM=host.docker.internal:8082
ZETTY_NGINX_PORT=8080
ZETTY_GRAFANA_PASSWORD=
```

로그 루트 아래에 `nginx/`와 `backend/` 디렉터리를 만든다. 로컬 Spring 실행 설정의 로그 경로는 같은 루트 아래 절대 경로로 지정한다.

| Spring 환경변수 | IntelliJ 또는 WSL 실행 예시 |
|---|---|
| `SERVER_PORT` | `8082` |
| `ZETTY_SWAGGER_ENABLED` | `true` |
| `ZETTY_LOG_FILE` | `/home/your-user/zetty-logs/backend/zetty-backend.log` |
| `ZETTY_SECURITY_LOG_FILE` | `/home/your-user/zetty-logs/backend/zetty-security.log` |

Docker Desktop의 `host.docker.internal`에서 WSL Spring에 닿지 않는 환경이면 Nginx 컨테이너에서 접근 가능한 주소를 환경변수에 지정한다. Spring의 포트와 바인딩 주소도 함께 확인한다. 이전 실행 설정이 8080을 사용 중이면 Spring을 중지하고 8082로 바꾼 뒤 재시작한다. 호스트의 8080은 Nginx가 사용한다.

## 설정 확인과 기동

Nginx와 Grafana가 공유하는 Docker 네트워크를 최초 한 번 생성한다.

```sh
docker network inspect zetty-grafana-proxy >/dev/null 2>&1 ||
  docker network create zetty-grafana-proxy
```

```sh
docker compose --env-file dev/.env -f dev/compose.yaml config --quiet
docker compose --env-file dev/.env -f monitoring/compose.yaml config --quiet
docker compose --env-file dev/.env -f monitoring/compose.yaml run --rm --no-deps alloy validate /etc/alloy/config.alloy

# 기존 DB와 Redis를 사용하는 환경에서 Nginx만 올린다
docker compose --env-file dev/.env -f dev/compose.yaml up -d --no-deps nginx
docker compose --env-file dev/.env -f monitoring/compose.yaml up -d

docker compose --env-file dev/.env -f dev/compose.yaml exec -T nginx nginx -t
docker compose --env-file dev/.env -f monitoring/compose.yaml ps
```

신규 로컬 환경에서 DB와 Redis가 필요한 경우 기존 스키마·데이터 준비 절차에 맞춰 별도로 기동한다.

## Grafana와 Swagger 확인

- Grafana는 [Nginx의 /grafana/](http://127.0.0.1:8080/grafana/)로 연다. 로그인 화면이 표시되고 `/grafana/api/health`가 `200`을 반환하는지 확인한다.
- Swagger는 Spring에서 `ZETTY_SWAGGER_ENABLED=true`로 실행한 뒤 [Nginx의 Swagger UI](http://127.0.0.1:8080/swagger-ui/index.html)로 연다. Swagger 정의는 같은 Nginx의 `/v3/api-docs`에서 읽는다. Swagger 화면을 활성화해도 애플리케이션 API의 인증·권한 검사는 적용된다.

```sh
curl -fsS http://127.0.0.1:8080/grafana/api/health
curl -fsS -o /dev/null http://127.0.0.1:8080/swagger-ui/index.html
curl -fsS -o /dev/null http://127.0.0.1:8080/v3/api-docs
```

## 로그 연계 확인

Spring을 실행한 뒤 프록시를 통해 인증이 필요한 API를 호출한다.

```sh
curl -i http://127.0.0.1:8080/api/v1.0/loan-applications
```

미인증 요청의 검증 기준은 `401`과 응답 헤더 `X-Request-ID`다. Grafana에 `http://127.0.0.1:8080/grafana/`로 접속한 뒤 Explore에서 응답의 ID를 검색한다.

```logql
{stream=~"access|security"} | json | request_id="응답에서_확인한_UUID"
```

동일한 ID의 Nginx 접근 로그, Spring `HTTP_ACCESS`, Spring `ACCESS_DENIED`를 확인한다. `502`라면 API나 Swagger에서 Nginx가 Spring에 연결할 수 있는지 확인한다. Grafana 경로에서 502라면 Grafana 기동 상태와 공유 네트워크 연결을 확인한다. 응답에 ID가 있는데 Explore에 결과가 없으면 Spring 로그 경로, Alloy의 마운트와 시간 선택 범위를 점검한다.

```sh
docker compose --env-file dev/.env -f dev/compose.yaml logs nginx
docker compose --env-file dev/.env -f monitoring/compose.yaml logs alloy loki
```

Nginx 접근 로그 원문은 `dev/.env`에서 정한 로그 루트 아래 `nginx/access.jsonl`에 있다. 위 `logs nginx` 명령에서는 컨테이너 출력과 프록시 오류를 확인한다.

## 중지

```sh
docker compose --env-file dev/.env -f dev/compose.yaml stop nginx
docker compose --env-file dev/.env -f monitoring/compose.yaml stop
```

Nginx만 중지하므로 업무 DB와 Redis는 그대로 동작한다. 로그 보존과 컨테이너 전환은 [런타임 설계](../docs/local-runtime-design.md)를 참고한다.

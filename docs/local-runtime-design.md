# 로컬 런타임 설계

목표 설계. 2026-11-28 구형 Compose·실행 설정을 제거했다. 새 Compose 구현과 실행은 별도 작업이다.

## 통신과 저장

```text
브라우저 → HTTPS Nginx → backend
                       ├─ Redis 세션
                       ├─ PostgreSQL: zetty_backend
                       ├─ 파일 로그 볼륨
                       └─ 내부 HTTP + 서비스 인증 → uba-analyzer
                                                  ├─ PostgreSQL: zetty_uba
                                                  └─ HTTPS Jev API
```

두 DB는 로컬 PostgreSQL 인스턴스 하나에 둔다. 앱별 접속 계정·권한을 분리하며 UBA에 업무 DB 권한을 부여하지 않는다. DB 관리자·물리 장애는 공유하므로 서버 격리와 동일한 효과는 아니다.

## 전환할 구성

- 별도 Auth/API/BFF 서비스는 통합 backend로 대체한다.
- 업무·감사 DB는 PostgreSQL로 전환한다. 드라이버·DDL·시간/JSON 타입·네이티브 SQL·계정·시드·테스트가 함께 검증되어야 한다.
- Redis는 세션에 사용한다. 이벤트 전달용 Streams·Elasticsearch와 JWT 서명 전용 KMS는 목표 구조의 구성 요소가 아니다.
- backend 일반 로그 디렉토리, PostgreSQL 데이터, 필요한 Redis 상태를 마운트한다. 비루트 실행 계정의 로그 쓰기 권한을 확인한다.
- 내부 HTTP는 격리된 로컬 환경 가정이다. 외부 배포의 서비스 간 TLS는 별도 설계한다.
- 서비스 전용 Bearer는 모의용 로컬 자격증명으로 실습하고 실제 배포에서는 TLS로 보호한다. 앱별 시크릿을 실행 시 주입하고 health/운영 조회·수신 권한을 분리한다.

## 상태·진행 모니터링

- backend liveness는 UBA/Jev 장애 때문에 실패시키지 않는다. readiness에는 필수 PostgreSQL·Redis와 앱 준비 상태를 명시적으로 포함한다. probe 활성화만으로 저장소 포함을 가정하지 않는다.
- UBA 수신 readiness는 수신 설정과 UBA DB 기준이다. Jev 장애/작업 지연은 별도 관측하며 backend 기동을 UBA/Jev의 접속 성공에 묶지 않는다.
- 전달 대기 수·최장 대기·재시도/영구 실패·최종 ACK, 분석 대기/실패·최종 보고서 성공을 확인한다. Health UP만으로 전달·분석 정상이라고 보고하지 않는다.
- 공개 health는 최소 상태만 노출한다. 상세 오류·내부 주소·작업 조회는 내부 운영 권한으로 제한한다. 메트릭 label에 actor/IP/event_id/request_id를 넣지 않는다.
- 파일 회전 크기/총량·보존·디스크 부족·비루트 권한·지속 볼륨·정상 종료 시 작업 처리와 강제 중단 후 DB 기반 복구를 검증한다. 원본 수치를 확정 운영 정책으로 복사하지 않는다.

초기 관측 수단은 내부 조회/CLI와 파일이다. [공통 모니터링 설계](../../backend/docs/monitoring-design.md)에 소유자·단위·유휴/unknown 구분·인수 기준을 둔다. Prometheus/Grafana/APM은 자동 추가하지 않는다. 구형 Compose와 ops의 과거 서비스 상태 검사는 제거했으며 새 런타임 검증기는 구현 전이다.

## 직접 확인할 것

1. Nginx를 통한 로그인 응답과 세션 쿠키, Redis의 인증 상태.
2. 후속 요청의 인증 복원, CSRF·Origin·만료·로그아웃·계정 상태 변경.
3. 본인 신청서 허용과 타인/미존재 신청서 거부, PostgreSQL 감사 행.
4. 로그 파일과 감사 행의 request_id 연결. 비밀값·원문 개인정보가 없는지 확인.
5. UBA 중단·재시작, 저장 후 ACK 유실과 동일 event_id 재전송, 중복 분석 작업 방지.
6. DB/Redis 장애에서 허용으로 바뀌지 않는지, Jev 장애가 미평가로 남는지 확인.
7. UBA 중단 중 backend 대기 증가, Jev 중단 중 UBA 수신 지속, worker 중단 후 복구와 늦은 결과 충돌을 확인.
8. 공개 health 응답의 상세 비노출, 필수 저장소 readiness 포함, 유휴와 관측 불가 구분을 확인.

현재 데이터를 자동 삭제하거나 기존 볼륨을 덮어쓰지 않는다. 새 PostgreSQL 환경에서 검증한 뒤 이관·보존·폐기 범위를 정한다. [Compose 상태](../compose/README.md)를 확인한다.

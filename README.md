# ZETTY 로컬 실행 환경 설계

2026-11-27 기준 **Nginx + 통합 backend + Redis + PostgreSQL + uba-analyzer**의 로컬 환경을 목표로 한다. 이름이 zero-trust-architecture라고 해서 전체 제로트러스트 구현을 완료한 것은 아니다.

> 2026-11-28 구형 Compose·Nginx·모니터링·KMS 설정과 기동 보조 스크립트를 제거했다. 새 Compose는 아직 구현 전이다. 기존 비밀값·TLS 자료·사용자 데이터·볼륨을 보존했으며 컨테이너는 조작하지 않았다.

## 목표 서비스

| 서비스 | 책임 |
|---|---|
| nginx | HTTPS 진입점·backend 전달·신뢰 헤더 경계 |
| backend | 세션 인증·객체 인가·업무·감사 저장·전송 |
| redis-session | 서버 로그인 세션 |
| postgres | 업무·감사 및 UBA 데이터. 로컬 인스턴스 1개·논리 DB/계정 분리 |
| uba-analyzer | 계속 실행하는 수신·집계·Jev 연동·보고서 |

외부 브라우저는 Nginx만 사용한다. UBA 수신·DB·Redis 포트는 외부에 공개하지 않는다. backend와 UBA 간 서비스 인증을 적용하고 비밀값은 문서·로그·Git에 기록하지 않는다.

일반 로그 파일과 DB 데이터를 영속 볼륨에 보존한다. 감사 기록은 PostgreSQL에서 관리하며 전송 완료와 원본 삭제를 연결하지 않는다. 분석 장애가 사용자 요청에서 Jev를 기다리는 구조로 이어지지 않도록 한다.

## 문서

- [로컬 구성·전환 계획](docs/local-runtime-design.md)
- [Health·전달/분석 진행 모니터링 기준](../backend/docs/monitoring-design.md)
- [Compose 상태와 검증 순서](compose/README.md)
- [커밋 규칙](COMMIT_CONVENTION.md)

이전 실행·복구·성능 STAR 자료는 제거했다. 현재 목표 환경의 기동 명령과 실측 결과는 새 Compose 구현 후 추가한다.

# Compose 전환 상태

새 목표는 Nginx·통합 backend·Redis 세션·PostgreSQL·uba-analyzer다. **2026-11-28 구형 compose.yaml과 실행 설정·보조 스크립트를 제거했으며 새 Compose는 구현 전이다.**

이 디렉토리에 보존한 비밀값·TLS 자료와 Git 제외 규칙은 사용자 자료 보호를 위한 것이다. 이를 새 환경의 구성 완료로 해석하지 않는다. 현재 실행할 Compose·기동·복구 명령은 없다.

## 새 실행 절차를 작성할 조건

1. 통합 backend 이미지와 PostgreSQL 스키마·계정이 구현되어야 한다.
2. 앱별 DB 권한, 세션 Redis, 로그·DB 볼륨과 파일 권한을 확인해야 한다.
3. Nginx 경로·신뢰 헤더, UBA 내부 수신 인증과 재시도를 연결해야 한다.
4. 세션 로그인·신청서 인가·감사 저장·UBA 수신까지 실제 Docker 통신을 확인해야 한다.

그 뒤 검증된 기동·중지·복구 명령을 이 문서에 추가한다. 기존 DB·볼륨·비밀값을 임의 초기화하지 않는다.

[런타임 설계](../docs/local-runtime-design.md) · [저장소 소개](../README.md)

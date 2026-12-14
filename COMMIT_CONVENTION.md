# 커밋 규칙

ZETTY는 여러 독립 Git 저장소로 구성된다. backend 내부는 하나의 실행 앱을 위한 Gradle 멀티프로젝트로 전환할 계획이다.

## 형식

```text
<type>(<scope>): <한글 제목>

필요한 경우 변경 이유와 검증 결과
```

- type: feat, fix, refactor, docs, test, chore, perf, ci, revert.
- scope: auth, loan, audit, delivery, analysis, reports, db, session, nginx, infra, ci, docs 중 실제 변경 책임에 맞게 선택한다.
- 제목은 무엇이 바뀌는지 구체적으로 쓰고 마침표를 붙이지 않는다.
- 기능별로 분리한다. 문서 설계와 실제 구현·실측 결과를 구분한다.

예시이며 실행·승인된 커밋 목록이 아니다.

```text
docs(backend): 서버 세션과 PostgreSQL 목표 구조 정리
feat(audit): 감사 기록과 전달 대기 저장 추가
test(loan): 신청서 소유권 거부와 감사 기록 검증
docs(infra): 검증된 로컬 실행 절차 작성
```

브랜치명·커밋 메시지·push는 사용자가 승인한 범위에서 진행한다. 문서 정리가 Git 이력 삭제나 원격 브랜치 변경을 허가하는 것은 아니다. 현재 .gitmessage 설정은 이번 문서 작업에서 변경하지 않았다.

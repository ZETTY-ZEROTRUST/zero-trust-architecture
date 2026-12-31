# ZETTY 로컬 인프라 C4 아키텍처

| 뷰 | 확인할 내용 | PlantUML과 렌더링 |
| --- | --- | --- |
| C1 시스템 컨텍스트 | 고객·관리자, 관제 담당자와 로컬 인프라, Backend, UBA, Jev의 관계 | [원본](c1-system-context.puml) · [PNG](c1-system-context.png) · [SVG](c1-system-context.svg) |
| C2 컨테이너 | 개발·모니터링 Compose 프로젝트와 UBA 확장, 포트·연결 경계 | [원본](c2-compose-containers.puml) · [PNG](c2-compose-containers.png) · [SVG](c2-compose-containers.svg) |
| C3 컴포넌트 | Nginx 경로 분기, Alloy 파일 입력·Loki 전송, Grafana Explore·Alerting | [원본](c3-edge-observability.puml) · [PNG](c3-edge-observability.png) · [SVG](c3-edge-observability.svg) |
| C4 설정 코드 | UBA 탐지 파일을 읽는 Alloy 선언과 Grafana 규칙의 LogQL·조건 연결 | [원본](c4-uba-alert-config.puml) · [PNG](c4-uba-alert-config.png) · [SVG](c4-uba-alert-config.svg) |
| 요청 추적 시퀀스 | 정상 CSRF 요청 한 건의 Nginx·Backend 기록이 Loki에서 연결되는 방식 | [원본](request-log-flow.puml) · [PNG](request-log-flow.png) · [SVG](request-log-flow.svg) |

인프라의 C4 뷰는 클래스 대신 실제 설정 파일의 선언과 키를 확대한다. C3의 UBA 탐지 파일 수집과 Grafana 규칙을 C4에서 `loki.source.file.uba_detection`, `loki.write.local`, `zetty-loki` 데이터소스, 조회 A 및 조건 B로 따라갈 수 있다.

그림은 현재 [Compose와 로그 계약](../local-runtime-design.md)을 설명한다. 운영 구성의 기동과 검증 절차는 [Compose 실행 안내](../../compose/README.md)에 둔다.

## 렌더링

C1~C3는 PlantUML 기본 C4 라이브러리와 Smetana 레이아웃을 사용한다. C4는 객체 다이어그램으로 설정을 표현한다. PlantUML 1.2025.10에서 UTF-8과 한글 글꼴 `Malgun Gothic`을 사용해 렌더링했다.

```bash
java -jar /path/to/plantuml.jar -charset UTF-8 -failfast2 -tpng docs/architecture/*.puml
java -jar /path/to/plantuml.jar -charset UTF-8 -failfast2 -tsvg docs/architecture/*.puml
```

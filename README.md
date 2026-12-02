# 출제각 (ExamOdds)

같은 수업을 듣는 학생들의 판단을 확신의 크기만큼 모아 **검증 가능한 출제 확률표**로 만드는 시험 출제 예측시장입니다. 포인트로 예측하고(LMSR 가격), 시험 후 시험지 사진으로 판정·이의·정산을 거칩니다. 한/영 이중언어. 포인트는 현금 가치가 없습니다.

## 개발 환경

| 항목                       | 버전                                                                                               |
| -------------------------- | -------------------------------------------------------------------------------------------------- |
| JDK                        | 17 이상                                                                                            |
| WAS                        | Apache Tomcat 10.1 (`jakarta.*`)                                                                   |
| DB                         | MySQL 8.0, DB명 `ExamOddsDB` (utf8mb4)                                                             |
| 라이브러리 (`WEB-INF/lib`) | mysql-connector-j 8.0.33, cos2, jakarta.servlet.jsp.jstl-api 3.0.0, jakarta.servlet.jsp.jstl 3.0.1 |

## 실행 방법

### A. make (Linux / WSL)

```bash
make          # MySQL 준비 + 빌드 + Tomcat 배포 (http://localhost:8085/examodds/)
make sync     # JSP/CSS/JS 만 반영
make deploy   # 자바·properties 수정 후 재배포 (업로드 파일 유지)
make db-reset # 시연 데이터로 초기화
```

### B. Eclipse

1. MySQL 에서 `db/schema.sql` → `db/seed.sql` 순서로 실행
2. `src/main/webapp/inc/dbconn.jsp` 의 계정 수정
3. Import → Existing Projects → Tomcat 10.1 에 추가 → `http://localhost:8080/examodds/`

업로드한 근거 이미지는 배포 폴더의 `upload/evidence/` 에 저장됩니다. 시연 직전에는 Clean 하지 않습니다.

## 테스트 계정

| 아이디    | 비밀번호  | 비고                 |
| --------- | --------- | -------------------- |
| admin     | admin1234 | 관리자               |
| user01    | user1234  | 곽태호 (시연 계정)   |
| user02    | user1234  | 이민지 (감별사)      |
| user03~05 | user1234  | 교환학생 (영어 메모) |
| user06~10 | user1234  | 일반 수강생          |

초대 코드: 지능웹설계 `JSP262`, 컴퓨터네트워크 `NET262`

## 시연 데이터

`db/seed_generator.py` 가 `db/seed.sql` 을 만듭니다. 모든 거래 비용·확률·포인트를 `Lmsr` 와 같은 공식으로 계산하고, 기말·퀴즈 시각은 `NOW()` 기준 상대값입니다. 질문과 근거 메모는 지능웹설계 강의자료(예제 3-6/3-7, 7-1, 8-5, 13-7, 16-3 등)에서 가져왔습니다.

| 시험        | 상태                                                                                |
| ----------- | ----------------------------------------------------------------------------------- |
| 중간고사    | 정산 완료 8개 + 무효 1개 (군중이 틀린 시장, 이의 3건으로 관리자가 정정한 시장 포함) |
| 기말고사    | 진행 중 8개 + 숨김 1개                                                              |
| 시연용 퀴즈 | 마감(판정 대기 전) / 판정 대기(이의 2건) / 이의 검토                                |

판정 근거 이미지(`upload/evidence/sample_*.png`)는 `db/make_evidence.py` 로 만든 시연용 샘플이며 "시연용 샘플 · 실제 시험지 아님"이 표시되어 있습니다.

## 폴더 구조

```
db/                 schema.sql, seed.sql, seed_generator.py, make_evidence.py
src/main/java/
  examodds/dto/     Member, Market, Option (JavaBeans)
  examodds/util/    Lmsr, MarketState(거래·정산 트랜잭션), Stats(적중률·배지·랭킹), Board, Validator, ...
  bundle/           message.properties(ko), message_en.properties
src/main/webapp/    inc/, member/, course/, market/, admin/, error/, resources/
```

## 평가요소별 구현 위치

| 평가요소      | 위치                                                                                                                                                                |
| ------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 스크립트 태그 | `market/view.jsp`(선언문 `tone()`, `Q` 배열 출력), 모든 목록 JSP                                                                                                    |
| 디렉티브      | `page`(전 페이지), `include`(`inc/*.jsp`), `taglib`(`inc/i18n.jsp`)                                                                                                 |
| 액션 태그     | `index.jsp`(forward), `header.jsp`·`badge.jsp`(include), `member/join_process.jsp`·`market/create_process.jsp`(useBean/setProperty), `market/view.jsp`(getProperty) |
| 내장 객체     | request·response·session·application·out·exception·pageContext 전반 (`inc/i18n.jsp`, `error/error.jsp`)                                                             |
| 폼 태그       | `member/join.jsp`, `market/create.jsp`, `market/view.jsp`, `market/resolve.jsp`                                                                                     |
| 파일 업로드   | `market/resolve.jsp`, `market/resolve_process.jsp` (cos, 5MB, jpg/jpeg/png)                                                                                         |
| 유효성 검사   | `resources/js/validation.js` + `util/Validator.java`                                                                                                                |
| 다국어        | `inc/i18n.jsp`, `lang_process.jsp`, `bundle/*`                                                                                                                      |
| 세션·쿠키     | `member/login_process.jsp`, `market/view.jsp`(recent), `market/trade_process.jsp`(lastShares)                                                                       |
| DB·트랜잭션   | `util/MarketState.java` (`buy`, `settle`, `voidMarket`)                                                                                                             |

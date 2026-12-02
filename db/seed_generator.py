#!/usr/bin/env python3
"""시연용 seed.sql 생성기.

모든 거래 비용·확률·포인트를 Lmsr.java 와 같은 공식으로 계산해서, 화면의 숫자와 DB 가 어긋나지 않게 한다.
기말·퀴즈는 NOW() 기준 상대 시각으로 넣어서 언제 실행해도 시연 상태(진행 중/마감/판정 대기/이의 검토)가 유지된다.

    python3 db/seed_generator.py > db/seed.sql
"""
import hashlib, math, sys

B, UNIT = 30.0, 100


def lse(q):
    m = max(x / B for x in q)
    return m + math.log(sum(math.exp(x / B - m) for x in q))


def cost(q):
    return UNIT * B * lse(q)


def prices(q):
    l = lse(q)
    return [math.exp(x / B - l) for x in q]


def cost_to_buy(q, k, n):
    a = list(q)
    a[k] += n
    return math.ceil(cost(a) - cost(q) - 1e-9)


def sha(s):
    return hashlib.sha256(s.encode()).hexdigest()


def esc(s):
    return "'" + s.replace("\\", "\\\\").replace("'", "''") + "'"


def T(minutes):
    """NOW() 기준 상대 시각 (분 단위, 음수=과거)"""
    return f"TIMESTAMPADD(MINUTE,{int(minutes)},NOW())"


D = 1440  # 하루(분)

# ------------------------------------------------------------------ 회원
PW_USER, PW_ADMIN = sha("user1234"), sha("admin1234")
members = [
    ("admin",  "관리자",        "admin@examodds.test",   "ADMIN", PW_ADMIN),
    ("user01", "곽태호",        "taeho@examodds.test",   "USER",  PW_USER),   # 시연 계정
    ("user02", "이민지",        "minji@examodds.test",   "USER",  PW_USER),   # 감별사
    ("user03", "Emma Wilson",   "emma@examodds.test",    "USER",  PW_USER),   # 교환학생
    ("user04", "Lucas Meyer",   "lucas@examodds.test",   "USER",  PW_USER),   # 교환학생
    ("user05", "Sofia Rossi",   "sofia@examodds.test",   "USER",  PW_USER),   # 교환학생
    ("user06", "박준서",        "junseo@examodds.test",  "USER",  PW_USER),
    ("user07", "최서윤",        "seoyun@examodds.test",  "USER",  PW_USER),
    ("user08", "김도현",        "dohyun@examodds.test",  "USER",  PW_USER),
    ("user09", "정하은",        "haeun@examodds.test",   "USER",  PW_USER),
    ("user10", "오세훈",        "sehun@examodds.test",   "USER",  PW_USER),
]
U = {m[0]: m[1] for m in members}
students = [m[0] for m in members if m[3] == "USER"]

courses = [
    (1, "지능웹설계", "2026-2", "JSP262"),
    (2, "컴퓨터네트워크", "2026-2", "NET262"),
]
# 과목 2 는 "수강하지 않는 과목" 접근 테스트용 (user09, user10 만 수강)
enroll = {1: students, 2: ["user09", "user10"]}

exams = {
    # id: (course, title, exam_at 분, created 분)
    1: (1, "중간고사",   -60 * D,  -85 * D),
    2: (1, "기말고사",    14 * D,  -45 * D),
    3: (1, "시연용 퀴즈", -2000,   -6 * D),
    4: (2, "중간고사",    -30 * D, -50 * D),
}
EXAM_BONUS = 500     # 새 시험을 만들면 수강생 전원에게
SCALE = {1: 0.5, 2: 0.5}     # 가입 포인트 안에서 끝나도록 시험별로 수량을 줄인다
KEEP = {10, 11, 12}          # 확률표 첫 화면에 보이는 시장은 원래 수량 그대로

# ------------------------------------------------------------------ 시장
YN = ["YES", "NO"]
markets = []


def mk(id, exam, creator, type, question, target, rule, evid, options, created, close, status,
       trades, start, step, result=None, reports=0, proposal=None, void=False, settle_at=None):
    markets.append(dict(id=id, exam=exam, creator=creator, type=type, question=question, target=target,
                        rule=rule, evid=evid, options=options, created=created, close=close, status=status,
                        trades=trades, start=start, step=step, result=result, reports=reports,
                        proposal=proposal, void=void, settle_at=settle_at))


M_START = -78 * D
# ---- 중간고사 (정산 완료) ------------------------------------------------
# proposal = dict(by, evidence, note, at, status, disputes=[(member, reason)], decided_at)
mk(1, 1, "user02", "YESNO", "page 디렉티브의 errorPage와 isErrorPage를 짝으로 묻는 문항이 있다",
   "중간고사 서술형·빈칸 채우기 영역",
   "errorPage 속성과 isErrorPage 속성이 함께 나오는 문항이 1개 이상 있다 (예제 3-6, 3-7 형태)",
   "시험지 서술형·빈칸 페이지 사진", YN, M_START, -62 * D, "SETTLED",
   [("user02", 0, 8, "예제 3-6, 3-7이 errorPage와 isErrorPage 짝. 안 내면 이상함"),
    ("user06", 0, 6, "page 디렉티브에서 이게 제일 헷갈린다고 하셨음"),
    ("user01", 0, 5, "3-6이랑 3-7 같이 외우는 중"),
    ("user07", 0, 5, "isErrorPage=true여야 exception을 쓸 수 있음"),
    ("user03", 0, 4, "Slide says isErrorPage is what lets you use the exception object. Testable."),
    ("user08", 1, 3, "속성 이름만 묻고 끝날 수도 있어서 조금만")],
   M_START + 60, 1500, result=0,
   proposal=dict(by="user06", evidence="sample_midterm_p2.png", note="서술형 2번이 errorPage/isErrorPage 짝", at=-60 * D + 200,
                 status="ACCEPTED", disputes=[]))

mk(2, 1, "user06", "YESNO", "정규 표현식으로 이메일 형식을 검사하는 코드를 쓰는 문항이 있다",
   "중간고사 서술형 · 코드 작성 영역",
   "정규 표현식 패턴을 직접 작성해 이메일(또는 아이디) 형식을 검사하는 코드를 쓰게 하는 문항이 1개 이상 있다",
   "시험지 코드 작성 페이지 사진", YN, M_START + 120, -62 * D, "SETTLED",
   [("user06", 0, 8, "예제 8-5가 회원가입 형식 검사. 직접 짜라고 할 듯"),
    ("user07", 0, 7, "regexlib.com 나온 슬라이드 기억남"),
    ("user08", 0, 6, "이메일 패턴은 외워 가면 됨"),
    ("user02", 0, 4, "8-5 그대로 나올 확률 높다고 봄"),
    ("user01", 0, 4, "다들 예라고 해서 같이"),
    ("user04", 0, 3, "regexlib.com was in the slide, probably an email example"),
    ("user09", 1, 5, "8-5는 형식 확인 예제지, 패턴을 직접 쓰라는 건 아님")],
   M_START + 180, 1300, result=1,
   proposal=dict(by="user06", evidence="sample_midterm_p3.png", note="코드 3번이 이메일 정규식 문항", at=-60 * D + 260,
                 status="REJECTED", disputes=[("user03", "That question only asks to read a given pattern, not to write one."),
                                              ("user04", "패턴을 써 보라는 문항이 아니라 주어진 패턴을 해석하는 문항입니다."),
                                              ("user05", "I checked the paper: the pattern is already printed. Nothing to write.")],
                 decided_at=-59 * D + 700))

mk(3, 1, "user07", "CHOICE", "서술형에서 가장 큰 비중을 차지한 단원은?",
   "중간고사 서술형 전체", "서술형 배점이 가장 큰 단원을 고른다 (배점은 시험지에 표기)",
   "시험지 서술형 페이지의 배점 표기",
   ["Ch05 내장 객체", "Ch06 폼 태그", "Ch08 유효성 검사", "Ch09 다국어", "ETC"],
   M_START + 300, -62 * D, "SETTLED",
   [("user07", 2, 8, "유효성 검사는 예제가 많아서 서술형 비중도 클 듯"),
    ("user06", 2, 6, "8장 validation 예제가 제일 길었음"),
    ("user08", 1, 5, "폼 태그가 모든 장의 기본이라서"),
    ("user10", 0, 9, "request/response 구분은 매번 나오는 거라 봄"),
    ("user04", 0, 8, "Ch05 request/response comparison sounds like an essay question"),
    ("user02", 0, 5, "내장 객체 범위(scope) 비교를 서술하라는 문항이 나올 듯")],
   M_START + 360, 1400, result=0,
   proposal=dict(by="user02", evidence="sample_midterm_p2.png", note="배점 15점짜리 서술형이 request/response 비교", at=-60 * D + 230,
                 status="ACCEPTED", disputes=[]))

mk(4, 1, "user08", "RANGE", "중간고사 객관식 문항 수는 몇 문항 이상일까",
   "중간고사 객관식 영역", "시험지에 객관식으로 분류된 문항 수가 기준값 이상이면 '이상'",
   "시험지 1페이지의 문항 번호", ["GTE:20", "LT:20"], M_START + 600, -62 * D, "SETTLED",
   [("user01", 0, 5, "작년에도 20개였다는 얘기를 들었음"),
    ("user03", 0, 4, "Prof mentioned about 20 multiple choice questions."),
    ("user05", 1, 4, "Ch10~12가 없으니 줄었을 수도"),
    ("user09", 0, 5, "")],
   M_START + 660, 1500, result=0,
   proposal=dict(by="user09", evidence="sample_midterm_p1.png", note="객관식 1~22번", at=-60 * D + 190, status="ACCEPTED", disputes=[]))

mk(5, 1, "user09", "YESNO", "cos.jar의 MultipartRequest 생성자 인자를 묻는 문항이 있다",
   "중간고사 서술형·빈칸 채우기 영역",
   "MultipartRequest 생성 코드(저장 경로, 최대 크기, 인코딩, 이름 변경 정책)의 빈칸을 채우게 하는 문항이 1개 이상 있다",
   "시험지 빈칸 채우기 페이지 사진", YN, M_START + 900, -62 * D, "SETTLED",
   [("user02", 0, 6, "예제 7-1 생성자 인자 순서를 빈칸으로 낼 듯 (5MB, UTF-8, DefaultFileRenamePolicy)"),
    ("user09", 0, 5, "업로드가 프로젝트에도 쓰이는 핵심이라서"),
    ("user10", 0, 4, ""),
    ("user05", 0, 3, "In the lecture the constructor takes path, max size, encoding and a rename policy.")],
   M_START + 960, 1700, result=0,
   proposal=dict(by="user02", evidence="sample_midterm_p2.png", note="빈칸 4번이 MultipartRequest 생성자", at=-60 * D + 210, status="ACCEPTED", disputes=[]))

mk(6, 1, "user10", "YESNO", "request.getHeader()로 모든 HTTP 헤더를 출력하는 코드(예제 5-2)가 그대로 나온다",
   "중간고사 전체", "예제 5-2의 getHeaderNames 반복 코드가 문항으로 출제된다", "시험지 사진",
   YN, M_START + 1200, -62 * D, "VOID",
   [("user10", 0, 5, "예제 5-2 그대로일 듯"),
    ("user06", 1, 4, "그대로 나오진 않을 듯"),
    ("user03", 0, 3, "")],
   M_START + 1260, 1600, void=True, settle_at=-58 * D + 300)

mk(7, 1, "user02", "YESNO", "forward 액션 태그에 param 액션 태그로 값을 넘기는 문항이 있다",
   "중간고사 서술형·코드 작성 영역",
   "forward 액션 태그와 param 액션 태그를 함께 써서 값을 전달하는 코드를 쓰거나 읽게 하는 문항이 1개 이상 있다 (예제 4-3 형태)",
   "시험지 코드 작성 페이지 사진", YN, M_START + 1500, -62 * D, "SETTLED",
   [("user02", 0, 6, "예제 4-3이 forward+param 대표 예제"),
    ("user07", 0, 6, "4-3과 4-4가 짝이라서 하나는 나옴"),
    ("user01", 0, 3, "4-3 아이디와 이름 전달하는 거"),
    ("user08", 0, 3, ""),
    ("user05", 0, 3, "Param passes id and name along with the forward. Easy to ask.")],
   M_START + 1560, 1500, result=0,
   proposal=dict(by="user07", evidence="sample_midterm_p3.png", note="코드 1번이 forward와 param", at=-60 * D + 240, status="ACCEPTED", disputes=[]))

mk(8, 1, "user03", "CHOICE", "자바빈즈 문항에서 쓰인 클래스는?",
   "중간고사 자바빈즈 관련 문항", "useBean 액션 태그와 함께 쓰인 클래스 이름 (시험지에 표기된 것)",
   "시험지 코드 작성 페이지 사진", ["Calculator", "Person", "Book", "ETC"],
   M_START + 1800, -62 * D, "SETTLED",
   [("user06", 0, 8, "예제 4-6이 Calculator라서 이게 나올 듯"),
    ("user07", 0, 6, "4-6이 제일 분량이 길었음"),
    ("user08", 0, 5, ""),
    ("user02", 1, 6, "교수님이 Person으로 설명을 오래 하셨음. 4-7부터 4-11까지 계속 Person"),
    ("user03", 1, 4, "Examples 4-7 to 4-11 all use Person, so it has more material.")],
   M_START + 1860, 1400, result=1,
   proposal=dict(by="user03", evidence="sample_midterm_p3.png", note="Code question 2 uses the Person bean", at=-60 * D + 250, status="ACCEPTED", disputes=[]))

mk(9, 1, "user04", "YESNO", "response.sendRedirect와 forward의 차이를 서술하는 문항이 있다",
   "중간고사 서술형 영역", "redirect 방식과 forward 방식의 차이를 쓰게 하는 서술형 문항이 1개 이상 있다",
   "시험지 서술형 페이지 사진", YN, M_START + 2100, -62 * D, "SETTLED",
   [("user02", 0, 7, "5장 response 첫 슬라이드가 이 차이 설명"),
    ("user04", 0, 5, "The slide has a dedicated comparison of forward vs redirect."),
    ("user06", 0, 5, ""),
    ("user09", 0, 4, "URL이 바뀌는지 여부를 묻는 문항이 자주 나옴"),
    ("user10", 1, 3, "")],
   M_START + 2160, 1500, result=0,
   proposal=dict(by="user04", evidence="sample_midterm_p2.png", note="Essay 3 compares redirect and forward", at=-60 * D + 220, status="ACCEPTED", disputes=[]))

# ---- 기말고사 (진행 중) ---------------------------------------------------
F_START = -43 * D
mk(10, 2, "user02", "YESNO", "PreparedStatement로 INSERT나 SELECT 코드를 직접 작성하는 문항이 있다",
   "기말고사 서술형 · 코드 작성 영역",
   "PreparedStatement 객체를 생성해 ?에 값을 넣고 실행하는 코드를 쓰게 하는 문항이 1개 이상 있다",
   "시험지 서술형 페이지 사진", YN, F_START, 11 * D, "OPEN",
   [("user02", 0, 10, "북마켓 도서 등록이 바로 이 코드 (예제 16-3, insert02_process). 안 나오면 이상함"),
    ("user06", 0, 8, "16-5 select02를 빈칸으로 낼 듯"),
    ("user07", 0, 6, "setXxx()로 ?에 값 넣는 순서를 외워 둠"),
    ("user04", 0, 4, "Prof stressed setXxx() with ? placeholders in the last lecture.")],
   F_START + 60, 2100)

mk(11, 2, "user07", "YESNO", "정규 표현식 패턴을 직접 작성하는 문항이 나온다",
   "기말고사 전체", "정규 표현식 패턴을 시험지에 직접 써 넣게 하는 문항이 1개 이상 있다", "시험지 사진",
   YN, F_START + 300, 10 * D, "OPEN",
   [("user06", 0, 4, "중간 때 안 나와서 기말에 나올 수도"),
    ("user09", 1, 6, "패턴은 어려워서 객관식으로 읽기만 시킬 듯"),
    ("user10", 1, 5, "중간에서 이미 한 범위라 기말 범위가 아님"),
    ("user05", 1, 4, "Regex was part of validation, which belongs to the midterm range."),
    ("user07", 0, 1, "")],
   F_START + 360, 1900)

mk(12, 2, "user08", "YESNO", "세션 유효시간의 단위(초/분)를 묻는 문항이 있다",
   "기말고사 객관식·단답형 영역",
   "setMaxInactiveInterval()의 단위 또는 web.xml session-timeout의 단위를 답하게 하는 문항이 1개 이상 있다 (예제 13-7 형태)",
   "시험지 객관식·단답형 페이지 사진", YN, F_START + 600, 9 * D, "OPEN",
   [("user08", 0, 5, "13-7 session07에서 기본값이 1,800초로 나왔음"),
    ("user06", 1, 6, "단위까지 물어볼 것 같진 않음"),
    ("user10", 1, 7, ""),
    ("user03", 0, 3, "Default is 1,800 seconds in the slide. Seconds vs minutes is a classic trap."),
    ("user09", 1, 4, "web.xml은 분 단위(30)라 헷갈리게 내려면 둘을 같이 묻겠지만 확률은 낮다고 봄")],
   F_START + 660, 1800)

mk(13, 2, "user09", "CHOICE", "코드 작성 서술형 문항의 주제는?",
   "기말고사 서술형 · 코드 작성 영역", "코드 작성 문항 중 배점이 가장 큰 문항의 주제",
   "시험지 서술형 페이지 사진",
   ["세션으로 로그인 처리", "쿠키로 최근 본 상품", "JDBC로 CRUD", "파일 업로드", "ETC"],
   F_START + 900, 8 * D, "OPEN",
   [("user02", 2, 9, "JDBC가 마지막 장이고 가장 비중 큰 장이라서"),
    ("user06", 2, 6, "북마켓 도서 조회·등록·수정·삭제 4개 묶음 (예제 16-10)"),
    ("user07", 0, 5, "13-9 장바구니가 세션 대표 예제"),
    ("user10", 1, 4, ""),
    ("user05", 3, 3, "The upload code is needed for the final project, so maybe.")],
   F_START + 960, 1700)

mk(14, 2, "user10", "RANGE", "Ch13~16 배점 합계는 몇 점 이상일까",
   "기말고사 전체", "시험지에 표기된 Ch13~16 범위 문항 배점의 합이 기준값 이상이면 '이상'",
   "시험지 배점 표기", ["GTE:30", "LT:30"], F_START + 1200, 8 * D, "OPEN",
   [("user10", 0, 6, "후반부 장이 기말 범위라서 절반 이상은 될 듯"),
    ("user07", 0, 5, ""),
    ("user08", 1, 4, "누적 범위라 앞장 문제도 섞일 것 같음"),
    ("user03", 0, 3, "Final exam focuses on chapters 13 to 16 according to the syllabus.")],
   F_START + 1260, 1500)

mk(15, 2, "user06", "YESNO", "쿠키 대신 세션을 쓰는 이유 두 가지를 서술하는 문항이 있다",
   "기말고사 서술형 영역", "쿠키 대신 세션을 쓰는 이유(보안, 쿠키 차단)를 쓰게 하는 서술형 문항이 1개 이상 있다",
   "시험지 서술형 페이지 사진", YN, F_START + 1500, 7 * D, "OPEN",
   [("user06", 0, 6, "14장 첫 부분에 '두 가지 이유'라고 번호까지 붙여서 정리해 둠"),
    ("user02", 0, 6, "서술형으로 묻기 좋은 항목이라 봄"),
    ("user04", 0, 4, "The slide lists two reasons explicitly: security, and cookies being blocked."),
    ("user08", 1, 3, "")],
   F_START + 1560, 1800)

mk(16, 2, "user05", "YESNO", "JSESSIONID 쿠키가 왜 생기는지 묻는 문항이 있다",
   "기말고사 객관식·단답형 영역", "JSESSIONID 쿠키의 생성 이유나 의미를 묻는 문항이 1개 이상 있다",
   "시험지 객관식·단답형 페이지 사진", YN, F_START + 1800, 7 * D, "OPEN",
   [("user05", 0, 3, "Slide: it is not a bug but designed behavior. Good trivia for an exam."),
    ("user10", 1, 5, "너무 지엽적임"),
    ("user09", 1, 4, ""),
    ("user07", 0, 2, "예제 14-3 출력에 JSESSIONID가 나와서 헷갈렸던 부분")],
   F_START + 1860, 1700)

mk(17, 2, "user04", "YESNO", "JDBC 드라이버 로딩에 Class.forName()을 쓰는 빈칸 문항이 있다",
   "기말고사 빈칸 채우기 영역", "Class.forName(\"com.mysql.cj.jdbc.Driver\") 코드의 일부를 빈칸으로 두는 문항이 1개 이상 있다",
   "시험지 빈칸 채우기 페이지 사진", YN, F_START + 2100, 6 * D, "OPEN",
   [("user02", 0, 5, "dbconn.jsp 첫 줄이라 프로젝트하면서 다 외움"),
    ("user06", 0, 4, ""),
    ("user04", 0, 3, "Class.forName loads the driver before DriverManager.getConnection."),
    ("user08", 1, 4, "너무 쉬워서 안 낼 듯"),
    ("user01", 0, 4, "dbconn.jsp 첫 줄이라 눈에 익음")],
   F_START + 2160, 1800)

mk(18, 2, "user03", "YESNO", "기말고사는 중간고사보다 쉽게 나온다",
   "기말고사 전체", "난이도를 비교한다 (판정 기준 없음)", "수강생 설문",
   YN, F_START + 2400, 5 * D, "HIDDEN",
   [("user03", 0, 2, "I hope so."),
    ("user10", 0, 3, "")],
   F_START + 2460, 2000, reports=3)

# ---- 시연용 퀴즈 (마감 / 판정 대기 / 이의 검토) ---------------------------
Q_START = -5 * D
Q_CLOSE = -2100
mk(19, 3, "user02", "YESNO", "퀴즈에 쿠키 유효기간(setMaxAge)을 직접 지정하는 코드 문항이 있다",
   "시연용 퀴즈 코드 작성 영역", "Cookie 객체의 setMaxAge()로 유효기간을 지정하는 코드를 쓰게 하는 문항이 1개 이상 있다",
   "퀴즈지 코드 작성 페이지 사진", YN, -6 * D + 300, Q_CLOSE, "CLOSED",
   [("user02", 0, 6, "14장 쿠키 생성 예제 14-1이 setMaxAge 포함"),
    ("user06", 0, 2, "아이디 저장 구현에도 쓰는 거라 익숙해서 나올 듯"),
    ("user07", 1, 4, "퀴즈는 개념 위주일 것 같음"),
    ("user04", 0, 3, "Cookie lifetime is a core idea of chapter 14.")],
   Q_START, 500)

mk(20, 3, "user08", "YESNO", "퀴즈에 세션 유효시간의 단위를 묻는 문항이 있다",
   "시연용 퀴즈 전체", "세션 유효시간(setMaxInactiveInterval 등)의 단위를 직접 묻는 문항이 1개 이상 있다",
   "퀴즈지 사진", YN, -6 * D + 360, Q_CLOSE, "PROPOSED",
   [("user06", 0, 7, "13-7에서 초 단위였던 게 기억남"),
    ("user07", 0, 10, "기본값 1,800초 외워 감"),
    ("user08", 0, 13, "퀴즈 범위가 세션이라 단위는 꼭 물을 듯"),
    ("user01", 1, 10, "단위 말고 시간 계산 문제가 나올 것 같음"),
    ("user03", 1, 4, "I think it will ask to calculate, not to name the unit.")],
   Q_START + 60, 700,
   proposal=dict(by="user08", evidence="sample_quiz_q2.png", note="퀴즈 3번이 세션 유효시간 단위를 묻는 문항", at=-240,
                 status="PENDING",
                 disputes=[("user04", "3번은 단위를 묻는 게 아니라 1,800초가 몇 분인지 계산하는 문제입니다."),
                           ("user05", "The question asks for a conversion, so I think it is not a unit question.")]))

mk(21, 3, "user07", "YESNO", "퀴즈 코드 문항에 session.invalidate()가 들어 있다",
   "시연용 퀴즈 코드 작성 영역", "session.invalidate()를 호출하는 코드가 보기 또는 정답에 포함된 문항이 1개 이상 있다",
   "퀴즈지 코드 작성 페이지 사진", YN, -6 * D + 420, Q_CLOSE, "DISPUTED",
   [("user07", 0, 7, "로그아웃 예제에서 매번 쓰는 코드"),
    ("user02", 0, 6, ""),
    ("user09", 1, 4, "퀴즈는 setAttribute와 getAttribute 위주"),
    ("user10", 1, 3, "")],
   Q_START + 120, 600,
   proposal=dict(by="user07", evidence="sample_quiz_q3.png", note="퀴즈 4번 보기에 invalidate() 있음", at=-1900,
                 status="PENDING",
                 disputes=[("user04", "보기에 있기는 하지만 정답 코드가 아니라 오답 보기입니다."),
                           ("user05", "It is only in a wrong option, not in the answer code."),
                           ("user06", "문항 조건이 '들어 있다'라서 보기까지 포함하면 판정이 애매합니다.")]))

# ---- 과목 2 (수강하지 않는 과목 접근 테스트용) ----------------------------
mk(22, 4, "user09", "YESNO", "TCP 3-way handshake 과정을 그림으로 그리는 문항이 있다",
   "컴퓨터네트워크 중간고사 서술형", "3-way handshake의 SYN, SYN+ACK, ACK 순서를 그리게 하는 문항이 1개 이상 있다",
   "시험지 서술형 페이지 사진", YN, -48 * D, -33 * D, "SETTLED",
   [("user09", 0, 5, "교수님이 매 학기 낸다고 함"),
    ("user10", 0, 4, "")],
   -47 * D, 1500, result=0,
   proposal=dict(by="user09", evidence="sample_midterm_p1.png", note="서술형 1번", at=-30 * D + 200, status="ACCEPTED", disputes=[]))


# ------------------------------------------------------------------ 계산
# 1) 선택지 id, 거래 계산 (비용·확률·q)
opt_id = 0
for m in markets:
    labels = m["options"]
    m["opt"] = []
    for i, lab in enumerate(labels):
        opt_id += 1
        m["opt"].append(dict(id=opt_id, label=lab, q=0, sort=i + 1))

trade_rows, events = [], []   # events: (분, 순서, 종류, 회원, 과목, 금액)
tid = 0
for m in markets:
    q = [0] * len(m["opt"])
    t = m["start"]
    course = exams[m["exam"]][0]
    m["participants"] = set()
    for (who, k, n, memo) in m["trades"]:
        n = n if m["id"] in KEEP else max(1, round(n * SCALE.get(m["exam"], 1.0)))
        c = cost_to_buy(q, k, n)
        q[k] += n
        p = prices(q)[k]
        tid += 1
        trade_rows.append(dict(id=tid, market=m["id"], option=m["opt"][k]["id"], member=who, shares=n, cost=c,
                               prob=p, memo=memo or None, at=t))
        events.append((t, 1, "trade", who, course, -c))
        m["participants"].add(who)
        t += m["step"]
    for k, o in enumerate(m["opt"]):
        o["q"] = q[k]
    m["q"] = q

# 2) 정산 이벤트 (포인트 시뮬레이션)
def holdings(mid):
    h = {}
    for r in trade_rows:
        if r["market"] == mid:
            h.setdefault(r["member"], {}).setdefault(r["option"], 0)
            h[r["member"]][r["option"]] += r["shares"]
    return h

spent = {}
for r in trade_rows:
    spent.setdefault(r["market"], {}).setdefault(r["member"], 0)
    spent[r["market"]][r["member"]] += r["cost"]

for m in markets:
    course = exams[m["exam"]][0]
    pr = m["proposal"]
    if m["status"] == "SETTLED":
        win = m["opt"][m["result"]]["id"]
        if pr["status"] == "ACCEPTED":
            when = pr["at"] + D
        else:
            when = pr["decided_at"]
        m["settle_at"] = when
        for who, hs in holdings(m["id"]).items():
            if hs.get(win, 0) > 0:
                events.append((when, 2, "payout", who, course, hs[win] * UNIT))
        if pr["status"] == "ACCEPTED":
            events.append((when, 2, "reward", pr["by"], course, 10))
    elif m["status"] == "VOID":
        for who, c in spent.get(m["id"], {}).items():
            events.append((m["settle_at"], 2, "refund", who, course, c))

for cid, mem in enroll.items():
    for who in mem:
        events.append((-100 * D, 0, "join", who, cid, 1000))
for eid, (cid, title, at, created) in exams.items():
    if eid in (2, 3):
        for who in enroll[cid]:
            events.append((created, 0, "bonus", who, cid, EXAM_BONUS))

events.sort(key=lambda e: (e[0], e[1]))
pts = {}
lowest = (10 ** 9, None)
bad = False
for (tm, _o, kind, who, cid, amt) in events:
    pts[(who, cid)] = pts.get((who, cid), 0) + amt
    if pts[(who, cid)] < 0:
        sys.stderr.write(f"!! 포인트 음수: {who} 과목{cid} {kind} t={tm} -> {pts[(who, cid)]}\n")
        bad = True
    lowest = min(lowest, (pts[(who, cid)], who))

if bad:
    sys.exit(1)

# 3) 검증: q = 거래 수량 합계
for m in markets:
    for k, o in enumerate(m["opt"]):
        s = sum(r["shares"] for r in trade_rows if r["option"] == o["id"])
        assert s == o["q"], (m["id"], k, s, o["q"])

# ------------------------------------------------------------------ 출력
out = []
w = out.append
w("-- 출제각 시연용 시드 데이터 (db/seed_generator.py 로 생성, 직접 고치지 말고 생성기를 수정한다)")
w("-- 모든 거래 비용·확률·포인트는 Lmsr 공식과 일치하고, market_option.q 는 trade.shares 합계와 같다.")
w("-- 기말·퀴즈 시각은 NOW() 기준 상대값이라 언제 실행해도 상태가 유지된다.")
w("USE ExamOddsDB;")
w("SET NAMES utf8mb4;")
w("")
for (i, name, email, role, pw) in [(m[0], m[1], m[2], m[3], m[4]) for m in members]:
    w(f"INSERT INTO member(id,password,name,email,role,created_at) VALUES({esc(i)},{esc(pw)},{esc(name)},{esc(email)},{esc(role)},{T(-110 * D)});")
w("")
for (cid, name, sem, code) in courses:
    w(f"INSERT INTO course(course_id,name,semester,invite_code) VALUES({cid},{esc(name)},{esc(sem)},{esc(code)});")
for eid, (cid, title, at, created) in exams.items():
    w(f"INSERT INTO exam(exam_id,course_id,title,exam_at,created_at) VALUES({eid},{cid},{esc(title)},{T(at)},{T(created)});")
w("")
for cid, mem in enroll.items():
    for who in mem:
        w(f"INSERT INTO enrollment(member_id,course_id,points,joined_at) VALUES({esc(who)},{cid},{pts[(who, cid)]},{T(-100 * D)});")
w("")
rid, res_rows, disp_rows = 0, [], []
for m in markets:
    w(f"INSERT INTO market(market_id,exam_id,creator_id,type,question,cond_target,cond_rule,cond_evidence,close_at,status,result_option_id,report_count,created_at) VALUES("
      f"{m['id']},{m['exam']},{esc(m['creator'])},{esc(m['type'])},{esc(m['question'])},{esc(m['target'])},{esc(m['rule'])},{esc(m['evid'])},"
      f"{T(m['close'])},{esc(m['status'])},{m['opt'][m['result']]['id'] if m['result'] is not None else 'NULL'},{m['reports']},{T(m['created'])});")
    for o in m["opt"]:
        w(f"INSERT INTO market_option(option_id,market_id,label,q,sort_no) VALUES({o['id']},{m['id']},{esc(o['label'])},{o['q']},{o['sort']});")
w("")
for r in trade_rows:
    memo = esc(r["memo"]) if r["memo"] else "NULL"
    w(f"INSERT INTO trade(trade_id,market_id,option_id,member_id,shares,cost,prob_after,memo,created_at) VALUES("
      f"{r['id']},{r['market']},{r['option']},{esc(r['member'])},{r['shares']},{r['cost']},{r['prob']:.6f},{memo},{T(r['at'])});")
w("")
for m in markets:
    pr = m["proposal"]
    if not pr:
        continue
    rid += 1
    if m["status"] in ("SETTLED",):
        opt = m["opt"][m["result"]]["id"] if pr["status"] == "ACCEPTED" else m["opt"][0]["id"]
    else:
        opt = m["opt"][0]["id"]   # 퀴즈 제안은 모두 '예'
    w(f"INSERT INTO resolution(resolution_id,market_id,proposer_id,option_id,evidence,note,deadline,status,created_at) VALUES("
      f"{rid},{m['id']},{esc(pr['by'])},{opt},{esc(pr['evidence'])},{esc(pr['note'])},{T(pr['at'] + D)},{esc(pr['status'])},{T(pr['at'])});")
    for j, (who, reason) in enumerate(pr["disputes"]):
        w(f"INSERT INTO dispute(resolution_id,member_id,reason,created_at) VALUES({rid},{esc(who)},{esc(reason)},{T(pr['at'] + 90 * (j + 1))});")
w("")
for m in markets:
    if m["reports"]:
        reasons = ["UNJUDGEABLE", "OBVIOUS", "UNJUDGEABLE"]
        for who, rs in zip(["user04", "user05", "user06"], reasons):
            w(f"INSERT INTO report(market_id,member_id,reason,created_at) VALUES({m['id']},{esc(who)},{esc(rs)},{T(-30 * D)});")

print("\n".join(out))

# ------------------------------------------------------------------ 요약 (stderr)
sys.stderr.write(f"시장 {len(markets)}개, 선택지 {opt_id}개, 거래 {len(trade_rows)}건, 판정 {rid}건\n")
for cid in (1,):
    sys.stderr.write("포인트: " + ", ".join(f"{U[w]}={pts[(w, cid)]}" for w in students) + "\n")
sys.stderr.write(f"최저 포인트 {lowest}\n")
for m in markets:
    if m["exam"] in (2, 3):
        pp = prices(m["q"])
        sys.stderr.write(f"  #{m['id']} {m['status']:8} {m['question'][:28]:30} " + " ".join(f"{x * 100:.0f}%" for x in pp) + f"  q={m['q']}\n")

#!/usr/bin/env python3
"""판정 근거 시연용 이미지 생성. 책상 위에 놓고 찍은 시험지처럼 보이게 만든다.
모든 이미지에 '시연용 샘플 · 실제 시험지 아님'을 표시한다.

    python3 db/make_evidence.py
"""
import os, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

FONT_DIR = "/root/Sources/lostfound-video/fonts"
OUT = os.path.join(os.path.dirname(__file__), "..", "src", "main", "webapp", "upload", "evidence")
REG, SEMI = f"{FONT_DIR}/Pretendard-Regular.otf", f"{FONT_DIR}/Pretendard-SemiBold.otf"
random.seed(7)

W, H = 1240, 1650   # 종이


def f(path, size):
    return ImageFont.truetype(path, size)


def paper(title, sub, blocks):
    img = Image.new("RGB", (W, H), (250, 249, 244))
    d = ImageDraw.Draw(img)
    d.text((90, 80), title, font=f(SEMI, 44), fill=(30, 30, 30))
    d.text((90, 140), sub, font=f(REG, 26), fill=(90, 90, 90))
    d.line((90, 190, W - 90, 190), fill=(40, 40, 40), width=3)
    y = 230
    for kind, text in blocks:
        if kind == "q":
            d.text((90, y), text, font=f(SEMI, 32), fill=(25, 25, 25)); y += 56
        elif kind == "t":
            for line in text.split("\n"):
                d.text((130, y), line, font=f(REG, 28), fill=(45, 45, 45)); y += 44
            y += 10
        elif kind == "code":
            lines = text.split("\n")
            h = len(lines) * 40 + 30
            d.rectangle((120, y, W - 120, y + h), fill=(238, 237, 230), outline=(190, 188, 178))
            for i, line in enumerate(lines):
                d.text((145, y + 16 + i * 40), line, font=f(REG, 26), fill=(40, 40, 60))
            y += h + 30
        elif kind == "gap":
            y += text
    d.text((W - 180, H - 90), "- 1 -", font=f(REG, 24), fill=(120, 120, 120))
    return img


def photo(page, name, tilt):
    # 책상 배경 + 그림자 + 기울기 + 노이즈 + 비네팅 + 워터마크
    bg = Image.new("RGB", (W + 360, H + 320), (92, 78, 64))
    px = bg.load()
    for _ in range(0, 1400):
        x, y = random.randrange(bg.width), random.randrange(bg.height)
        c = random.randint(-14, 14)
        r, g, b = px[x, y]
        px[x, y] = (max(0, r + c), max(0, g + c), max(0, b + c))
    bg = bg.filter(ImageFilter.GaussianBlur(1.2))
    shadow = Image.new("RGBA", (W + 360, H + 320), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rectangle((190, 190, 190 + W, 190 + H), fill=(0, 0, 0, 120))
    shadow = shadow.filter(ImageFilter.GaussianBlur(24))
    bg.paste(shadow, (0, 0), shadow)
    pg = page.convert("RGBA")
    # 종이 위 워터마크
    wm = Image.new("RGBA", pg.size, (0, 0, 0, 0))
    wd = ImageDraw.Draw(wm)
    wd.text((150, H // 2 - 40), "시연용 샘플 · 실제 시험지 아님", font=f(SEMI, 70), fill=(200, 40, 30, 70))
    wm = wm.rotate(25, resample=Image.BICUBIC, center=(W // 2, H // 2))
    pg = Image.alpha_composite(pg, wm)
    bg.paste(pg, (180, 160), pg)
    bg = bg.rotate(tilt, resample=Image.BICUBIC, expand=False, fillcolor=(80, 68, 56))
    bg = bg.crop((120, 90, bg.width - 120, bg.height - 90))
    # 비네팅
    vig = Image.new("L", bg.size, 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse((-bg.width * 0.25, -bg.height * 0.2, bg.width * 1.25, bg.height * 1.2), fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(160))
    dark = Image.new("RGB", bg.size, (20, 16, 12))
    bg = Image.composite(bg, dark, vig)
    # 필름 노이즈
    noise = Image.effect_noise(bg.size, 14).convert("RGB")
    bg = ImageChops.blend(bg, ImageChops.add(bg, noise, scale=1, offset=-128), 0.18)
    bg = bg.resize((bg.width * 3 // 4, bg.height * 3 // 4), Image.LANCZOS)
    path = os.path.join(OUT, name)
    bg.save(path, optimize=True)
    print(path, os.path.getsize(path) // 1024, "KB")


os.makedirs(OUT, exist_ok=True)

photo(paper("지능웹설계 중간고사", "1. 객관식 (각 2점, 총 22문항)", [
    ("t", "1. JSP 페이지가 서블릿으로 변환되어 실행되는 순서로 옳은 것은?\n2. 선언문 태그 <%! %>에 선언한 변수의 특징은?\n3. page 디렉티브의 contentType 속성이 하는 일은?\n4. include 디렉티브와 include 액션 태그의 차이는?\n5. useBean 액션 태그의 scope 속성 기본값은?\n6. request 내장 객체의 getParameter() 반환 타입은?\n7. response.sendRedirect()가 호출되면 주소창은?\n8. 폼 전송에서 GET 방식의 특징은?\n9. input type=\"password\"에서 입력 값은?\n10. MultipartRequest의 최대 파일 크기 단위는?\n11. 정규 표현식 ^[a-z]{4,12}$ 와 일치하지 않는 것은?\n12. fmt:setLocale 태그의 value 속성은?\n...\n20. 다음 중 내장 객체가 아닌 것은?\n21. forward와 redirect 중 요청 객체를 유지하는 것은?\n22. ResourceBundle 파일 이름 규칙으로 옳은 것은?"),
]), "sample_midterm_p1.png", -1.6)

photo(paper("지능웹설계 중간고사", "2. 서술형 · 빈칸 채우기", [
    ("q", "서술형 1. request와 response 내장 객체를 비교하여 쓰시오. (15점)"), ("gap", 70),
    ("q", "서술형 2. errorPage 속성과 isErrorPage 속성의 관계를 쓰시오. (10점)"),
    ("t", "(예: page_errorPage.jsp 와 page_errorPage_error.jsp 를 이용해 설명)"), ("gap", 40),
    ("q", "서술형 3. response.sendRedirect()와 forward 방식의 차이를 쓰시오. (10점)"), ("gap", 70),
    ("q", "빈칸 4. 다음은 파일 업로드 코드이다. 빈칸을 채우시오. (10점)"),
    ("code", "MultipartRequest multi = new MultipartRequest(request,\n    realFolder, ( ______ ), \"UTF-8\",\n    new ( ______ )());"),
]), "sample_midterm_p2.png", 1.4)

photo(paper("지능웹설계 중간고사", "3. 코드 작성", [
    ("q", "코드 1. 값을 전달하며 page02.jsp로 이동하는 코드를 쓰시오. (10점)"),
    ("code", "<jsp:forward page=\"page02.jsp\">\n    <jsp:param name=\"id\" value=\"admin\" />\n    <jsp:param name=\"name\" value=\"( ______ )\" />\n</jsp:forward>"),
    ("q", "코드 2. 자바빈즈 Person에 값을 저장하는 코드를 쓰시오. (10점)"),
    ("code", "<jsp:useBean id=\"person\" class=\"ch04.Person\" scope=\"request\" />\n<jsp:setProperty name=\"person\" property=\"( ______ )\" value=\"20201234\" />"),
    ("q", "코드 3. 아래 정규 표현식이 검사하는 입력 형식을 쓰시오. (10점)"),
    ("code", "var regExp = /^[\\w.+-]+@[\\w-]+(\\.[\\w-]+)+$/;"),
]), "sample_midterm_p3.png", -0.8)

photo(paper("지능웹설계 퀴즈 (세션 · 쿠키)", "※ 시연용 퀴즈", [
    ("q", "3. 세션 유효 시간이 기본값인 1,800초일 때, 분 단위로 환산하면 몇 분인가? (5점)"),
    ("t", "① 3분   ② 30분   ③ 180분   ④ 1,800분"),
    ("gap", 20),
    ("q", "2. 세션 유효 시간을 설정하는 메소드는? (5점)"),
    ("t", "① setAttribute()   ② setMaxInactiveInterval()   ③ getId()   ④ invalidate()"),
]), "sample_quiz_q2.png", 1.1)

photo(paper("지능웹설계 퀴즈 (세션 · 쿠키)", "※ 시연용 퀴즈", [
    ("q", "4. 로그인 정보를 세션에 저장하는 코드이다. 빈칸에 알맞은 것은? (10점)"),
    ("code", "session.( ______ )(\"loginId\", id);"),
    ("t", "① getAttribute   ② setAttribute   ③ invalidate   ④ removeAttribute"),
    ("gap", 20),
    ("q", "5. 로그아웃 처리 코드로 알맞은 것은? (10점)"),
    ("t", "① session.setAttribute(\"loginId\", null)\n② session.invalidate()\n③ session.getId()\n④ session.isNew()"),
]), "sample_quiz_q3.png", -1.2)

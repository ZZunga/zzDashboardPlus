"""
make_assets.py - Connect IQ 스토어용 이미지 생성 (zzDashboardPlus)

    python store/make_assets.py            -> store/images/*.png

  cover.png              앱 아이콘(대표 이미지) 500x500, 둘레 10px 여백, 투명 배경
  hero_ko.png / _en.png  히어로 1440x720 (한국어·영어)
  screen{1..5}.png       화면 이미지 500x500 (영어) (업로드 한도 150KB 이하로 저장)

화면 안의 데이터 필드는 tools/preview.py 렌더러로 그린다
(= 앱과 같은 크기표·같은 배치 계산). Pillow·cairosvg 필요. zzGearPlus/store/make_assets.py 와 같은 틀.
"""
import io, math, os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import preview as pv  # noqa: E402

OUT = os.path.join(HERE, "images")
os.makedirs(OUT, exist_ok=True)

# ---- 글꼴 -------------------------------------------------------------------
def _find_font(cands, want="KR"):
    for path in cands:
        if not os.path.exists(path):
            continue
        if path.endswith(".ttc"):
            for i in range(10):
                try:
                    f = ImageFont.truetype(path, 20, index=i)
                    if want in " ".join(f.getname()):
                        return path, i
                except OSError:
                    break
        else:
            return path, 0
    raise SystemExit("한글 글꼴을 찾을 수 없음: " + ", ".join(cands))

KR_BOLD = _find_font(["/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc",
                      "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc",
                      "C:/Windows/Fonts/malgunbd.ttf"])
KR_REG = _find_font(["/usr/share/fonts/opentype/noto/NotoSansCJK-Medium.ttc",
                     "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
                     "C:/Windows/Fonts/malgun.ttf"])
TITILLIUM = os.path.join(ROOT, "tools", "ttf", "TitilliumWeb-Bold.ttf")

def kb(size): return ImageFont.truetype(KR_BOLD[0], size, index=KR_BOLD[1])
def kr(size): return ImageFont.truetype(KR_REG[0], size, index=KR_REG[1])
def ti(size): return ImageFont.truetype(TITILLIUM, size)

RED = (255, 85, 0)
BLUE_LINE = (0, 120, 215)

def device(screen, side=16, top=22, bottom=30, radius=26):
    """화면 둘레에 무광 검정 사이클 컴퓨터 본체를 그린다 (로고 없음)."""
    sw, sh = screen.size
    W, H = sw + side * 2, sh + top + bottom
    ss = 3
    body = Image.new("RGBA", (W * ss, H * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(body)
    d.rounded_rectangle([0, 0, W * ss - 1, H * ss - 1], radius=radius * ss, fill=(28, 30, 34, 255))
    d.rounded_rectangle([3 * ss, 3 * ss, W * ss - 3 * ss, H * ss - 3 * ss], radius=(radius - 3) * ss,
                        outline=(58, 62, 70, 255), width=2 * ss)
    d.rounded_rectangle([(side - 4) * ss, (top - 4) * ss, (side + sw + 4) * ss, (top + sh + 4) * ss],
                        radius=6 * ss, fill=(8, 9, 11, 255))
    body = body.resize((W, H), Image.LANCZOS)
    body.paste(screen, (side, top))
    # 유리 반사 한 줄
    gl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gl)
    gd.polygon([(side, top), (side + sw * 0.55, top), (side + sw * 0.25, top + sh), (side, top + sh)],
               fill=(255, 255, 255, 14))
    body.alpha_composite(gl)
    return body


def shadowed(img, blur=18, offset=(0, 14), alpha=110):
    pad = blur * 3
    W, H = img.size
    out = Image.new("RGBA", (W + pad * 2, H + pad * 2), (0, 0, 0, 0))
    sh = Image.new("RGBA", out.size, (0, 0, 0, 0))
    mask = img.split()[3].point(lambda a: a * alpha // 255)
    sh.paste(Image.new("RGBA", img.size, (0, 0, 0, 255)), (pad + offset[0], pad + offset[1]), mask)
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    out.alpha_composite(sh)
    out.alpha_composite(img, (pad, pad))
    return out, pad


def gradient(W, H, top, bottom):
    g = Image.new("RGB", (1, H))
    for y in range(H):
        t = y / max(1, H - 1)
        g.putpixel((0, y), tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return g.resize((W, H)).convert("RGBA")


def save_png(img, name, limit_kb):
    path = os.path.join(OUT, name)
    rgb = img
    buf = io.BytesIO()
    img.save(buf, "PNG", optimize=True)
    if limit_kb and buf.tell() > limit_kb * 1024:
        has_alpha = img.mode == "RGBA"
        for colors in (256, 192, 128):
            q = img.convert("RGBA").quantize(colors=colors, method=Image.FASTOCTREE, dither=Image.FLOYDSTEINBERG)
            buf = io.BytesIO()
            q.save(buf, "PNG", optimize=True)
            if buf.tell() <= limit_kb * 1024:
                break
    with open(path, "wb") as f:
        f.write(buf.getvalue())
    print("  %-18s %4dx%-4d %6.1f KB" % (name, img.size[0], img.size[1], buf.tell() / 1024))






# ---- 화면 합성 ------------------------------------------------------------------
BLUE = (0, 150, 220)


def page(rows, sw, sh, dark):
    """rows: [ (h, [ (w, kwargs), ... ]), ... ]  kwargs 는 pv.render 인자"""
    bg = (23, 24, 29) if (dark and sw >= 480) else ((0, 0, 0) if dark else (255, 255, 255))
    img = Image.new("RGB", (sw, sh), bg)
    dr = ImageDraw.Draw(img)
    lw = 2 if sw >= 480 else 1
    y = 0
    for ri, (h, cells) in enumerate(rows):
        x = 0
        for ci, (w, kw) in enumerate(cells):
            img.paste(pv.render(w, h, sw, dark=dark, **kw).convert("RGB"), (x, y))
            x += w
            if ci < len(cells) - 1:
                dr.line([x, y, x, y + h - 1], fill=BLUE_LINE, width=lw)
                x += lw
        y += h
        if ri < len(rows) - 1:
            dr.line([0, y, sw, y], fill=BLUE_LINE, width=lw)
            y += lw
    return img


# 자주 쓰는 칸 내용
SPD = dict(upper=("Speed/Avg", "28.₄", "24.₁"), lower=("Heartrate", "142"))
SPD_BAR = dict(upper=("Speed/Avg", "28.₄", "24.₁"), lower=("Heartrate", "142"),
               bar=("hr", 3, 0.45))
PWR = dict(upper=("3s Power/NP", "245", "228"), lower=("Cadence/Lap", "92", "88"),
           bar=("pw", 4, 0.55))
BUF = dict(upper=("Goal Distance", "86.4"), lower=("Time Buffer", "+1:24"))
BUF_X = dict(upper=("Goal Distance", "86.4"), lower=("Time Buffer", "+1:24"),
             extra=("wind", 165))
ETA = dict(upper=("ETA Time", "15:42"), lower=("Remain Time", "3:21"))
GEAR = dict(upper=("Gears Combo", "50·34"), lower=("Grade", "7.₂"))
GRADE_X = dict(upper=("Speed", "31.₀"), lower=("Altitude", "842"), extra=("Grade", "7"))
HRZ_X = dict(upper=("Heartrate/Avg", "142", "128"), lower=("3s Power", "245"),
             extra=("HRZ", "3"), bar=("hr", 3, 0.45))
CAD = dict(upper=("Cadence", "92"), lower=("Timer Time", "4:12"))
TIME = dict(upper=("Elapsed Time", "4:38"), lower=("Elapsed Distance", "112.6"))


def page_840_two(dark=False):           # 246x322 : 위아래 두 칸
    return page([(160, [(246, SPD_BAR)]), (161, [(246, BUF_X)])], 246, 322, dark)


def page_1050_big(dark=True):           # 480x800 : 큰 칸 + 넓은 칸 + 반쪽 칸 두 개
    return page([
        (399, [(480, PWR)]),
        (199, [(480, BUF_X)]),
        (198, [(239, ETA), (239, GEAR)]),
    ], 480, 800, dark)


def page_1040_quad(dark=False):         # 282x470 : 네 칸
    hr_x = dict(upper=("Heartrate", "142"), lower=("3s Power", "245"), extra=("HRZ", "3"))
    grade_x = dict(upper=("Speed", "31.\u2080"), lower=("Altitude", "842"), extra=("Grade", "7"))
    wind_x = dict(upper=("Goal Distance", "86.4"), lower=("Time Buffer", "+1:24"),
                  extra=("wind", 165))
    return page([
        (234, [(140, hr_x), (141, grade_x)]),
        (235, [(140, wind_x), (141, GEAR)]),
    ], 282, 470, dark)


def page_850_dark(dark=True):           # 420x600 : 두 칸 (검정)
    return page([(299, [(420, HRZ_X)]), (300, [(420, BUF_X)])], 420, 600, dark)


def page_540_ten(dark=False):           # 246x322 : 10분할 (타이틀 자동 숨김)
    simple_spd = dict(upper=("Speed/Avg", "28.\u2084", "24.\u2081"), lower=("Heartrate", "142"))
    simple_pwr = dict(upper=("3s Power", "245"), lower=("Cadence", "92"))
    simple_hr = dict(upper=("Heartrate", "142"), lower=("Timer Time", "4:12"))
    vals = [simple_spd, simple_pwr, TIME, BUF, ETA, GEAR, simple_hr, CAD,
            dict(upper=("Altitude", "842"), lower=("Grade", "7.\u2082")), simple_spd]
    lw = 1
    hs = [(322 - 4 * lw) // 5] * 5
    hs[-1] += (322 - 4 * lw) - sum(hs)
    w1 = (246 - lw) // 2
    rows = []
    for i, h in enumerate(hs):
        rows.append((h, [(w1, vals[2 * i]), (246 - lw - w1, vals[2 * i + 1])]))
    return page(rows, 246, 322, dark)


# ---- 1) 대표 이미지 500x500 --------------------------------------------------------
def make_cover():
    S = 4
    W = 500 * S
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    p = 10 * S
    d.rounded_rectangle([p, p, W - p - 1, W - p - 1], radius=34 * S, fill=(18, 28, 42, 255))
    sx0, sy0, sx1, sy1 = 58 * S, 46 * S, 442 * S, 322 * S
    d.rounded_rectangle([sx0, sy0, sx1, sy1], radius=22 * S, fill=(246, 247, 249, 255))
    ink = (22, 26, 34, 255)
    gray = (110, 118, 132, 255)

    # 위 칸 : 타이틀 + 값 두 개
    d.text(((sx0 + sx1) / 2, sy0 + 12 * S), "SPEED  /  AVG", font=ti(20 * S), fill=gray, anchor="ma")
    d.text((sx0 + 96 * S, sy0 + 74 * S), "28", font=ti(72 * S), fill=ink, anchor="mm")
    d.text((sx0 + 138 * S, sy0 + 88 * S), ".4", font=ti(42 * S), fill=ink, anchor="lm")
    d.text((sx1 - 96 * S, sy0 + 74 * S), "24", font=ti(72 * S), fill=ink, anchor="mm")
    d.text((sx1 - 54 * S, sy0 + 88 * S), ".1", font=ti(42 * S), fill=ink, anchor="lm")

    # 가운데 존 막대
    by = sy0 + 126 * S
    bx0, bx1 = sx0 + 16 * S, sx1 - 16 * S
    zw = (bx1 - bx0) / 5.0
    zc = [(150, 150, 150), (0, 90, 255), (0, 180, 60), (250, 205, 0), (240, 50, 40)]
    for i in range(5):
        d.rectangle([bx0 + zw * i, by, bx0 + zw * (i + 1) - 4 * S, by + 11 * S], fill=zc[i] + (255,))
    mx = bx0 + zw * 2 + zw * 0.45
    d.polygon([(mx - 13 * S, by + 13 * S), (mx, by - 2 * S), (mx + 13 * S, by + 13 * S)], fill=ink)

    # 아래 칸 : 타이틀 + 값 + 추가 데이터
    d.text((sx0 + 20 * S, sy0 + 156 * S), "TIME BUFFER", font=ti(20 * S), fill=gray, anchor="la")
    d.text((sx1 - 20 * S, sy0 + 156 * S), "HRZ", font=ti(20 * S), fill=gray, anchor="ra")
    d.text((sx0 + 20 * S, sy0 + 250 * S), "+1:24", font=ti(72 * S), fill=ink, anchor="ls")
    d.text((sx1 - 20 * S, sy0 + 250 * S), "3", font=ti(72 * S), fill=(0, 120, 200, 255), anchor="rs")

    d.text((W / 2, 388 * S), "zzDashboardPlus", font=ti(58 * S), fill=(255, 255, 255, 255), anchor="mm")
    cap = "2 VALUES  /  ZONES  /  BUFFER"
    cf = ti(19 * S)
    spacing = 1.6 * S
    total = sum(d.textlength(ch, font=cf) + spacing for ch in cap) - spacing
    cxp = W / 2 - total / 2
    for ch in cap:
        d.text((cxp, 448 * S), ch, font=cf, fill=(90, 200, 255, 255), anchor="lm")
        cxp += d.textlength(ch, font=cf) + spacing
    img = img.resize((500, 500), Image.LANCZOS)
    save_png(img, "cover.png", 300)


# ---- 2) 히어로 1440x720 ------------------------------------------------------------
HERO_TXT = {
    "ko": dict(kicker="Garmin Edge 데이터 필드",
               title="zz대시보드", tag="데이터 2개 + 존 막대 + 바람 + 여유시간",
               bullets=[((90, 200, 255), "한 칸에 원하는 값 두 가지를 큰 글씨로"),
                        ((120, 230, 140), "심박존·파워존 막대와 추가 데이터까지 같은 칸에"),
                        ((255, 190, 80), "컷오프 대비 여유시간으로 브레베 페이스 확인")],
               devices="Edge 540 · 550 · 840 · 850 · 1040 · 1050 · 1060"),
    "en": dict(kicker="Garmin Edge Data Field",
               title="zzDashboard", tag="Two values + zone bar + wind + time buffer",
               bullets=[((90, 200, 255), "Two values of your choice, large and readable"),
                        ((120, 230, 140), "Zone bar and one extra value in the same field"),
                        ((255, 190, 80), "Time buffer against your cutoff pace")],
               devices="Edge 540 · 550 · 840 · 850 · 1040 · 1050 · 1060"),
}


def grid_bg(img, color):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for x in range(0, img.size[0], 60):
        d.line([x, 0, x, img.size[1]], fill=color + (16,), width=2)
    for y in range(0, img.size[1], 60):
        d.line([0, y, img.size[0], y], fill=color + (16,), width=2)
    img.alpha_composite(layer)


def make_hero(lang):
    t = HERO_TXT[lang]
    W, H = 1440, 720
    img = gradient(W, H, (10, 26, 44), (8, 10, 14))
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([820, -120, 1620, 700], fill=(0, 140, 220, 70))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(120)))
    grid_bg(img, (120, 200, 255))

    big = device(page_1050_big(dark=True), side=22, top=30, bottom=40, radius=34)
    big = big.resize((int(big.width * 0.70), int(big.height * 0.70)), Image.LANCZOS)
    small = device(page_840_two(dark=False), side=16, top=22, bottom=30, radius=26)
    small = small.resize((int(small.width * 1.12), int(small.height * 1.12)), Image.LANCZOS)
    b, bp = shadowed(big, blur=22, offset=(0, 18), alpha=150)
    s_, sp = shadowed(small, blur=18, offset=(0, 14), alpha=170)
    img.alpha_composite(b, (1040 - bp, 52 - bp))
    img.alpha_composite(s_, (800 - sp, 222 - sp))

    d = ImageDraw.Draw(img)
    x = 96
    d.text((x, 150), t["kicker"], font=kr(30), fill=(150, 200, 235))
    if lang == "ko":
        f = kb(96)
        d.text((x - 4, 190), t["title"], font=f, fill=(255, 255, 255))
    else:
        f = ti(104)
        d.text((x - 4, 176), t["title"], font=f, fill=(255, 255, 255))
    tw_ = d.textlength(t["title"], font=f)
    d.text((x + tw_ + 2, 176 if lang == "ko" else 168), "+", font=ti(118), fill=(0, 170, 255))
    tag_f = kb(32) if lang == "ko" else ti(34)
    while d.textlength(t["tag"], font=tag_f) > 660:
        tag_f = kb(tag_f.size - 1) if lang == "ko" else ti(tag_f.size - 1)
    d.text((x, 336), t["tag"], font=tag_f, fill=(225, 240, 250))
    y = 418
    for color, line in t["bullets"]:
        d.ellipse([x, y + 12, x + 14, y + 26], fill=color)
        d.text((x + 30, y), line, font=kr(26) if lang == "ko" else ti(29), fill=(235, 243, 250))
        y += 52
    d.text((x, 610), t["devices"], font=kr(22) if lang == "ko" else ti(24), fill=(140, 175, 205))
    save_png(img.convert("RGB"), "hero_%s.png" % lang, 0)


# ---- 3) 화면 이미지 500x500 ----------------------------------------------------------
SCREENS = [
    ("screen1", page_840_two, False,
     ("Two values in one field", "Pick any two of nearly forty values, top and bottom")),
    ("screen2", page_1050_big, True,
     ("Zone bar in the same field", "Heart rate or power zone, with a marker for where you are")),
    ("screen3", page_850_dark, True,
     ("Time buffer for brevets", "Ahead of or behind your cutoff pace, at a glance")),
    ("screen4", page_1040_quad, False,
     ("One extra value on the side", "Wind, zone or grade next to the two main values")),
    ("screen5", page_540_ten, False,
     ("Fits any field size", "Down to one slot of a 10-field layout")),
]


def make_screen(name, page_fn, dark, cap):
    W = 500
    img = gradient(W, W, (240, 246, 252), (218, 230, 243)) if not dark else gradient(W, W, (12, 28, 46), (8, 10, 14))
    d = ImageDraw.Draw(img)
    title_c = (18, 30, 50) if not dark else (255, 255, 255)
    sub_c = (78, 95, 120) if not dark else (165, 200, 225)

    def fit(make, size, text, maxw=468):
        while size > 12 and d.textlength(text, font=make(size)) > maxw:
            size -= 1
        return make(size)
    d.text((W / 2, 30), cap[0], font=fit(ti, 28, cap[0]), fill=title_c, anchor="mm")
    d.text((W / 2, 62), cap[1], font=fit(ti, 19, cap[1]), fill=sub_c, anchor="mm")

    scr = page_fn(dark)
    if scr.height > 340:
        dev = device(scr, side=22, top=30, bottom=40, radius=34)
        k = 400 / dev.height
        dev = dev.resize((int(dev.width * k), int(dev.height * k)), Image.LANCZOS)
    else:
        dev = device(scr)
    sh, sp = shadowed(dev, blur=12, offset=(0, 8), alpha=120)
    img.alpha_composite(sh, ((W - dev.width) // 2 - sp, 88 - sp))
    save_png(img.convert("RGB"), "%s.png" % name, 150)


def main():
    print("store/images:")
    make_cover()
    make_hero("ko")
    make_hero("en")
    for name, fn, dark, cap in SCREENS:
        make_screen(name, fn, dark, cap)


if __name__ == "__main__":
    main()

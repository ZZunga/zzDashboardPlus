# -*- coding: utf-8 -*-
"""
preview.py - zzDashboardPlus 데이터 필드를 앱과 같은 배치로 그리는 렌더러.
스토어 이미지(store/make_assets.py)에서 사용한다.

  render(w, h, sw, dark, upper, lower, extra, bar) -> PIL.Image (한 칸)

배치는 resources/layouts/layouts.xml + onUpdate() 와 같다.
  타이틀 : y 2% (위) / 53% (아래), FONT_XTINY 근사
  값     : y 26% (위) / 78% (아래), mainFont 비트맵, 세로 가운데
  한 값  : 가운데 (추가 데이터가 있으면 아래 값은 왼쪽으로)
  두 값  : 좁은 칸 3%/97% 좌우 정렬, 넓은 칸 25%/75% 가운데 정렬
"""
import os, re
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TTF = os.path.join(HERE, "ttf", "TitilliumWeb-Bold.ttf")

# 화면 폭 -> 기기 폴더와 mainFont 크기
DEV = {246: ("resources-edge540", 28), 282: ("resources-edge1040", 38),
       420: ("resources-edge550", 52), 480: ("resources-edge1050", 60)}

_fnt_cache = {}


def _load_fnt(sw):
    if sw in _fnt_cache:
        return _fnt_cache[sw]
    folder, size = DEV[sw]
    base = os.path.join(ROOT, folder, "fonts", "TitilliumWeb-dashboard-%d" % size)
    info, chars = {}, {}
    page = None
    for line in open(base + ".fnt", encoding="utf-8"):
        kv = dict(re.findall(r'(\w+)=("[^"]*"|[-\d]+)', line))
        if line.startswith("common"):
            info.update({k: int(v) for k, v in kv.items() if v.lstrip("-").isdigit()})
        elif line.startswith("page"):
            page = kv["file"].strip('"')
        elif line.startswith("char "):
            c = {k: int(v) for k, v in kv.items()}
            chars[c["id"]] = c
    sheet = Image.open(os.path.join(os.path.dirname(base), page)).convert("RGBA")
    _fnt_cache[sw] = (info, chars, sheet)
    return _fnt_cache[sw]


def text_w(sw, s):
    _, chars, _ = _load_fnt(sw)
    return sum(chars[ord(c)]["xadvance"] for c in s if ord(c) in chars)


def draw_bmp(img, sw, s, x, y, color, anchor="l", vcenter=False):
    """y = 글자 윗줄(라인 톱). vcenter 면 y 가 세로 가운데."""
    info, chars, sheet = _load_fnt(sw)
    w = text_w(sw, s)
    if anchor == "c":
        x -= w // 2
    elif anchor == "r":
        x -= w
    if vcenter:
        y -= info["lineHeight"] // 2
    for ch in s:
        c = chars.get(ord(ch))
        if c is None:
            continue
        if c["width"] > 0:
            g = sheet.crop((c["x"], c["y"], c["x"] + c["width"], c["y"] + c["height"]))
            tint = Image.new("RGBA", g.size, color + (0,))
            tint.putalpha(g.getchannel("A"))
            img.alpha_composite(tint, (int(x + c["xoffset"]), int(y + c["yoffset"])))
        x += c["xadvance"]
    return w


def xtiny(sw):
    return ImageFont.truetype(TTF, max(11, int(round(sw * 0.058))))


# 가민 색 (밝은 배경 / 검정 배경)
HRZ_DARK = [(85, 85, 85), (170, 170, 170), (0, 0, 255), (0, 128, 0), (255, 255, 0), (255, 0, 0)]
HRZ_LITE = [(170, 170, 170), (170, 170, 170), (0, 0, 255), (0, 255, 0), (255, 255, 0), (255, 0, 0)]
PWZ_DARK = [(85, 85, 85), (0, 0, 170), (0, 128, 0), (255, 170, 0), (170, 0, 170), (170, 0, 0), (170, 0, 0), (0, 0, 0)]
PWZ_LITE = [(170, 170, 170), (0, 0, 255), (0, 255, 0), (255, 255, 0), (255, 170, 170), (255, 0, 0), (255, 0, 0), (255, 255, 255)]


def _bar(img, w, h, fg, dark, kind, zone, dec):
    d = ImageDraw.Draw(img)
    edge = 4
    n = 5 if kind == "hr" else 7
    zone_w = (w - edge * 2) / float(n)
    y_bar = h * 0.5 - edge * 0.5
    cols = (HRZ_DARK if dark else HRZ_LITE) if kind == "hr" else (PWZ_DARK if dark else PWZ_LITE)
    for i in range(n):
        c = cols[i + 1] if kind == "hr" else cols[i]
        d.rectangle([edge + zone_w * i, y_bar, edge + zone_w * i + zone_w - 2, y_bar + edge], fill=c)
    if kind == "hr" and zone == 0:
        center = edge
    else:
        center = edge + zone_w * (zone - 1) + zone_w * dec
    d.polygon([(center - edge, y_bar + edge), (center, y_bar), (center + edge, y_bar + edge)], fill=fg)


def _wind(img, w, h, deg, dark):
    d = ImageDraw.Draw(img)
    import math
    x, y, r = w * 0.9, h * 0.75, w * 0.07
    rad = math.radians(deg)
    r2 = math.pi * 0.8
    pts = [(x + r * math.sin(rad), y - r * math.cos(rad)),
           (x + r * math.sin(rad + r2), y - r * math.cos(rad + r2)),
           (x + r * math.sin(rad - r2), y - r * math.cos(rad - r2))]
    dd = deg % 360
    if dd < 45 or dd >= 315:
        c = (0, 0, 255)
    elif 150 <= dd < 210:
        c = (255, 0, 0)
    else:
        c = (170, 170, 170)
    d.polygon(pts, fill=c)


def render(w, h, sw, dark=False, upper=None, lower=None, extra=None, bar=None):
    """upper/lower = (타이틀, 값) 또는 (타이틀, 값1, 값2)
       extra = ("HRZ", "3") / ("Grade", "7") / ("wind", 150도) 또는 None
       bar = ("hr", 존, 소수) / ("pw", 존, 소수) 또는 None"""
    bg = (23, 24, 29) if (dark and sw >= 480) else ((0, 0, 0) if dark else (255, 255, 255))
    fg = (255, 255, 255) if dark else ((49, 49, 82) if sw >= 480 else (0, 0, 0))
    img = Image.new("RGBA", (w, h), bg + (255,))
    d = ImageDraw.Draw(img)
    xf = xtiny(sw)
    narrow = (w < sw * 0.6)             # 반쪽 폭 = singleLayout (좌우 정렬)
    info, _, _ = _load_fnt(sw)
    show_title = (h >= info["lineHeight"] * 2)      # 앱과 같은 규칙

    for part, (ty, vy) in (("u", (0.02, 0.26)), ("l", (0.53, 0.78))):
        item = upper if part == "u" else lower
        if item is None:
            continue
        title = item[0]
        vals = item[1:]
        tx = w * 0.5
        if part == "l" and extra is not None and len(vals) == 1:
            vw = text_w(sw, vals[0])
            tw = d.textlength(title, font=xf)
            tx = w * 0.03 + max(vw, tw) * 0.5
            draw_bmp(img, sw, vals[0], w * 0.03 + vw * 0.5, h * vy, fg, anchor="c", vcenter=True)
        elif len(vals) == 1:
            draw_bmp(img, sw, vals[0], w * 0.5, h * vy, fg, anchor="c", vcenter=True)
        elif narrow:
            draw_bmp(img, sw, vals[0], w * 0.03, h * vy, fg, anchor="l", vcenter=True)
            draw_bmp(img, sw, vals[1], w * 0.97, h * vy, fg, anchor="r", vcenter=True)
        else:
            draw_bmp(img, sw, vals[0], w * 0.25, h * vy, fg, anchor="c", vcenter=True)
            draw_bmp(img, sw, vals[1], w * 0.75, h * vy, fg, anchor="c", vcenter=True)
        if show_title:
            d.text((tx, h * ty), title, font=xf, fill=fg, anchor="ma")

    if extra is not None:
        if extra[0] == "wind":
            _wind(img, w, h, extra[1], dark)
        else:
            if show_title:
                d.text((w * 0.97, h * 0.52), extra[0], font=xf, fill=fg, anchor="ra")
            draw_bmp(img, sw, extra[1], w * 0.97, h * 0.78, fg, anchor="r", vcenter=True)
    if bar is not None:
        _bar(img, w, h, fg, dark, bar[0], bar[1], bar[2])
    return img

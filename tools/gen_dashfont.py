# -*- coding: utf-8 -*-
"""
zzDashboard mainFont (BMFont text .fnt + 1-page RGBA PNG) generator.

Reproduces the AngelCode BMFont output already in the repo
(TitilliumWeb-dashboard-28/38/60) so a new size drops in with identical
vertical metrics:
  size=-N  => em size N px
  base     = font ascent, lineHeight = ascent + descent
  yoffset  = ink top measured from the ascender line  (PIL anchor "la")
  png      = RGBA, R=G=B=A=coverage, alphaChnl=0
  chars    = ASCENDING codepoint order (CIQ requirement)

usage: python3 gen_dashfont.py <outdir> <px> [px ...]
"""
import sys, os
from PIL import Image, ImageDraw, ImageFont

TTF = "/home/claude/zzGearPlus/tools/ttf/TitilliumWeb-Bold.ttf"
CODES = ([43, 45, 46] + list(range(48, 58)) + [58, 95, 178, 179, 183, 185, 8304]
         + list(range(8308, 8314)) + list(range(8320, 8330)))
SUBS = list(range(8320, 8330))      # 아래첨자 : 아랫변을 본문 숫자와 맞춘다
PAD = 1  # BMFont spacing=1,1


def build(px, outdir):
    font = ImageFont.truetype(TTF, px)
    ascent, descent = font.getmetrics()
    base, lineh = ascent, ascent + descent

    glyphs = []
    for cp in sorted(CODES):
        ch = chr(cp)
        w = max(1, int(font.getlength(ch) * 2) + px * 2)
        h = lineh + px * 2
        img = Image.new("L", (w, h), 0)
        ImageDraw.Draw(img).text((px, px), ch, font=font, fill=255, anchor="la")
        bb = img.getbbox()
        if bb is None:  # blank glyph (shouldn't happen for this charset)
            glyphs.append((cp, None, 0, 0, round(font.getlength(ch))))
            continue
        x0, y0, x1, y1 = bb
        crop = img.crop(bb)
        glyphs.append((cp, crop, x0 - px, y0 - px, round(font.getlength(ch))))

    # 아래첨자 세로 맞춤 : TTF 원래 위치는 베이스라인보다 아래로 내려가 있어서
    # 소수점 자리가 본문 숫자보다 처져 보인다. 기존 BMFont 로 뽑은 시트와 같게,
    # 아래첨자 묶음 전체를 숫자 '0' 의 아랫변에 맞춰 끌어올린다.
    bottoms = dict((g[0], g[3] + g[1].size[1]) for g in glyphs if g[1] is not None)
    if 48 in bottoms and 8320 in bottoms:
        dy = bottoms[48] - bottoms[8320]
        if dy != 0:
            for i in range(len(glyphs)):
                if glyphs[i][0] in SUBS:
                    cp, crop, xo, yo, adv = glyphs[i]
                    glyphs[i] = (cp, crop, xo, yo + dy, adv)

    # shelf-pack, widest first, into a sheet ~1.3:1 like the existing pages
    order = sorted([g for g in glyphs if g[1] is not None],
                   key=lambda g: -g[1].size[1])
    total = sum((g[1].size[0] + PAD) * (g[1].size[1] + PAD) for g in order)
    sheet_w = max(g[1].size[0] for g in order)
    import math
    sheet_w = max(sheet_w, int(math.sqrt(total * 1.35)))
    pos, shelf_y, x, shelf_h = {}, 0, 0, 0
    for cp, crop, _, _, _ in order:
        gw, gh = crop.size
        if x + gw > sheet_w:
            shelf_y += shelf_h + PAD
            x, shelf_h = 0, 0
        pos[cp] = (x, shelf_y)
        x += gw + PAD
        shelf_h = max(shelf_h, gh)
    sheet_h = shelf_y + shelf_h
    sheet = Image.new("L", (sheet_w, sheet_h), 0)
    for cp, crop, _, _, _ in order:
        sheet.paste(crop, pos[cp])
    rgba = Image.merge("RGBA", (sheet, sheet, sheet, sheet))

    base_name = "TitilliumWeb-dashboard-%d" % px
    os.makedirs(outdir, exist_ok=True)
    rgba.save(os.path.join(outdir, base_name + "_0.png"))

    out = []
    out.append('info face="Titillium Web" size=-%d bold=0 italic=0 charset="" '
               'unicode=1 stretchH=100 smooth=1 aa=2 padding=0,0,0,0 '
               'spacing=1,1 outline=0' % px)
    out.append('common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 '
               'packed=0 alphaChnl=0 redChnl=0 greenChnl=0 blueChnl=0'
               % (lineh, base, sheet_w, sheet_h))
    out.append('page id=0 file="%s_0.png"' % base_name)
    out.append('chars count=%d' % len(glyphs))
    for cp, crop, xo, yo, adv in glyphs:          # already ascending
        gw, gh = crop.size if crop is not None else (0, 0)
        px_, py_ = pos.get(cp, (0, 0))
        out.append('char id=%-4d x=%-5d y=%-5d width=%-5d height=%-5d '
                   'xoffset=%-5d yoffset=%-5d xadvance=%-5d page=0  chnl=15'
                   % (cp, px_, py_, gw, gh, xo, yo, adv))
    out.append('kernings count=0')
    with open(os.path.join(outdir, base_name + ".fnt"), "w",
              encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    print("%s  base=%d lineHeight=%d sheet=%dx%d  '0' h=%d adv=%d"
          % (base_name, base, lineh, sheet_w, sheet_h,
             dict((g[0], g[1].size[1]) for g in order)[48],
             dict((g[0], g[4]) for g in glyphs)[48]))


if __name__ == "__main__":
    outdir = sys.argv[1]
    for a in sys.argv[2:]:
        build(int(a), outdir)

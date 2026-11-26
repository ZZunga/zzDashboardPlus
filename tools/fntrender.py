# -*- coding: utf-8 -*-
"""BMFont .fnt + png 로 문자열을 그려보는 확인용 렌더러 (기기와 같은 방식)."""
import re, sys
from PIL import Image


def load(fnt_path):
    info, chars = {}, {}
    page = None
    for line in open(fnt_path, encoding="utf-8"):
        kv = dict(re.findall(r'(\w+)=("[^"]*"|[-\d]+)', line))
        if line.startswith("common"):
            info.update({k: int(v) for k, v in kv.items() if v.lstrip('-').isdigit()})
        elif line.startswith("page"):
            page = kv["file"].strip('"')
        elif line.startswith("char "):
            c = {k: int(v) for k, v in kv.items()}
            chars[c["id"]] = c
    import os
    sheet = Image.open(os.path.join(os.path.dirname(fnt_path), page)).convert("RGBA")
    return info, chars, sheet


def draw(fnt_path, text, fg=(255, 255, 255), bg=(0, 0, 0)):
    info, chars, sheet = load(fnt_path)
    w = sum(chars[ord(ch)]["xadvance"] for ch in text if ord(ch) in chars)
    h = info["lineHeight"]
    img = Image.new("RGBA", (w + 4, h + 4), bg + (255,))
    x = 2
    for ch in text:
        c = chars.get(ord(ch))
        if c is None:
            continue
        if c["width"] > 0:
            g = sheet.crop((c["x"], c["y"], c["x"] + c["width"], c["y"] + c["height"]))
            tint = Image.new("RGBA", g.size, fg + (0,))
            tint.putalpha(g.getchannel("A"))
            img.alpha_composite(tint, (x + c["xoffset"], 2 + c["yoffset"]))
        x += c["xadvance"]
    # 베이스라인 표시
    px = img.load()
    for i in range(img.size[0]):
        px[i, 2 + info["base"]] = (255, 0, 0, 255)
    return img


if __name__ == "__main__":
    out = draw(sys.argv[1], sys.argv[2])
    scale = int(sys.argv[3]) if len(sys.argv) > 3 else 2
    out.resize((out.size[0] * scale, out.size[1] * scale), Image.NEAREST).save(sys.argv[4])

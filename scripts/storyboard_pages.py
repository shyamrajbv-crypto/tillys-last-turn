"""storyboard_pages.py STILLS_DIR OUT_PREFIX [COLS ROWS_PER_PAGE]  -> prefix-page1.jpg ... + prefix.jpg

Puts every 4-digit still on captioned storyboard pages: the frame time, the frame number and
the line of the narration that is being spoken at that moment (voice.words.json + script.txt).
"""
import glob, json, os, re, sys
from PIL import Image, ImageDraw, ImageFont

if len(sys.argv) < 3:
    sys.exit(__doc__)
stills, out = sys.argv[1], sys.argv[2]
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 4
rows = int(sys.argv[4]) if len(sys.argv) > 4 else 4
FPS = 24

files = sorted(glob.glob(os.path.join(stills, "[0-9][0-9][0-9][0-9].jpg")))
if not files:
    sys.exit("No stills in " + stills)

lines = [l.strip() for l in open("script.txt", encoding="utf-8") if l.strip()]
lines = [l for l in lines if not l.startswith("#")]
words = json.load(open("voice.words.json", encoding="utf-8"))


def clean(w):
    return re.sub(r"[^\w']", "", w.lower())


# group the timed words into the script lines, by counting the words of each line
spans, k = [], 0
for line in lines:
    n = len([x for x in line.split() if clean(x)])
    chunk = words[k:k + n]
    if len(chunk) < n:
        spans = None
        break
    spans.append((chunk[0]["s"] - 0.15, chunk[-1]["e"], line))
    k += n
if not spans or k != len(words):                              # fallback: spread lines over the voice
    tot = sum(len(l) for l in lines)
    acc, t0, t1, spans = 0, words[0]["s"], words[-1]["e"], []
    for l in lines:
        a = t0 + (t1 - t0) * acc / tot
        acc += len(l)
        b = t0 + (t1 - t0) * acc / tot
        spans.append((a, b, l))


def line_at(t):
    cur = None
    for a, b, l in spans:
        if a <= t + 0.20:
            cur = (a, b, l)
        if a <= t + 0.20 <= b:
            return l
    if cur is None:
        return spans[0][2]
    if t > cur[1] + 1.2 or t < spans[0][0] - 0.25:
        return ""
    return cur[2]


BG, CARD, EDGE = (11, 16, 30), (15, 22, 40), (44, 58, 92)
GOLD, TEXT, DIM = (255, 214, 130), (228, 235, 248), (140, 154, 184)
M, G, S = 48, 22, 0.9                                       # margin, gap, border
tile_w = 400
tile_h = int(round(tile_w * 16 / 9))

f_head = ImageFont.load_default(size=30)
f_sub = ImageFont.load_default(size=20)
f_time = ImageFont.load_default(size=21)
f_cap = ImageFont.load_default(size=19)


def wrap(draw, text, font, width):
    out, cur = [], ""
    for word in text.split():
        trial = (cur + " " + word).strip()
        if draw.textlength(trial, font=font) <= width or not cur:
            cur = trial
        else:
            out.append(cur)
            cur = word
    if cur:
        out.append(cur)
    return out[:3]


HEADER, FOOT, CAP_H = 108, 36, 96
row_h = tile_h + CAP_H + G
page_w = M * 2 + cols * tile_w + (cols - 1) * G
per_page = cols * rows
pages = [files[i:i + per_page] for i in range(0, len(files), per_page)]
built = []

for pi, chunk in enumerate(pages):
    nrows = -(-len(chunk) // cols)
    page_h = HEADER + nrows * row_h + FOOT + M
    page = Image.new("RGB", (page_w, page_h), BG)
    d = ImageDraw.Draw(page)
    t0 = int(os.path.basename(chunk[0])[:4]) / FPS
    t1 = int(os.path.basename(chunk[-1])[:4]) / FPS
    d.text((M, 30), "TILLY'S LAST TURN  ·  storyboard", font=f_head, fill=GOLD)
    sub = f"page {pi + 1} of {len(pages)}  ·  {t0:.2f} – {t1:.2f} s  ·  9:16  ·  1080 × 1920 final  ·  {len(files)} frames / 24 fps"
    d.text((page_w - M - d.textlength(sub, font=f_sub), 38), sub, font=f_sub, fill=DIM)
    d.line((M, 84, page_w - M, 84), fill=EDGE, width=2)
    for i, f in enumerate(chunk):
        n = int(os.path.basename(f)[:4])
        t = n / FPS
        x = M + (i % cols) * (tile_w + G)
        y = HEADER + (i // cols) * row_h
        d.rounded_rectangle((x - 2, y - 2, x + tile_w + 2, y + tile_h + 2), radius=10, fill=CARD, outline=EDGE, width=2)
        im = Image.open(f).convert("RGB").resize((tile_w, tile_h), Image.LANCZOS)
        page.paste(im, (x, y))
        ty = y + tile_h + 12
        label = f"{t:5.2f} s  ·  frame {n}"
        d.text((x + 4, ty), label, font=f_time, fill=GOLD)
        cap = line_at(t)
        lines2 = wrap(d, cap, f_cap, tile_w - 10) if cap else ["…"]
        for j, l in enumerate(lines2):
            col = TEXT if cap else DIM
            if cap and t >= spans[-1][0] and j == len(lines2) - 1:
                col = (255, 236, 196)
            d.text((x + 4, ty + 30 + j * 24), l, font=f_cap, fill=col)
    d.text((M, page_h - FOOT - 2), "Tilly's Last Turn  ·  look v6  ·  full path-traced 2-bounce camera, 6 spp", font=f_sub, fill=DIM)
    dst = f"{out}-page{pi + 1}.jpg"
    page.save(dst, quality=88)
    built.append(page)
    print(dst, page.size)

full = Image.new("RGB", (page_w, sum(p.height for p in built)), BG)
yy = 0
for p in built:
    full.paste(p, (0, yy))
    yy += p.height
full.save(out + ".jpg", quality=86)
print(out + ".jpg", full.size)

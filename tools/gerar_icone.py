# Gera icon.png (1080x1080): circulo degrade da Fotons + logo, fora do circulo transparente.
import io, math, sys, urllib.request
from PIL import Image, ImageDraw

URL = "https://fotonsstudios.com.br/fotons-studios-platform/public/assets/img/logo-fotons.webp"
S, SS = 1080, 2
N = S * SS
c = N / 2
Ro = 447 * SS
TH = 22 * SS
Ri = Ro - TH
STOPS = [(0, "ff7a00"), (45, "ffcb28"), (90, "22e06f"), (180, "00c8ff"),
         (270, "7158ff"), (315, "d83bff"), (335, "ff3797"), (360, "ff7a00")]


def cor(a):
    for (a0, c0), (a1, c1) in zip(STOPS, STOPS[1:]):
        if a0 <= a <= a1:
            t = (a - a0) / (a1 - a0)
            x = [int(c0[i:i + 2], 16) for i in (0, 2, 4)]
            y = [int(c1[i:i + 2], 16) for i in (0, 2, 4)]
            return tuple(int(x[i] + (y[i] - x[i]) * t) for i in range(3)) + (255,)
    return (255, 122, 0, 255)


req = urllib.request.Request(URL, headers={"User-Agent": "Mozilla/5.0"})
logo = Image.open(io.BytesIO(urllib.request.urlopen(req, timeout=60).read())).convert("RGBA")

img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
ImageDraw.Draw(img).ellipse([c - Ro, c - Ro, c + Ro, c + Ro], fill=(8, 10, 14, 255))

ring = Image.new("RGBA", (N, N), (0, 0, 0, 0))
px = ring.load()
lo, hi = int(c - Ro) - 1, int(c + Ro) + 2
for y in range(lo, hi):
    dy = y - c
    for x in range(lo, hi):
        dx = x - c
        r2 = dx * dx + dy * dy
        if Ri * Ri <= r2 <= Ro * Ro:
            px[x, y] = cor(math.degrees(math.atan2(-dy, -dx)) % 360)

mask = Image.new("L", (N, N), 0)
dm = ImageDraw.Draw(mask)
dm.ellipse([c - Ro, c - Ro, c + Ro, c + Ro], fill=255)
dm.ellipse([c - Ri, c - Ri, c + Ri, c + Ri], fill=0)
img.paste(ring, (0, 0), mask)

w = 610 * SS
h = int(w * logo.size[1] / logo.size[0])
img.alpha_composite(logo.resize((w, h), Image.LANCZOS), (int(c - w / 2), int(c - h / 2)))
img.resize((S, S), Image.LANCZOS).save("icon.png")
print("icon.png ok", img.size)

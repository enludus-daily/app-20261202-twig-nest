#!/usr/bin/env python3
"""こえだの巣のアイコン：若葉の空・横から見た枝の股・小枝の巣・水色の卵（1024x1024、透過なし）。"""
import math, os
from PIL import Image, ImageDraw

S = 1024
OUT = os.path.join(os.path.dirname(__file__), "..", "App", "Resources", "Assets.xcassets", "AppIcon.appiconset", "AppIcon.png")
img = Image.new("RGB", (S, S))
d = ImageDraw.Draw(img)
top, bot = (189, 229, 246), (234, 247, 220)
for y in range(S):
    t = y / S
    d.line([(0, y), (S, y)], fill=tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)))
# 遠くの若葉
for (x, y, r) in [(170, 300, 150), (860, 260, 170), (120, 760, 160), (900, 800, 150)]:
    d.ellipse([x - r, y - r * 0.8, x + r, y + r * 0.8], fill=(205, 232, 178))
bark, barkd, light = (122, 82, 54), (78, 50, 31), (201, 162, 126)
# 幹と枝
d.polygon([(450, 1024), (480, 700), (544, 700), (590, 1024)], fill=bark)
d.polygon([(512, 720), (150, 430), (120, 470), (470, 760)], fill=bark)
d.polygon([(512, 720), (880, 420), (905, 465), (555, 760)], fill=bark)
d.line([(512, 712), (150, 428)], fill=light, width=10)
d.line([(512, 712), (880, 418)], fill=light, width=10)
# 巣（小枝を重ねた器）
twig, twig2 = (139, 94, 60), (118, 73, 43)
cx, cy = 512, 610
for i in range(16):
    a = -0.5 + i * 0.07
    w = 330 - abs(i - 8) * 8
    yy = cy + (i % 6) * 18 - 40
    x0, x1 = cx - w, cx + w
    dy = math.tan(a * 0.6) * w * 0.4
    d.line([(x0, yy - dy), (x1, yy + dy)], fill=twig if i % 2 else twig2, width=26)
# 器の内側の苔と羽
d.ellipse([cx - 250, cy - 120, cx + 250, cy + 10], fill=(79, 143, 58))
d.ellipse([cx - 210, cy - 105, cx + 210, cy - 15], fill=(134, 191, 90))
# 卵
ew, eh = 150, 185
d.ellipse([cx - ew / 2 + 10, cy - 230 + 14, cx + ew / 2 + 10, cy - 230 + eh + 14], fill=(140, 120, 90))
d.ellipse([cx - ew / 2, cy - 230, cx + ew / 2, cy - 230 + eh], fill=(217, 239, 241))
for (dx, dy, r) in [(-30, 40, 12), (25, 80, 10), (-10, 120, 9), (35, 30, 7)]:
    d.ellipse([cx + dx - r, cy - 230 + dy - r, cx + dx + r, cy - 230 + dy + r], fill=(126, 154, 160))
d.ellipse([cx - 45, cy - 205, cx - 15, cy - 165], fill=(255, 255, 255))
# 花
for (x, y) in [(170, 390), (230, 360), (840, 370), (900, 400)]:
    for k in range(5):
        a = k / 5 * 2 * math.pi
        px, py = x + math.cos(a) * 22, y + math.sin(a) * 22
        d.ellipse([px - 18, py - 18, px + 18, py + 18], fill=(251, 227, 234))
    d.ellipse([x - 12, y - 12, x + 12, y + 12], fill=(233, 181, 60))
img.save(OUT)
print("saved", OUT)

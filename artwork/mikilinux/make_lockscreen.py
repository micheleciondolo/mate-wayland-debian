# Lock screen background: calm Arc-Dark, the centre left free for the
# clock and password box, a small logo in the bottom-right corner.
from PIL import Image, ImageDraw, ImageFilter, ImageChops

W, H = 3840, 2160
logo = Image.open('logo-mikilinux-mate.png').convert('RGBA')
logo = logo.crop(logo.getchannel('A').point(lambda v: 255 if v > 20 else 0).getbbox())

top, mid = (36, 39, 48), (50, 54, 67)
base = Image.new('RGB', (W, H), top)
grad = Image.radial_gradient('L').resize((W * 2, W * 2))
grad = grad.crop((W - W // 2, W - H // 2, W + W // 2, W + H // 2))
base.paste(Image.new('RGB', (W, H), mid), (0, 0), grad.point(lambda v: max(0, 255 - int(v * 1.35))))

green = (138, 196, 69)

arcs = Image.new('L', (W, H), 0)
d = ImageDraw.Draw(arcs)
for r, a in ((1900, 26), (2350, 16), (2800, 10)):
    d.arc((-r + 260, H - r + 520, r + 260, H + r + 520), 270, 360, fill=a, width=7)
base.paste(Image.new('RGB', (W, H), green), (0, 0), arcs.filter(ImageFilter.GaussianBlur(2)))

noise = Image.effect_noise((W, H), 6)
base = ImageChops.add(base, Image.merge('RGB', [noise] * 3), scale=1.0, offset=-128)

lw = int(W * 0.11)
lh = int(logo.height * lw / logo.width)
lg = logo.resize((lw, lh), Image.LANCZOS)
lg.putalpha(lg.getchannel('A').point(lambda v: int(v * 0.85)))
m = int(W * 0.03)
x, y = W - lw - m, H - lh - m
shadow = Image.new('L', (W, H), 0)
shadow.paste(lg.getchannel('A').point(lambda v: int(v * 0.5)), (x + 6, y + 9))
base.paste(Image.new('RGB', (W, H), (10, 11, 14)), (0, 0), shadow.filter(ImageFilter.GaussianBlur(10)))
base = base.convert('RGBA')
base.alpha_composite(lg, (x, y))
base = base.convert('RGB')

base.save('mikilinux-lockscreen-3840x2160.png', optimize=True)
base.resize((2560, 1440), Image.LANCZOS).save('mikilinux-lockscreen-2560x1440.png', optimize=True)
base.resize((1920, 1080), Image.LANCZOS).save('mikilinux-lockscreen-1920x1080.png', optimize=True)
print('ok')

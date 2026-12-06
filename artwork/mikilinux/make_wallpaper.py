import math
from PIL import Image, ImageDraw, ImageFilter, ImageChops

W, H = 3840, 2160
logo = Image.open('logo-mikilinux-mate.png').convert('RGBA')
logo = logo.crop(logo.getchannel('A').point(lambda v: 255 if v > 20 else 0).getbbox())
# (logo already cropped)

# Base: Arc-Dark colours, lighter in the middle (radial), darker at the edges.
top, mid = (43, 46, 57), (56, 60, 74)          # #2b2e39 .. #383c4a
base = Image.new('RGB', (W, H), top)
grad = Image.radial_gradient('L').resize((W * 2, W * 2))
grad = grad.crop((W - W // 2, W - H // 2 - 120, W + W // 2, W + H // 2 - 120))
mask = grad.point(lambda v: max(0, 255 - int(v * 1.35)))
base.paste(Image.new('RGB', (W, H), mid), (0, 0), mask)

# Soft green glow behind the logo, in the logo's green.
green = (138, 196, 69)
glow = Image.new('L', (W, H), 0)
d = ImageDraw.Draw(glow)
cx, cy = W // 2, int(H * 0.46)
d.ellipse((cx - 1350, cy - 520, cx + 1350, cy + 520), fill=46)
glow = glow.filter(ImageFilter.GaussianBlur(260))
base.paste(Image.new('RGB', (W, H), green), (0, 0), glow)

# Thin green arcs echoing the ring around the penguin, very faint.
arcs = Image.new('L', (W, H), 0)
d = ImageDraw.Draw(arcs)
for r, a in ((1900, 34), (2350, 22), (2800, 14)):
    d.arc((-r + 260, H - r + 520, r + 260, H + r + 520), 270, 360, fill=a, width=7)
    d.arc((W - r - 260, -r - 520, W + r - 260, r - 520), 90, 180, fill=a, width=7)
arcs = arcs.filter(ImageFilter.GaussianBlur(2))
base.paste(Image.new('RGB', (W, H), green), (0, 0), arcs)

# Fine noise against banding in the gradient.
noise = Image.effect_noise((W, H), 6).point(lambda v: v - 128 + 128)
base = ImageChops.add(base, Image.merge('RGB', [noise] * 3), scale=1.0, offset=-128)

# Logo, centred a little above the middle, with a soft shadow.
lw = int(W * 0.40)
lh = int(logo.height * lw / logo.width)
lg = logo.resize((lw, lh), Image.LANCZOS)
x, y = (W - lw) // 2, int(H * 0.46) - lh // 2
shadow = Image.new('L', (W, H), 0)
shadow.paste(lg.getchannel('A').point(lambda v: int(v * 0.55)), (x + 18, y + 26))
shadow = shadow.filter(ImageFilter.GaussianBlur(28))
base.paste(Image.new('RGB', (W, H), (12, 13, 17)), (0, 0), shadow)
base = base.convert('RGBA')
base.alpha_composite(lg, (x, y))
base = base.convert('RGB')

base.save('mikilinux-wallpaper-3840x2160.png', optimize=True)
base.resize((2560, 1440), Image.LANCZOS).save('mikilinux-wallpaper-2560x1440.png', optimize=True)
base.resize((1920, 1080), Image.LANCZOS).save('mikilinux-wallpaper-1920x1080.png', optimize=True)
print('ok')

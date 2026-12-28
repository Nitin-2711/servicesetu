"""Regenerate ServiceSetu launcher assets. Requires Pillow (development only)."""
import json
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
canvas = Image.new('RGB', (1024, 1024), '#047857')
draw = ImageDraw.Draw(canvas)
center = (512, 512)
points = [(512, 260), (752, 434), (660, 716), (364, 716), (272, 434)]
for point in points:
    draw.line([center, point], fill='#D1FAE5', width=36)
for x, y in points:
    draw.ellipse((x-66, y-66, x+66, y+66), fill='#FFFFFF')
    draw.ellipse((x-30, y-30, x+30, y+30), fill='#047857')
draw.ellipse((428, 428, 596, 596), fill='#FFFFFF')
draw.ellipse((466, 466, 558, 558), fill='#047857')

def save(path, size):
    canvas.resize((size, size), Image.Resampling.LANCZOS).save(ROOT / path)

save('web/favicon.png', 32)
for size in [192, 512]:
    for suffix in ['', '-maskable']:
        save(f'web/icons/Icon{suffix}-{size}.png', size)
for density, size in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
    save(f'android/app/src/main/res/mipmap-{density}/ic_launcher.png', size)
icons = ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for spec in json.loads((icons / 'Contents.json').read_text())['images']:
    if spec.get('filename'):
        size = round(float(spec['size'].split('x')[0]) * float(spec['scale'].removesuffix('x')))
        save(icons.relative_to(ROOT) / spec['filename'], size)

"""Genera data/minimap.png e data/minimap.json dal geometria OSM del gioco.
Usage: python3 tools/make_minimap.py  (richiede Pillow)"""
import json, math, os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
data = json.load(open(os.path.join(ROOT, 'data', 'teano_data.json')))
landmarks = json.load(open(os.path.join(ROOT, 'data', 'landmarks.json')))

CX, CZ = 800.0, 850.0   # centro storico: piazza del monumento Garibaldi-Vittorio Emanuele
R = 1800.0              # semilato coperto in metri
SIZE = 1024

def px(x, z):
    return ((x - (CX - R)) / (2 * R) * SIZE, (z - (CZ - R)) / (2 * R) * SIZE)

img = Image.new('RGB', (SIZE, SIZE), (45, 48, 45))
draw = ImageDraw.Draw(img)
M = R * 0.1  # margine per filtrare elementi fuori mappa

def inside(x, z):
    return abs(x - CX) < R + M and abs(z - CZ) < R + M

# isolati (edifici)
for b in data['buildings']:
    p = b['p']
    pts = [px(p[i], p[i + 1]) for i in range(0, len(p), 2)]
    if not any(inside(p[i], p[i + 1]) for i in range(0, len(p), 2)):
        continue
    draw.polygon(pts, fill=(72, 72, 78))

# strade
STYLES = {
    'primary': ((155, 155, 160), 3), 'trunk': ((155, 155, 160), 3), 'motorway': ((155, 155, 160), 3),
    'secondary': ((135, 135, 140), 2), 'tertiary': ((135, 135, 140), 2),
    'residential': ((115, 115, 120), 2), 'unclassified': ((115, 115, 120), 2),
    'living_street': ((115, 115, 120), 2), 'service': ((95, 95, 100), 1),
}
for road in data['roads']:
    t = road.get('t', '')
    col, w = STYLES.get(t, ((90, 90, 95), 1))
    p = road['p']
    pts = [px(p[i], p[i + 1]) for i in range(0, len(p), 2)]
    if len(pts) >= 2:
        draw.line(pts, fill=col, width=w, joint='curve')

# monumenti
LM_COLORS = {'church': (240, 200, 90), 'theater': (220, 90, 90), 'gate': (160, 160, 255),
             'monument': (255, 255, 255), 'ruins': (200, 140, 90)}
for lm in landmarks:
    x, z = px(lm['x'], lm['z'])
    if not (0 <= x < SIZE and 0 <= z < SIZE):
        continue
    col = LM_COLORS.get(lm['kind'], (255, 255, 255))
    draw.ellipse([x - 7, z - 7, x + 7, z + 7], fill=col, outline=(0, 0, 0), width=2)

img.save(os.path.join(ROOT, 'data', 'minimap.png'))
json.dump({'center': [CX, CZ], 'range': R, 'size': SIZE},
          open(os.path.join(ROOT, 'data', 'minimap.json'), 'w'))
print('minimap generata:', SIZE, 'px, centro', (CX, CZ), 'range', R)

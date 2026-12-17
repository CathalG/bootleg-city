"""Cut HUD sprites out of the ChatGPT UI sheets Cathal made (2026-12-17).

    python3 tools/make_ui_sprites.py      (from the project root; needs numpy, pillow)

Reads assets/art/ui/reference/chatgpt-2026-12-17/ and writes:
  assets/art/ui/icons/<name>.png   64x64 brass glyphs lifted off their leather tiles
  assets/art/ui/frame-leather.png  9-slice, margins 12 (blank riveted panel)
  assets/art/ui/frame-bezel.png    9-slice, margins 40 (empty map frame, left side mirrored)
  assets/art/ui/frame-parchment.png 9-slice, margins 26 (paper swatch, worn edges)
Only pieces without baked-in text are used. HudBrass falls back to code
drawing for anything missing.
"""
import os
import numpy as np
from PIL import Image, ImageFilter

REF = 'assets/art/ui/reference/chatgpt-2026-12-17/'
OUT = 'assets/art/ui/'
os.makedirs(OUT + 'icons', exist_ok=True)

# ---- icons
S2=REF+'vintage-gangster-strategy-ui-sheet.png'; S4=REF+'vintage-mafia-strategy-ui-sprite-sheet.png'
s2=Image.open(S2).convert('RGBA'); s4=Image.open(S4).convert('RGBA')
tiles = {
 # name: (sheet, x, y, w, h)
 'attack': (s2,108,502,71,65), 'intimidate': (s2,188,503,70,64), 'assault': (s2,268,503,69,64),
 'torch': (s2,347,503,70,64), 'bribe': (s2,427,503,69,63), 'ledger': (s2,506,503,69,64),
 'options': (s2,584,503,70,64), 'help': (s2,663,503,70,65), 'stats': (s2,741,503,75,65),
 'people': (s2,19,503,79,65), 'extort': (s2,938,791,64,83), 'business': (s2,865,796,64,77),
 'crate': (s2,1008,791,65,83), 'safe': (s2,1081,793,67,81), 'news': (s2,1156,793,70,88),
 'outfit': (s4,1370,218,46,47), 'cash': (s4,1424,218,48,47), 'influence': (s4,1478,218,47,47),
 'actions': (s4,1370,272,46,48), 'territory': (s4,1424,272,48,48), 'muscle': (s4,1478,271,47,49),
 'rivals': (s4,1370,327,46,47),
}
def glyph(tile, inset):
    a = np.asarray(tile).astype(np.float32)/255.0
    h, w = a.shape[:2]
    rgb = a[:,:,:3]
    lum = rgb @ np.array([0.3,0.59,0.11])
    warm = rgb[:,:,0] - rgb[:,:,2]          # brass is red-heavy, leather is green/blue
    m = np.clip((lum-0.22)/0.16,0,1) * np.clip((warm-0.06)/0.10,0,1)
    # drop the tile's own frame
    yy, xx = np.mgrid[0:h,0:w]
    d = np.minimum(np.minimum(xx, yy), np.minimum(w-1-xx, h-1-yy))
    m *= np.clip((d-inset)/2.0,0,1)
    out = np.dstack([rgb, m*a[:,:,3]])
    return Image.fromarray((out*255).astype(np.uint8))
for name,(sh,x,y,w,h) in tiles.items():
    t = sh.crop((x,y,x+w,y+h))
    inset = {'extort': 13}.get(name, max(6, int(min(w,h)*0.14)))
    g = glyph(t, inset)
    bb = g.getchannel('A').point(lambda v: 255 if v>30 else 0).getbbox()
    g = g.crop(bb)
    s = max(g.size); sq = Image.new('RGBA',(s,s),(0,0,0,0)); sq.paste(g,((s-g.size[0])//2,(s-g.size[1])//2))
    sq.resize((64,64), Image.LANCZOS).save(OUT+f'icons/{name}.png')

# ---- frames
out=OUT

def nine(src, m, size, center=None):
    """Stitch a 9-slice texture from a framed crop: corners kept, edges taken
    from the middle of each side and stretched, centre filled."""
    w,h = src.size
    o = Image.new('RGBA',(size,size),(0,0,0,0))
    inner = size-2*m
    # corners
    o.paste(src.crop((0,0,m,m)),(0,0)); o.paste(src.crop((w-m,0,w,m)),(size-m,0))
    o.paste(src.crop((0,h-m,m,h)),(0,size-m)); o.paste(src.crop((w-m,h-m,w,h)),(size-m,size-m))
    # edges: a slice from the middle of each side
    cx, cy = w//2, h//2
    top = src.crop((cx-inner//2,0,cx-inner//2+inner,m)); o.paste(top,(m,0))
    bot = src.crop((cx-inner//2,h-m,cx-inner//2+inner,h)); o.paste(bot,(m,size-m))
    lh = min(inner, h-2*m)
    left = src.crop((0,cy-lh//2,m,cy-lh//2+lh)).resize((m,inner)); o.paste(left,(0,m))
    right = src.crop((w-m,cy-lh//2,w,cy-lh//2+lh)).resize((m,inner)); o.paste(right,(size-m,m))
    if center is None:
        c = src.crop((cx-inner//2, cy-lh//2, cx-inner//2+inner, cy-lh//2+lh)).resize((inner,inner))
    else:
        c = Image.new('RGBA',(inner,inner),center)
    o.paste(c,(m,m))
    return o

# Leather panel in a riveted brass frame (blank panel 35 of the sheet).
panel = s2.crop((538,904,538+214,904+96))
# Drawn at 0.55 scale so the frame is as thin as the HUD needs: margins 12.
nine(panel, 22, 132).resize((72, 72), Image.LANCZOS).save(out+'frame-leather.png')
# Map bezel from the empty map frame (compass and tag sit inside the margins we skip).
bez = s2.crop((16,100,858,490))
# The compass (top left) and the block tag (bottom left) sit inside the left
# corners, so the left half is the right half mirrored.
w,h = bez.size
right = bez.crop((w//2,0,w,h))
bez.paste(right.transpose(Image.FLIP_LEFT_RIGHT),(0,0))
nine(bez, 40, 176, center=(14,16,15,255)).save(out+'frame-bezel.png')
# Parchment: the sheet's paper swatch, tiled, with worn darker edges and a torn rim.
sw = s2.crop((452,908,452+64,908+78)).convert('RGB')
size, m = 160, 26
tile = Image.new('RGB',(size,size))
for y in range(0,size,sw.size[1]):
    for x in range(0,size,sw.size[0]):
        tile.paste(sw.transpose(Image.FLIP_LEFT_RIGHT) if (x//sw.size[0])%2 else sw,(x,y))
tile = tile.filter(ImageFilter.GaussianBlur(0.6))
a = np.asarray(tile).astype(np.float32)
yy,xx = np.mgrid[0:size,0:size]
d = np.minimum(np.minimum(xx,yy),np.minimum(size-1-xx,size-1-yy)).astype(np.float32)
dark = np.clip((m-d)/m,0,1)**1.5*0.38
a *= (1-dark)[:,:,None]
rng = np.random.default_rng(1929)
alpha = np.where(d<1,0,255).astype(np.float32)
alpha[(d<3)&(rng.random((size,size))<0.45)] = 0
img = np.dstack([a,alpha]).clip(0,255).astype(np.uint8)
Image.fromarray(img,'RGBA').save(out+'frame-parchment.png')


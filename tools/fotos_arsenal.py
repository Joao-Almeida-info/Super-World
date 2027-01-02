# recorta as fotos de tools/fotos_arsenal.gd: cartão (356x344) e retrato da ponta (342x800). python3 tools/fotos_arsenal.py PASTA
import sys, glob, os
from PIL import Image
P = sys.argv[1]; D = 'texturas/arsenal'; os.makedirs(D, exist_ok=True)
def sai(im, nome): im.save(f'{D}/{nome}.webp', quality=86, method=6)
for a in glob.glob(P + '/esp_*.png'):
    im = Image.open(a).convert('RGBA'); im = im.crop(im.getbbox()); n = os.path.basename(a)[:-4]
    g = Image.new('RGBA', (342, 800)); k = min(300 / im.width, 760 / im.height); q = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS); g.paste(q, ((342 - q.width) // 2, (800 - q.height) // 2), q); sai(g, 'g_' + n)
    d = im.rotate(-52, expand=True, resample=Image.BICUBIC); d = d.crop(d.getbbox()); d.thumbnail((340, 170), Image.LANCZOS); sai(d, n)
# qual quadro, e o canto esquerdo do recorte do cartão e do retrato
Q = {'quente': ('', 165, 343), 'primeira': ('', 165, 343), 'trovoada': ('', 165, 343), 'segunda': ('', 165, 343), 'presenca': ('', 165, 343),
     'onda': ('_05', 20, 20), 'pulso': ('_06', 120, 130), 'lanca': ('_07', 30, 20), 'chuva': ('_09', 290, 620), 'nascente': ('_13', 290, 640)}
for n, (q, x, x2) in Q.items():
    f = f'{P}/{n}{q}.png'
    if not os.path.exists(f): print('falta', f); continue
    im = Image.open(f).convert('RGB'); h = im.height; w = int(h * 356 / 344)
    sai(im.crop((x, 0, x + w, h)).resize((356, 344), Image.LANCZOS), n)
    w2 = int(h * 342 / 800); sai(im.crop((x2, 0, x2 + w2, h)).resize((342, 800), Image.LANCZOS), 'g_' + n)

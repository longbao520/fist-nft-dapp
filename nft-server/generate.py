import random, json, os, hashlib
from PIL import Image, ImageDraw, ImageFont, ImageEnhance

BASES = {
 '青龙':'samples/media-generation-nft-0-3e779802-1cda-436f-9b96-da313049a3be.webp',
 '五爪金龙':'samples/media-generation-nft-0-0861a8ec-c4ef-4dd7-9063-05f73da5abdc.webp',
 '麒麟':'samples/media-generation-nft-0-591a035e-46ec-4490-afd1-6d3a860a1925.webp',
 '朱雀':'samples/media-generation-nft-0-c766f1bf-dd05-4135-a2bd-454b101f0495.webp',
 '白虎':'bases/media-generation-nft-0-c9c368d2-f2d5-42bb-8fe1-e17b91a02865.webp',
 '玄武':'bases/media-generation-nft-0-8c1259bf-b675-4e2c-bcd2-21eaf4c38140.webp',
 '貔貅':'bases/media-generation-nft-0-a064ea94-6ef8-4533-bebb-21e08a41b57c.webp',
 '凤凰':'bases/media-generation-nft-0-14f6fa1c-f31a-4975-8a9a-ed543b3f1f9a.webp',
}
ROOT='/home/hatch/workspace/nft-art'
TIERS=[('普通',550,(140,140,140),'凡'),('稀有',280,(46,134,193),'稀'),('史诗',120,(142,68,173),'史'),
       ('传说',40,(212,160,32),'传'),('神话',10,(192,40,40),'神')]
COMMON=['青龙','白虎','朱雀','玄武']
RARE=COMMON+['麒麟','貔貅']
EPIC=['麒麟','貔貅','青龙','朱雀']
LEGEND=['麒麟','貔貅','青龙','白虎','朱雀','玄武']
MYTH=['五爪金龙','凤凰']
EFFECTS=['祥云','火焰','雷电','雪花','无']
ACCESSORIES=['玉佩','铜钱','葫芦','折扇','无']
FRAMES=['回纹','云纹','素框']

rng=random.Random(20261220)
assignments=[]
for tier,count,_,_ in TIERS:
    pool={'普通':COMMON,'稀有':RARE,'史诗':EPIC,'传说':LEGEND,'神话':MYTH}[tier]
    for _ in range(count):
        assignments.append((tier,rng.choice(pool),rng.choice(EFFECTS),rng.choice(ACCESSORIES),rng.choice(FRAMES)))
rng.shuffle(assignments)
# ensure #1 is decent: force token1 青龙 稀有
assignments[0]=('稀有','青龙','祥云','玉佩','回纹')

os.makedirs(f'{ROOT}/out/images',exist_ok=True)
os.makedirs(f'{ROOT}/out/metadata',exist_ok=True)
cache={k:Image.open(f'{ROOT}/{v}').convert('RGB') for k,v in BASES.items()}
tier_color={t:c for t,_,c,_ in TIERS}
tier_seal={t:s for t,_,_,s in TIERS}
try:
    font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',44)
    font_s=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',30)
except: font=font_s=ImageFont.load_default()
# chinese font search
import glob
for pat in ['/usr/share/fonts/**/NotoSansCJK*.ttc','/usr/share/fonts/**/wqy*.ttc','/usr/share/fonts/**/*.ttf']:
    hits=glob.glob(pat,recursive=True)
    if hits:
        try:
            font=ImageFont.truetype(hits[0],52); font_s=ImageFont.truetype(hits[0],30); print('font',hits[0]); break
        except: pass

manifest=[]
for i,(tier,beast,effect,acc,frame) in enumerate(assignments,1):
    img=cache[beast].copy()
    # deterministic slight variation
    r=random.Random(i*7919)
    zoom=1.0+r.choice([0,0.04,0.08])
    if zoom>1:
        w,h=img.size; cw,ch=int(w/zoom),int(h/zoom)
        x=r.randint(0,w-cw); y=r.randint(0,h-ch)
        img=img.crop((x,y,x+cw,y+ch))
    img=img.resize((800,800))
    img=ImageEnhance.Color(img).enhance(0.95+r.random()*0.15)
    img=ImageEnhance.Brightness(img).enhance(0.97+r.random()*0.06)
    d=ImageDraw.Draw(img,'RGBA')
    color=tier_color[tier]
    width={'普通':6,'稀有':10,'史诗':14,'传说':18,'神话':24}[tier]
    d.rectangle([width//2,width//2,800-width//2,800-width//2],outline=color+(255,),width=width)
    d.rectangle([width+8,width+8,800-width-8,800-width-8],outline=color+(160,),width=2)
    # seal bottom-right
    sx,sy=800-118,800-118
    d.rounded_rectangle([sx,sy,sx+84,sy+84],radius=10,fill=(178,34,34,235))
    d.text((sx+42,sy+42),tier_seal[tier],font=font,fill=(255,255,255),anchor='mm')
    # stars top-left by tier
    stars={'普通':1,'稀有':2,'史诗':3,'传说':4,'神话':5}[tier]
    d.text((28,24),'★'*stars,font=font_s,fill=color+(255,))
    img.save(f'{ROOT}/out/images/{i}.jpg',quality=86)
    meta={
      'name':f'FNFT #{i:04d} · {beast}',
      'description':f'国潮神兽 FNFT，{tier}级{beast}。BSC 测试网练手版，无真实价值。',
      'image':f'https://web3.yzz.me/dapp/nft/images/{i}.jpg',
      'attributes':[
        {'trait_type':'神兽','value':beast},
        {'trait_type':'稀有度','value':tier},
        {'trait_type':'特效','value':effect},
        {'trait_type':'配饰','value':acc},
        {'trait_type':'边框','value':frame},
      ]}
    json.dump(meta,open(f'{ROOT}/out/metadata/{i}.json','w'),ensure_ascii=False,indent=2)
    manifest.append({'id':i,'tier':tier,'beast':beast,'effect':effect,'accessory':acc,'frame':frame})
json.dump(manifest,open(f'{ROOT}/out/manifest.json','w'),ensure_ascii=False,indent=2)
from collections import Counter
print(Counter(t for t,_,_,_,_ in assignments))
print(Counter(b for _,b,_,_,_ in assignments))
print('done 1000')

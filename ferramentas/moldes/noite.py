#!/usr/bin/env python3
"""O céu da noite de acampamento: Via Láctea, constelações de inverno no sítio certo, serras e tendas. imagens/ui/noite.png"""
import numpy as np, os
from PIL import Image, ImageDraw
R=np.random.default_rng(7); W,H=520,190
yy,xx=np.mgrid[0:H,0:W].astype(float)
topo=np.array([10,12,34.]); baixo=np.array([58,52,92.])
im=topo+(baixo-topo)*((yy/H)**1.6)[...,None]
# Via Láctea: uma faixa inclinada com nódoas escuras
def ruido(e,s):
    r=np.random.default_rng(s); g=r.random((int(H/e)+3,int(W/e)+3)); from PIL import Image as I
    return np.asarray(I.fromarray((g*255).astype(np.uint8)).resize((W+int(e*2),H+int(e*2)),I.BICUBIC))[:H,:W]/255.
d=(yy-(20+xx*.30))/34; f=np.exp(-d**2)*(.35+.65*(ruido(26,1)*.6+ruido(9,2)*.4)); f*=1-.75*np.exp(-((d-.1)/.28)**2)*(ruido(18,3)>.45)
im+=f[...,None]*np.array([96,88,120.])*1.1
b=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.5
im+=np.tile(b,(H//4+1,W//4+1))[:H,:W,None]*9; im=np.floor(im/9)*9
def est(x,y,m,c=(255,244,224)):
    x,y=int(x),int(y)
    if 0<=x<W and 0<=y<H: im[y,x]=np.array(c)*m+im[y,x]*(1-m)
for _ in range(620):
    x,y=R.random()*W,R.random()**1.2*H*.8; est(x,y,R.random()**2.4*.8+.12,[(255,244,224),(200,220,255),(255,214,180)][R.integers(3)])
def grande(x,y,c=(255,250,235)):
    est(x,y,1,c)
    for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): est(x+dx,y+dy,.55,c)
# Oríon, com o cinto e a nebulosa; Sírio; Touro e as Plêiades
o=(330,34); s=1.25
for x,y,c in((0,0,(255,170,120)),(30,4,(200,220,255)),(12,24,(220,232,255)),(17,22.6,(220,232,255)),(22,21,(220,232,255)),(7,46,(220,232,255)),(36,44,(180,210,255))): grande(o[0]+x*s,o[1]+y*s,c)
for k in range(5): est(o[0]+17*s+R.integers(-1,2),o[1]+(30+k)*s,.8,(255,150,190))
grande(o[0]-34*s,o[1]+72*s,(210,228,255)); grande(o[0]-34*s+1,o[1]+72*s)
grande(o[0]+66*s,o[1]-16*s,(255,176,120))
for x,y in((0,0),(3,-2),(5,1),(2,3),(7,-1),(4,4)): est(o[0]+(104+x)*s,o[1]+(-22+y)*s,.95,(200,220,255))
# serras em três planos
for k,(b0,a,c) in enumerate(((120,16,(36,36,70)),(138,12,(26,28,52)),(152,8,(16,20,34)))):
    p=b0+a*(np.sin(np.arange(W)*.021*(k+1)+k*2)+.6*np.sin(np.arange(W)*.057+k)+.35*np.sin(np.arange(W)*.13+k*5)); m=yy>p; im[m]=c
    if k==0: im[(yy>p)&(yy<p+2)]=(62,60,104)
# pinheiros
for _ in range(46):
    x=int(R.random()*W); h=int(10+R.random()*20); y0=int(158+R.random()*14)
    if 170<x<350: continue
    for i in range(h):
        w=int((i%6)/6*4+i/h*4); im[max(0,y0-h+i),max(0,x-w):x+w+1]=(10,14,24)
im[yy>166+3*np.sin(xx*.03)]=(20,24,28)
i=Image.fromarray(np.clip(im,0,255).astype(np.uint8)).convert('RGBA'); dr=ImageDraw.Draw(i)
# tendas
for x,y,t,c in((92,170,26,(74,54,60)),(420,172,30,(66,58,72)),(150,166,18,(56,46,56))):
    dr.polygon([(x-t,y),(x,y-t*1.0),(x+t,y)],fill=c); dr.polygon([(x,y-t),(x+t,y),(x+t*.45,y)],fill=tuple(int(v*.62) for v in c)); dr.polygon([(x-3,y),(x,y-t*.6),(x+4,y)],fill=(18,14,20)); dr.line([(x,y-t-3),(x,y-t)],fill=(40,30,30))
i.convert('RGB').save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','imagens','ui','noite.png'))

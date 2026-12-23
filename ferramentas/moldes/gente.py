#!/usr/bin/env python3
"""A gente que anda pelo mapa: camponeses, frades, pastores, carros, bichos e as cenas à beira da estrada.
Células de 72x56, pés em (36, 50). imagens/gente.png + a ordem em ORDEM (scripts/jogo/gente.gd usa os mesmos nomes)."""
import numpy as np, os
from PIL import Image
CW,CH,COL=72,56,10; PX,PY=36,50; OUT=(26,20,28)
def h(s): return tuple(int(s[i:i+2],16) for i in (0,2,4))
def esc(c,k): return tuple(int(max(0,min(255,v*k))) for v in c)
class T:
    def __init__(s): s.a=np.zeros((CH,CW,4),np.uint8)
    def p(s,x,y,c):
        x,y=int(round(x))+PX,int(round(y))+PY
        if 0<=x<CW and 0<=y<CH: s.a[y,x]=(*c,255)
    def r(s,x,y,w,hh,c):
        for j in range(hh):
            for i in range(w): s.p(x+i,y+j,c)
    def vol(s,x,y,w,hh,c):   # retângulo com luz à esquerda e sombra à direita
        for j in range(hh):
            for i in range(w): s.p(x+i,y+j,esc(c,1.18 if i==0 and w>2 else (.72 if i==w-1 else 1)*(1 if j<hh-1 else .85)))
    def l(s,x0,y0,x1,y1,c):
        n=int(max(abs(x1-x0),abs(y1-y0),1))
        for k in range(n+1): s.p(x0+(x1-x0)*k/n,y0+(y1-y0)*k/n,c)
    def d(s,cx,cy,rx,ry,c,luz=True):
        cx,cy=round(cx),round(cy)
        for j in range(-int(ry)-1,int(ry)+2):
            for i in range(-int(rx)-1,int(rx)+2):
                if (i/rx)**2+(j/ry)**2<=1.0:
                    k=1.0
                    if luz: k=1.22 if i/rx+j/ry<-.7 else (.7 if i/rx+j/ry>.75 else 1)
                    s.p(cx+i,cy+j,esc(c,k))
    def fim(s,sombra=9):
        a=s.a; m=a[...,3]>0; o=np.zeros_like(m)
        for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): o|=np.roll(np.roll(m,dy,0),dx,1)
        b=np.zeros_like(a)
        if sombra:
            yy,xx=np.mgrid[0:CH,0:CW]; e=((xx-PX-1)/sombra)**2+((yy-PY)/2.6)**2<1; b[e]=(10,14,24,95)
        b[o&~m]=(*OUT,255); b[m]=a[m]; return b
PELE=[h('e2ae7e'),h('c98a5a'),h('9a6240')]
def gente(roupa,cabelo,f=0,chapeu=None,pele=0,saia=False,adereco=None,capuz=False,peq=0,ac=0):
    t=T(); c=h(roupa); p=PELE[pele]; k=h(cabelo); alt=19-peq*5; y=-alt
    a=(1,-1)[f&1]
    calca=h('5a4632')
    if not saia:
        t.vol(-3,-6,2,5+(a>0),calca); t.vol(1,-6,2,5+(a<0),esc(calca,.85)); t.r(-3-(a>0),-1,3,1,h('3a2a20')); t.r(1,-1,3,1,h('3a2a20'))
    corpo=7-peq*2
    t.vol(-3,y+8,7,corpo,c)
    if saia:
        for j in range(6): t.vol(-3-j//2,y+8+corpo-1+j,7+(j//2)*2,1,c)
        t.r(-2,-1,2,1,h('3a2a20')); t.r(2,-1,2,1,h('3a2a20')); t.r(-1,y+9,3,8,h('e8dcc0'))
    t.r(-3,y+8+corpo-3,7,1,h('3a2a20'))
    # braços
    if adereco=='enxada':
        if ac==0: t.l(4,y+9,7,y+4,p); t.l(3,y+12,11,y-4,h('7a5230')); t.r(10,y-5,4,2,h('9aa4b4'))
        else: t.l(4,y+10,8,y+13,p); t.l(3,y+9,13,y+17,h('7a5230')); t.r(12,y+16,2,3,h('9aa4b4'))
    elif adereco=='cesto': t.vol(-5,y+10,2,4,c); t.vol(4,y+9,2,4,c); t.vol(4,y+12,5,4,h('b98a4e')); t.r(5,y+11,3,1,h('c8402a'))
    elif adereco=='cajado': t.vol(-5,y+9,2,5,c); t.l(4,y+10,7,y+9,p); t.l(7,y+3,7,0,h('7a5230')); t.p(6,y+2,h('7a5230')); t.p(5,y+3,h('7a5230'))
    elif adereco=='lenha': t.vol(-5,y+9,2,5,c); t.vol(4,y+9,2,5,c); [t.r(-8,y+6+j,6,1,h('8a5a34') if j%2 else h('b07a48')) for j in range(6)]
    elif adereco=='alaude': t.vol(4,y+9,2,4,c); t.d(4,y+14,3,3,h('c8843c')); t.l(1,y+12,-5,y+8,h('5a3820'))
    else: t.vol(-5,y+9,2,5-a,c); t.vol(4,y+9,2,5+a,c); t.r(-5,y+14-a,2,1,p); t.r(4,y+14+a,2,1,p)
    # cabeça
    t.vol(-2,y+2,6,6,p); t.r(-3,y+1,7,2,k); t.r(-3,y+2,2,4,k); t.p(2,y+5,OUT); 
    if capuz: t.r(-3,y,7,3,esc(c,.9)); t.r(-3,y+2,2,6,esc(c,.8)); t.r(-2,y+7,5,1,esc(c,.8))
    if chapeu=='palha': t.r(-5,y+1,11,1,h('d8b058')); t.r(-5,y+2,11,1,h('a87c34')); t.vol(-2,y-2,5,3,h('e8c878'))
    if chapeu=='lenco': t.vol(-3,y,7,3,h('c8503a')); t.r(-3,y+2,2,4,h('a83c2c'))
    if chapeu=='gorro': t.vol(-3,y-1,6,3,h('3f6a8a')); t.p(4,y,h('3f6a8a'))
    if chapeu=='pena': t.vol(-4,y,9,2,h('6a2c50')); t.l(3,y-1,6,y-4,h('f0d060'))
    return t.fim(7-peq)
def quatro(corpo,f,tam=(9,5),pata=5,pesc=None,cab=None,ex=None):
    t=T(); w,hh=tam; c=h(corpo); y=-pata-hh
    for i,x in enumerate((-w+1,-w+4,w-5,w-2)):
        k=((i+f)%2); t.r(x+(1 if k else 0),-pata,2,pata-(1 if k else 0),esc(c,.6 if i%2 else .8))
    t.d(0,y+hh/2,w,hh*.62,c); return t,c,y
def ovelha(f,preta=False):
    t=T(); l=h('efe8d8') if not preta else h('4a4248'); 
    for i,x in enumerate((-4,-2,2,4)): t.r(x,-3,1,3-((i+f)%2),h('3a3034'))
    t.d(0,-6,6,3.6,l); [t.p(x,y,esc(l,.8)) for x,y in((-3,-7),(0,-5),(2,-8),(-1,-8),(3,-5))]
    t.vol(5,-8-(0 if f else -2),3,4,h('3a3034')); return t.fim(7)
def vaca(f):
    t,c,y=quatro('b06a3c',f,(9,7),5); t.d(-3,y+3,3,2,h('f0e4d0'),False); t.d(4,y+5,2,2,h('f0e4d0'),False)
    t.vol(8,y-1,5,5,c); t.r(12,y+2,2,2,h('e8b89a')); t.p(8,y-3,h('e8dcc0')); t.p(11,y-3,h('e8dcc0')); t.p(11,y,OUT); t.l(-9,y+2,-11,y+7,esc(c,.7)); return t.fim(12)
def mula(f):
    t,c,y=quatro('7a6654',f,(8,6),6); t.vol(7,y-5,3,8,c); t.vol(8,y-7,5,4,c); t.p(8,y-9,c); t.p(8,y-8,c); t.p(10,y-9,c); t.p(10,y-8,c); t.p(11,y-6,OUT); t.r(7,y-6,1,6,h('3a2a20'))
    t.vol(-5,y-4,5,6,h('b98a4e')); t.vol(1,y-4,5,6,h('8a5a6a')); t.r(-5,y-1,11,1,h('3a2a20')); t.l(-8,y+2,-9,y+6,h('3a2a20')); return t.fim(11)
def cavalo(f):
    t,c,y=quatro('8a5230',f,(8,6),7); t.vol(7,y-6,4,9,c); t.vol(9,y-8,6,4,c); t.p(9,y-10,c); t.p(9,y-9,c); t.p(12,y-7,OUT); t.r(6,y-8,2,8,h('2a1c18')); t.l(-8,y+1,-10,y+8,h('2a1c18')); t.l(-7,y+1,-9,y+8,h('2a1c18')); return t.fim(12)
def roda(t,cx,cy,r,f,c=h('8a5a34')):
    for a in range(0,360,12): t.p(cx+np.cos(np.radians(a))*r,cy+np.sin(np.radians(a))*r,c)
    for a in range(4):
        x=np.radians(a*45+f*22); t.l(cx-np.cos(x)*(r-1),cy-np.sin(x)*(r-1),cx+np.cos(x)*(r-1),cy+np.sin(x)*(r-1),esc(c,.75))
    t.p(cx,cy,h('d8b058'))
def carro(f,cor='c9a24a',carga='palha'):
    t=T()
    # boi à frente
    c=h('d8c4a0'); 
    for i,x in enumerate((8,11,18,21)): t.r(x,-5,2,5-((i+f)%2),esc(c,.65))
    t.d(15,-9,8,4.2,c); t.vol(22,-14,5,5,c); t.r(26,-11,2,2,h('d89a8a')); t.p(21,-16,h('f4ecd8')); t.p(26,-16,h('f4ecd8')); t.p(25,-13,OUT)
    t.l(-6,-7,18,-9,h('5a3820')); t.vol(-22,-10,24,4,h('8a5a34')); t.r(-22,-13,1,4,h('6a4426')); t.r(1,-13,1,4,h('6a4426'))
    if carga=='palha': t.d(-10,-15,11,6,h(cor)); [t.p(-19+i*3%19,-18+i%7,h('f0d890')) for i in range(9)]
    else:
        for k,x in enumerate((-20,-13,-6)): t.vol(x,-17+(k%2),6,7+(-k%2),h(('9a6236','6a7a8a','a8503a')[k])); 
    roda(t,-10,-5,5,f); return t.fim(24)
def bombarda(f):
    t=T(); t.vol(-14,-9,20,5,h('4a4a58')); t.r(4,-10,3,7,h('6a6a7a')); t.r(-15,-9,2,5,h('2a2a34')); t.r(-8,-9,1,5,h('8a8a9a')); t.r(-2,-9,1,5,h('8a8a9a')); t.vol(-12,-5,14,2,h('6a4426')); roda(t,-4,-4,4,f,h('6a4426')); return t.fim(16)
def circo():
    t=T()
    for i in range(34):
        for j in range(16): t.p(-17+i,-23+j,h(('c8302c','f0dca0','2f6db3','f0dca0')[(i//5)%4]) if 0<j<15 else h('5a2a1a'))
    for i in range(38): t.p(-19+i,-24-int(3*np.sin(i/37*np.pi)),h('d8b058')); [t.p(-19+i,-23-int(k*np.sin(i/37*np.pi)),h('a8242a')) for k in range(3)]
    t.vol(4,-20,8,13,h('3a2a40')); t.r(5,-19,6,5,h('f0c860')); t.d(-7,-15,4,4,h('f4ecd8')); t.r(-9,-17,1,1,OUT); t.r(-6,-17,1,1,OUT); t.l(-9,-13,-5,-13,h('c8302c'))
    roda(t,-10,-5,5,0,h('d8b058')); roda(t,10,-5,5,1,h('d8b058')); t.l(0,-27,0,-36,h('5a3820')); [t.r(1,-36+j,6-j,1,h('c8302c')) for j in range(5)]
    return t.fim(22)
def carroca_partida():
    t=T(); [t.l(-18,-6+j,10,-13+j,h('8a5a34') if j%2 else h('a87040')) for j in range(4)]; t.l(-18,-6,-18,-11,h('6a4426')); t.l(10,-13,10,-18,h('6a4426')); roda(t,6,-5,5,0); roda(t,22,-3,4,1)
    t.vol(-14,-14,6,6,h('9a6236')); t.vol(-5,-17,6,6,h('6a7a8a')); t.d(-24,-2,3,2,h('b98a4e')); return t.fim(24)
def forca():
    t=T(); [t.vol(-3+j//9,-34+j,4,1,h('6a4a30')) for j in range(34)]; t.l(-1,-30,18,-32,h('6a4a30')); t.l(-1,-29,18,-31,h('4a3220'))
    for x,y,r in((-6,-38,8),(4,-41,9),(-2,-33,6),(13,-36,6)): t.d(x,y,r,r*.62,h('5f7f34'))
    t.l(14,-31,14,-22,h('d8c08a')); t.d(14,-20,2,2,h('d8c08a')); t.r(14,-20,1,1,(40,40,40)); return t.fim(12)
def espada():
    t=T(); t.d(0,-5,12,6,h('8a8a94')); [t.p(x,y,h('b8b8c4')) for x,y in((-7,-8),(-4,-9),(-9,-5),(2,-8))]; [t.p(x,y,h('5a7a34')) for x,y in((-8,-2),(-6,-1),(5,-3),(8,-4),(7,-2))]
    t.r(-1,-22,2,14,h('dfe6f0')); t.r(0,-22,1,14,h('98a4b8')); t.r(-5,-24,10,2,h('d8a838')); t.r(-1,-29,2,5,h('5a2a1a')); t.d(0,-30,1.5,1.5,h('d8303a')); return t.fim(14)
def banca():
    t=T(); t.vol(-15,-10,30,3,h('a87040')); t.r(-14,-7,2,7,h('6a4426')); t.r(12,-7,2,7,h('6a4426')); [t.r(-17+i*4,-27,4,5,h(('c8302c','f0dca0')[i%2])) for i in range(9)]; t.r(-17,-22,1,12,h('6a4426')); t.r(18,-22,1,12,h('6a4426'))
    for x in(-11,-4,3): t.l(x,-12,x+4,-14,h('f4ecd8')); t.p(x,-13,h('f4ecd8')); t.p(x+4,-13,h('f4ecd8'))
    t.d(10,-13,3,2,h('f4ecd8')); t.p(9,-13,OUT); return t.fim(19)
def boda():
    t=T(); t.vol(-20,-9,40,3,h('f4ecd8')); t.r(-18,-6,2,6,h('8a5a34')); t.r(16,-6,2,6,h('8a5a34')); t.d(-2,-12,6,3,h('d88a6a')); t.p(5,-13,OUT); t.d(4,-12,2,2,h('d88a6a')); [t.vol(x,-13,3,4,h(c)) for x,c in((-16,'a8242a'),(-11,'d8b058'),(11,'a8242a'))]
    t.r(-24,-34,1,34,h('6a4426')); t.r(24,-34,1,34,h('6a4426'))
    for i in range(48):
        y=-34+int(5*np.sin(i/47*np.pi)); t.p(-24+i,y,h('3a2a20')); 
        if i%6 in(1,2,3): t.r(-24+i,y+1,1,4-(abs(i%6-2)),h(('c8302c','f0d060','2f6db3','5f9a3c')[i//6%4]))
    return t.fim(27)
def ponte():
    t=T()
    for i in range(-26,27):
        y=-int(9*np.cos(i/26*1.4)); [t.p(i,y-j,h('9a8a74') if (i+j*3)%7 else h('6a5e50')) for j in range(4)]; t.p(i,y-8,h('8a5a34')); 
        if i%8==0: t.r(i,y-8,1,5,h('6a4426'))
        if abs(i)>12: [t.p(i,y+j,h('7a6c5a')) for j in range(1,-y) if abs(i)>16]
    return t.fim(0)
def cinzas():
    t=T(); [t.d(np.cos(a)*7,-2+np.sin(a)*3,1.6,1.4,h('7a7a84')) for a in np.arange(0,6.2,.8)]; t.d(0,-2,4,1.6,h('2a2428')); t.l(-4,-3,3,-1,h('4a3020')); t.l(-3,-1,4,-3,h('5a3a26')); t.p(0,-3,h('e8762c')); return t.fim(0)
def tabuleta():
    t=T(); t.r(0,-20,2,20,h('6a4426')); t.vol(-9,-19,12,4,h('a87040')); t.p(-10,-18,h('a87040')); t.p(-10,-17,h('a87040')); t.vol(0,-13,11,4,h('8a5a34')); t.p(11,-12,h('8a5a34')); t.p(11,-11,h('8a5a34')); return t.fim(5)
def galinha(f):
    t=T(); t.d(0,-3,3,2,h('f0e4d0')); t.r(2,-7+f,2,3,h('f0e4d0')); t.p(4,-6+f*2,h('e8a030')); t.p(2,-8+f,h('d8302c')); t.p(-1,-1,h('e8a030')); t.p(1,-1,h('e8a030')); return t.fim(4)
F=[]
def par(n,fn): F.append((n,fn(0))); F.append((n+'_1',fn(1)))
par('enxada',lambda f: gente('8a6a42','4a2c1c',0,'palha',0,adereco='enxada',ac=f)); par('ceifeira',lambda f: gente('4f7a4a','6a3a20',0,'lenco',1,True,adereco='enxada',ac=f))
par('cesto',lambda f: gente('a8503a','3a2418',f,'lenco',0,True,'cesto')); par('frade',lambda f: gente('6a4a30','4a3020',f,None,0,True,'cajado',True)); par('pastor',lambda f: gente('7a7a5a','2a1c18',f,'palha',1,adereco='cajado'))
par('miudo',lambda f: gente('4a7aa0','8a5a2a',f,None,0,peq=1)); par('lenhador',lambda f: gente('8a3a2c','5a3a20',f,'gorro',0,adereco='lenha')); par('romeiro',lambda f: gente('b0a48a','2a2024',f,'palha',2,adereco='cajado')); par('trovador',lambda f: gente('6a4a8a','8a5a2a',f,'pena',0,adereco='alaude'))
par('ovelha',ovelha); par('ovelha_p',lambda f: ovelha(f,True)); par('vaca',vaca); par('mula',mula); par('cavalo',cavalo); par('galinha',galinha)
par('carro',carro); par('carro_m',lambda f: carro(f,carga='caixas')); par('bombarda',bombarda)
for n,fn in(('circo',circo),('carroca',carroca_partida),('forca',forca),('espada',espada),('banca',banca),('boda',boda),('ponte',ponte),('cinzas',cinzas),('tabuleta',tabuleta)): F.append((n,fn()))
L=-(-len(F)//COL); S=np.zeros((L*CH,COL*CW,4),np.uint8)
for k,(n,a) in enumerate(F): y,x=divmod(k,COL); S[y*CH:(y+1)*CH,x*CW:(x+1)*CW]=a
raiz=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')
Image.fromarray(S).save(os.path.join(raiz,'imagens','gente.png'))
print([n for n,_ in F])

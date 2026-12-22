"""Pincel da interface: pinta materiais (pergaminho, couro, ferro, vidro...) em pixel art.
Cada peça é uma máscara e um relevo; a luz vem de cima, da esquerda, e o tom sai de uma paleta de sete cores com trama."""
import numpy as np, cairocffi as cairo, math, os
from scipy import ndimage as nd
from PIL import Image, ImageDraw, ImageFont
W,H=720,405
BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.47
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
B=np.tile(BAY,(H//4+1,W//4+1))[:H,:W].astype(np.float32)
hx=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)],np.float32)
R={k:[hx(c) for c in v.split()] for k,v in dict(
 papel='6b4524 94683a b98d54 d3ae74 e4c78f efd9a8 f8eac4',
 papel2='4a2f1c 71492a 95683c b38a55 c9a56e dabd88 e8d2a2',
 couro='1a0c0e 2d1416 45201d 5e2e25 7a4030 985840 b87a58',
 couroazul='0a0f1f 121b36 1b2b52 274173 365c98 4f7cba 7fa6d8',
 ouro='3a1f0c 6b3f14 9c6a1e c99532 e8bd4e f8df86 fff8cf',
 ferro='0e1016 1b1f28 2c323e 434b59 626c7b 8b95a1 bcc4cb',
 carvalho='140b0a 24130e 3a2016 52301f 6c432a 895a38 a97748',
 pedra='15141b 25242e 383743 4f4e5b 6b6a76 8c8b93 b4b2b4',
 pedraneg='08080e 10111b 1a1c2a 272a3c 393d52 53586e 7a7f93',
 osso='3a2f28 64533f 8f7a5a b5a07a d2c096 e8dab4 f8f0d4',
 lacre='2c0509 520a10 7f141a a8242a cb3f3a e86a58 ffa58c',
 lacreneg='07060a 131118 211e29 332f3d 4b4657 6d6779 9b95a5',
 azul='0a1230 12215a 1d388a 2b56b4 4a80d8 7fb0f0 c4e0ff',
 verde='08201a 0f3a2b 1a573b 2b7a4c 4a9f61 7cc482 bfe6b0',
 rubi='2a0412 550a22 8c1430 c02a3e e8564e ff9270 ffd2a8',
 vinho='1c0716 380d28 58183c 7c2850 a34068 c96a86 eaa2ae',
 ametista='150a30 2a1658 472688 6c42b6 966ede c0a0f4 e8d8ff',
 ambar='3a1600 6e2e02 a85408 dc8418 f8b43c ffdc78 fff6c8',
 turq='042028 0a3e4c 126476 2290a0 4cbcc0 90e0d8 d8fff0').items()}
def novo(): return np.zeros((H,W,4),np.float32)
def ras(f,ss=4,w=W,h=H):
    s=cairo.ImageSurface(cairo.FORMAT_A8,w*ss,h*ss); c=cairo.Context(s); c.scale(ss,ss); c.set_source_rgba(1,1,1,1); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND); f(c)
    a=np.frombuffer(s.get_data(),np.uint8).reshape(h*ss,s.get_stride())[:,:w*ss].reshape(h,ss,w,ss).mean((1,3))/255; return a.astype(np.float32)
def ruido(e,s=0,o=4,ax=1.,ay=1.):
    r=np.random.default_rng(s); out=np.zeros((H,W),np.float32); a=1; t=0
    for k in range(o):
        n=max(2,int(H/e*ay))+3; m=max(2,int(W/e*ax))+3; g=r.random((n,m)).astype(np.float32)
        u=(xx/e*ax)%(m-2); v=(yy/e*ay)%(n-2); i=u.astype(int); j=v.astype(int); fu=u-i; fv=v-j; fu=fu*fu*(3-2*fu); fv=fv*fv*(3-2*fv)
        out+=a*((g[j,i]*(1-fu)+g[j,i+1]*fu)*(1-fv)+(g[j+1,i]*(1-fu)+g[j+1,i+1]*fu)*fv); t+=a; a*=.5; e=max(1.6,e/2)
    return out/t
def edt(m): return nd.distance_transform_edt(m).astype(np.float32)
def bisel(m,r,forma='redondo'):
    d=np.clip(edt(m)/r,0,1); return r*np.sqrt(np.clip(1-(1-d)**2,0,1)) if forma=='redondo' else r*d
def por(dst,m,rgb,a=1.):
    k=(m.astype(np.float32)*a)[...,None]; A=dst[...,3:4]; na=k+A*(1-k); dst[...,:3]=np.where(na>0,(rgb*k+dst[...,:3]*A*(1-k))/np.maximum(na,1e-5),0); dst[...,3:4]=na
def sombra(dst,m,dx=3,dy=4,b=2.5,a=.55,cor='0a0608'):
    s=nd.gaussian_filter(np.roll(m.astype(np.float32),(dy,dx),(0,1)),b); por(dst,np.clip(s,0,1),hx(cor),a)
def mat(dst,m,h,rampa,g=1.,base=3.,tr=.75,cont='120a0c',som=None,luz=(-.55,-.72,.62),mod=0.,a=1.):
    """m: mascara bool; h: altura; rampa: nome ou lista de tons"""
    m=m>.5 if m.dtype!=bool else m
    if som: sombra(dst,m,*som)
    r=R[rampa] if isinstance(rampa,str) else rampa; P=np.stack(r)
    gy,gx=np.gradient(h.astype(np.float32)); n=1/np.sqrt(gx*gx+gy*gy+1); L=np.array(luz)/np.linalg.norm(luz)
    l=(-gx*L[0]-gy*L[1]+L[2])*n-L[2]
    q=np.clip(np.floor(base+l*g*5+mod+B*tr+.5),0,len(r)-1).astype(int)
    if cont:
        o=nd.binary_dilation(m)&~m; por(dst,o,hx(cont),a)
    por(dst,m,P[q],a)
def ch(dst,m,cor,a=1.): por(dst,m if m.dtype!=bool else m.astype(np.float32),hx(cor) if isinstance(cor,str) else cor,a)
def ret(x,y,w,h): return (xx>=x)&(xx<x+w)&(yy>=y)&(yy<y+h)
def disco(x,y,r,ry=None): return ((xx-x+.5)/r)**2+((yy-y+.5)/(ry or r))**2<=1
def cam(f): return ras(f)>.5
def arco(c,x,y,w,h):  # janela ogival
    r=w; c.new_path(); c.move_to(x,y+h); c.line_to(x,y+w*.8); c.curve_to(x,y+w*.38,x+w*.28,y+w*.1,x+w/2,y); c.curve_to(x+w*.72,y+w*.1,x+w,y+w*.38,x+w,y+w*.8); c.line_to(x+w,y+h); c.close_path()
def poli(c,p):
    c.new_path(); c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.close_path()
# ornamento: ramo de vinha com volutas e folhas
def folha(c,x,y,a,t):
    c.save(); c.translate(x,y); c.rotate(a); c.new_path(); c.move_to(0,0); c.curve_to(t*.3,-t*.55,t*.8,-t*.4,t,0); c.curve_to(t*.8,t*.4,t*.3,t*.55,0,0); c.fill(); c.restore()
def voluta(c,x,y,a,t,s=1,lw=1.5,f=True,v=1.55):
    """caracol que nasce em x,y na direcao a"""
    c.new_path(); c.set_line_width(lw); px,py,an=x,y,a; n=46; c.move_to(x,y); P=[]
    for k in range(n):
        q=k/n; an+=s*(v*2*math.pi/n)*(.35+1.5*q); st=t*.13*(1-q)**.72; px+=math.cos(an)*st; py+=math.sin(an)*st; c.line_to(px,py); P.append((px,py,an))
    c.stroke(); c.arc(px,py,lw*1.05,0,7); c.fill()
    if f:
        for i,k in((6,-1),(13,1),(20,-1)): folha(c,*P[i][:2],P[i][2]-s*k*.9,t*.27)
    return P
def ramo(c,x0,y0,x1,y1,t=16,lw=1.5,amp=4,passo=None,f=True):
    L=math.hypot(x1-x0,y1-y0); a=math.atan2(y1-y0,x1-x0); n=max(2,int(L/(passo or t*1.25))); c.set_line_width(lw); c.new_path()
    q=lambda u:(x0+(x1-x0)*u-math.sin(a)*math.sin(u*n*math.pi)*amp, y0+(y1-y0)*u+math.cos(a)*math.sin(u*n*math.pi)*amp)
    c.move_to(*q(0)); [c.line_to(*q(k/160)) for k in range(161)]; c.stroke()
    for i in range(n):
        u=(i+.25)/n; X,Y=q(u); s=1 if i%2 else -1; voluta(c,X,Y,a+s*.5,t,s,lw,f)
AQUI=os.path.dirname(os.path.abspath(__file__)); RAIZ=os.path.join(AQUI,'..','..')
_ic=np.array(Image.open(os.path.join(RAIZ,'imagens','ui_icones.png')).convert('RGBA'))[...,3]
import re
ICO={k:int(v) for k,v in re.findall(r'"([a-z0-9-]+)": (\d+)',open(os.path.join(RAIZ,'scripts','jogo','icones_ui.gd')).read())}
def icone(n,x,y,t):
    k=ICO[n]; c=_ic[k//20*64:k//20*64+64,k%20*64:k%20*64+64]; a=np.array(Image.fromarray(c).resize((t,t),Image.LANCZOS))/255; m=np.zeros((H,W),bool); x,y=int(x),int(y)
    X0,Y0=max(0,x),max(0,y); X1,Y1=min(W,x+t),min(H,y+t); m[Y0:Y1,X0:X1]=a[Y0-y:Y1-y,X0-x:X1-x]>.42; return m
def colar(dst,im,x,y):
    im=np.asarray(im,np.float32); h,w=im.shape[:2]; m=np.zeros((H,W),np.float32); c=np.zeros((H,W,3),np.float32); X0,Y0=max(0,x),max(0,y); X1,Y1=min(W,x+w),min(H,y+h)
    s=im[Y0-y:Y1-y,X0-x:X1-x]; m[Y0:Y1,X0:X1]=s[...,3]/255 if im.shape[2]==4 else 1; c[Y0:Y1,X0:X1]=s[...,:3]; por(dst,m,c)
def F(n,t): return ImageFont.truetype(os.path.join(RAIZ,'fontes',n+'.ttf'),t)
def pagina(p,m,seed,x0,x1,meio,ramp='papel'):
    n=ruido(60,seed,5); f=ruido(7,seed+1,3); d=edt(m); h=n*7+f*1.1
    lomba=np.clip(1-np.abs(xx-meio)/46,0,1); 
    mod=.9-np.clip(1-d/16,0,1)**1.4*2.4*(.5+ruido(18,seed+2,3))-lomba**1.6*2.5
    man=np.clip(ruido(48,seed+3,4)-.57,0,1)*5; mat(p,m,h,ramp,g=.9,base=4.1,mod=mod-man,tr=.42,cont=None)
def moldura_ouro(p,x,y,w,h,e=6,som=(2,3,2,.5),vinha=True,campo='azul'):
    o=ret(x-e,y-e,w+2*e,h+2*e)&~ret(x,y,w,h); mat(p,ret(x-e,y-e,w+2*e,h+2*e),np.zeros((H,W)),campo,base=2,som=som,tr=.4)
    a=ret(x-e,y-e,w+2*e,h+2*e)&~ret(x-e+1,y-e+1,w+2*e-2,h+2*e-2)|(ret(x-1,y-1,w+2,h+2)&~ret(x,y,w,h)); 
    if vinha and e>=6:
        v=cam(lambda c:[ramo(c,x-e/2,y-e/2,x+w+e/2,y-e/2,e*.95,.8,1),ramo(c,x-e/2,y+h+e/2,x+w+e/2,y+h+e/2,e*.95,.8,1),ramo(c,x-e/2,y,x-e/2,y+h,e*.95,.8,1),ramo(c,x+w+e/2,y,x+w+e/2,y+h,e*.95,.8,1)])&o; a|=v
    mat(p,a,bisel(a,1.5),'ouro',base=3.4,cont=None)
    for i in(0,1):
        for j in(0,1):
            q=disco(x-e/2+i*(w+e),y-e/2+j*(h+e),e*.62+1.2); mat(p,q,bisel(q,3),'ouro',base=3.6); q=disco(x-e/2+i*(w+e),y-e/2+j*(h+e),e*.28+.6); mat(p,q,bisel(q,2),'rubi',base=3.8,cont=None)
def capital(p,letra,x,y,t,campo='azul',fonte='UncialAntiqua-Regular',cor='ouro'):
    mat(p,ret(x,y,t,t),ruido(8,3)*1.5,campo,base=2.1,som=(1,2,1.5,.4)); b=ret(x,y,t,t)
    v=cam(lambda c:[voluta(c,x+2,y+t-2,-1.2,t*.75,1,1.1),voluta(c,x+t-2,y+2,1.9,t*.75,1,1.1),voluta(c,x+2,y+3,.4,t*.5,1,1),voluta(c,x+t-2,y+t-3,3.5,t*.5,1,1)])&ret(x+2,y+2,t-4,t-4)
    mat(p,v,bisel(v,1),'turq' if campo=='azul' else 'ambar',base=3.3,cont=None)
    q=b&~ret(x+2,y+2,t-4,t-4); mat(p,q,bisel(q,2),'ouro',base=3.4,cont=None)
    im=Image.new('L',(W,H)); d=ImageDraw.Draw(im); d.text((x+t/2,y+t/2),letra,font=F(fonte,int(t*.92)),fill=255,anchor='mm'); m=np.array(im)>110; m=nd.shift(m.astype(float),(0,0))>.5
    mat(p,m,bisel(m,3)*1.2,cor,base=3.9,cont='1a0a10')
def lacre(p,x,y,r,rampa,ic,seed=0,fita=None):
    a=np.arctan2(yy-y,xx-x); rr=np.hypot(xx-x,yy-y); g=np.random.default_rng(seed); b=r*(1+.07*np.sin(a*3+g.random()*6)+.05*np.sin(a*5+g.random()*6)+.035*np.sin(a*8+g.random()*6))
    if fita:
        for s,k in((-1,0),(1,1)):
            m=cam(lambda c:poli(c,[(x-3+s*4,y),(x+5+s*4,y),(x+7+s*(r*.75),y+r*1.75),(x+2+s*(r*.75),y+r*1.55),(x-3+s*(r*.75),y+r*1.8)]) or c.fill()); mat(p,m,np.sin((xx+yy*.4)*.6)*.8,fita,base=2.8-k*.5,som=(1,2,1,.35))
    m=rr<b; mat(p,m,bisel(m,r*.32)*1.1-np.where(rr<r*.7,1.6,0)+ruido(6,seed)*1.2,rampa,g=1.05,base=3.0,som=(2,3,1.6,.5))
    t=int(r*1.25); i=icone(ic,round(x-t/2),round(y-t/2),t)&m; mat(p,i,bisel(i,2)*1.3,rampa,base=4.9,g=1.0,cont=None); o=nd.binary_dilation(i)&~i; k=np.roll(o,(1,1),(0,1))&~i; ch(p,k,R[rampa][1],.7)
def barra(p,x,y,w,h,f,ramp,fundo='2a1610'):
    ch(p,ret(x-1,y-1,w+2,h+2),fundo); m=ret(x,y,int(w*f),h); mat(p,m,bisel(m,h/2),ramp,base=3.6,cont=None)

# ---------- o que é preciso para peças que se repetem ----------
def rper(per,e,seed=0,o=4,py=None):
    """ruído que se repete de "per" em "per" pontos (para o meio das molduras)"""
    r=np.random.default_rng(seed); out=np.zeros((H,W),np.float32); a=1; t=0; py=py or per
    for _ in range(o):
        n=max(1,round(per/e)); m=max(1,round(py/e)); g=r.random((m,n)).astype(np.float32); u=xx/per*n; v=yy/py*m; i=np.floor(u).astype(int); j=np.floor(v).astype(int); fu=u-i; fv=v-j; fu=fu*fu*(3-2*fu); fv=fv*fv*(3-2*fv)
        q=lambda J,I: g[J%m,I%n]
        out+=a*((q(j,i)*(1-fu)+q(j,i+1)*fu)*(1-fv)+(q(j+1,i)*(1-fu)+q(j+1,i+1)*fu)*fv); t+=a; a*=.5; e=max(1.6,e/2)
    return out/t
def guardar(p,nome,x,y,w,h,esc=2):
    im=Image.fromarray(np.clip(np.concatenate([p[...,:3],p[...,3:4]*255],2)[y:y+h,x:x+w],0,255).astype(np.uint8)); im=im.resize((w*esc,h*esc),Image.NEAREST); im.save(os.path.join(RAIZ,'imagens','ui',nome+'.png'),optimize=False); return im

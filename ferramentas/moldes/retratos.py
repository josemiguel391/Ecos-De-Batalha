#!/usr/bin/env python3
"""Os dez companheiros, pintados a 96 x 112 com relevo e luz. Saída: imagens/retratos.png (fundo transparente)."""
import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from pincel import *
OX,OY=30,20; CX=OX+48
def pal(s): return [hx(c) for c in s.split()]
PELE={'clara':pal('4a2030 8a4a48 c07a62 dda07c f0c09a fbdab6 fff0d8'),'morena':pal('3a1a28 6e3a34 9c5c44 bd7e58 d69c70 eabb8e f8dab4'),'escura':pal('1e0e1c 40202a 663a34 885240 a86e52 c69070 e4b896'),'rosada':pal('501c2c 94443e cc7258 e89a78 f8bc98 ffd8b8 fff0dc'),'velha':pal('4a2834 805050 b07c6a d0a288 e6c2a4 f5dcc2 fff2e0')}
CAB={'ruivo':pal('1e0a0e 3e1414 6a2418 94381e bc562c dd8044 f4b070'),'castanho':pal('140c10 2a1a18 462c20 664430 8a6244 b0885e d4b088'),'branco':pal('4a4656 767288 9c9aac bfc0cc dadce4 eef0f4 ffffff'),'preto':pal('08070e 14121e 221f2e 343042 4c4a60 6c6c86 9a9cb4'),'louro':pal('3e200e 6e4418 a06e24 cc9a3c e8c060 f8dc8c fff2c4'),'laranja':pal('2c0a08 5c1a0c 963410 c8541a ea7c30 fca858 ffd49a')}
PANO={k:R[k] for k in R}; PANO.update({'tunica':pal('10140e 1e2a1a 30442a 48623c 647f52 8aa470 b8cc9a'),'habito':pal('150c0a 2c1a12 46301e 62462e 806042 a4825e ccac86'),'linho':pal('3a3a44 60606c 8a8a92 b0aeb0 cfccc8 e8e4da fcf8ee'),'roxo':pal('0e0a1a 1c1530 2e234c 44356c 60508e 8674b2 b8a8da')})
def g(x,y,rx,ry): return np.exp(-(((xx-x)/rx)**2+((yy-y)/ry)**2))
def risco(p,pts,w,cor,curva=True):
    def f(c):
        c.set_line_width(w); c.move_to(*pts[0])
        if len(pts)==4 and curva: c.curve_to(*pts[1],*pts[2],*pts[3])
        else: [c.line_to(*q) for q in pts[1:]]
        c.stroke()
    m=cam(f); ch(p,m,cor); return m
def busto(k):
    p=novo(); pl=PELE[k['pele']]; cb=CAB[k['cab']]; L=k.get('larg',21); A=k.get('alt',27); hy=OY+47; cx=CX; mood=k.get('mood',{}); quad=ret(OX,OY,96,112)
    fio=lambda a=1.25,b=.12:np.sin((xx+np.sin(yy*b)*4)*a)*.9
    # cabelo de trás
    if k.get('atras')=='longo': m=cam(lambda c:(c.move_to(cx-L-8,hy-10),c.curve_to(cx-L-10,hy-38,cx+L+10,hy-38,cx+L+8,hy-10),c.curve_to(cx+L+13,hy+18,cx+L+12,hy+34,cx+L+2,hy+46),c.line_to(cx-L-2,hy+46),c.curve_to(cx-L-12,hy+34,cx-L-13,hy+18,cx-L-8,hy-10),c.fill())); mat(p,m,bisel(m,9)+fio(),cb,base=1.9)
    if k.get('atras')=='capuz': m=cam(lambda c:(c.move_to(cx,hy-46),c.curve_to(cx+30,hy-44,cx+36,hy-8,cx+34,hy+36),c.line_to(cx-34,hy+36),c.curve_to(cx-36,hy-8,cx-30,hy-44,cx,hy-46),c.fill())); mat(p,m,bisel(m,8)+ruido(9,3,3)*3,PANO[k['pano2']],base=1.3)
    # ombros e roupa
    wb=k.get('ombros',43); o=cam(lambda c:(c.move_to(cx-wb,OY+114),c.curve_to(cx-wb,OY+88,cx-26,OY+84,cx-13,OY+76),c.line_to(cx+13,OY+76),c.curve_to(cx+26,OY+84,cx+wb,OY+88,cx+wb,OY+114),c.close_path(),c.fill())); mat(p,o,bisel(o,14)*1.1+ruido(11,k['s'],3)*4+np.sin((xx-cx)*.22+np.abs(xx-cx)*.02*(yy-OY-80))*1.2,PANO[k['roupa']],base=2.5)
    # pescoço
    n=cam(lambda c:(poli(c,[(cx-L*.52,hy+14),(cx+L*.52,hy+14),(cx+L*.6,OY+84),(cx,OY+94),(cx-L*.6,OY+84)]),c.fill())); mat(p,n,bisel(n,7),pl,base=2.1,tr=.35,mod=-g(cx,hy+24,16,9)*1.6)
    if 'gola' in k: k['gola'](p,cx,hy)
    # orelhas
    if k.get('orelhas',True):
        for s in(-1,1): m=disco(cx+s*(L+.5),hy+2,3.6,6); mat(p,m,bisel(m,3),pl,base=2.7+(.4 if s<0 else -.6),tr=.3); ch(p,disco(cx+s*(L+.8),hy+2,1.5,3),R['couro'][2],.35)
    # cara
    jq=k.get('queixo',.62); f=cam(lambda c:(c.move_to(cx-L,hy-6),c.curve_to(cx-L-1,hy-A-6,cx+L+1,hy-A-6,cx+L,hy-6),c.curve_to(cx+L,hy+9,cx+L*jq+4,hy+20,cx+L*.34,hy+A-1),c.curve_to(cx+L*.15,hy+A+1.5,cx-L*.15,hy+A+1.5,cx-L*.34,hy+A-1),c.curve_to(cx-L*jq-4,hy+20,cx-L,hy+9,cx-L,hy-6),c.fill()))
    ny=hy+8; h=bisel(f,L*.75)*(.44 if k.get('ela') else .62)+g(cx,ny-1,3.4,8)*4.2+g(cx,ny+3,4.8,3.2)*3.2+(g(cx-12,hy+8,7,6)+g(cx+12,hy+8,7,6))*(1.7+k.get('bochecha',0))-(g(cx-9.5,hy,6,3.8)+g(cx+9.5,hy,6,3.8))*2.5+g(cx,hy-9,17,3.4)*1.6+g(cx,hy+A-6,7,4)*1.9+g(cx,hy+17,8,2)*.8
    mat(p,f,h,pl,base=3.25,g=1.0,tr=.2 if k.get('ela') else .32,mod=-np.clip((xx-cx)/L,0,1)**2*.9-np.clip((yy-hy-16)/14,0,1)*(.1 if k.get('ela') else .5)+(.15 if k.get('ela') else 0))
    for s in(-1,1): por(p,np.clip(g(cx+s*12,hy+9,6,4.2),0,1)*f*k.get('cora',.22),hx('d8483c'))
    # rugas
    if k.get('velho'):
        for s in(-1,1): risco(p,[(cx+s*6,hy+8),(cx+s*9,hy+12),(cx+s*10,hy+15),(cx+s*9.5,hy+18)],.9,pl[2]); risco(p,[(cx+s*5,hy+5.5),(cx+s*9,hy+7.5),(cx+s*13,hy+6.5),(cx+s*14,hy+5)],.8,pl[2]); risco(p,[(cx+s*17,hy-2),(cx+s*19,hy-3.5)],.7,pl[2])
        risco(p,[(cx-9,hy-16),(cx-3,hy-18),(cx+3,hy-18),(cx+9,hy-16)],.8,pl[2]); risco(p,[(cx-8,hy-19.5),(cx-3,hy-21),(cx+3,hy-21),(cx+8,hy-19.5)],.7,pl[2])
    # olhos
    ab=k.get('abertura',1.); esc='1a0f16'
    for s in(-1,1):
        ex=cx+s*9.5; ey=hy+.5
        if k.get('pala')==s: continue
        if k.get('ri')==s or k.get('ri')==0: risco(p,[(ex-5,ey+1.5),(ex-2,ey-2.5),(ex+2,ey-2.5),(ex+5,ey+1.5)],1.5,esc); continue
        w=cam(lambda c:(c.move_to(ex-5.2,ey+.6),c.curve_to(ex-2.5,ey-3.6*ab,ex+2.5,ey-3.6*ab,ex+5.2,ey+.2),c.curve_to(ex+2.5,ey+2.9*ab,ex-2.5,ey+2.9*ab,ex-5.2,ey+.6),c.fill())); ch(p,w,'f2ead8'); ch(p,w&(yy<ey-1.2),'b8a89a'); ix=ex+k.get('olha',0); i=disco(ix+.2,ey+.2,2.7)&w; ch(p,i,k['iris']); ch(p,i&(yy>ey+.6),k.get('iris2',k['iris'])); ch(p,disco(ix+.2,ey+.2,1.3)&w,'0c0810'); ch(p,ret(int(ix-1),int(ey-1.5),1,1)&quad,'ffffff')
        risco(p,[(ex-5.8,ey+.8),(ex-3,ey-4.2*ab),(ex+3,ey-4.2*ab),(ex+6,ey+.2)],1.5,esc); risco(p,[(ex-4,ey+2.6*ab),(ex-1.5,ey+3.7*ab),(ex+1.5,ey+3.7*ab),(ex+4,ey+2.3*ab)],.7,pl[1])
        if k.get('pestanas'): risco(p,[(ex+s*5,ey-.5),(ex+s*7.6,ey-2.6)],1.2,esc)
    for s in(-1,1):
        ex=cx+s*9.5; dz=mood.get('dentro',0); fz=mood.get('fora',0)+(mood.get('ergue',0) if s==mood.get('lado',1) else 0); y=hy-7.5+mood.get('alto',0); a,b=(ex-s*6,y-dz),(ex+s*7,y-fz+1.5); m=cam(lambda c:(c.move_to(*a),c.curve_to(ex-s*2,y-dz*.6-2.6,ex+s*3,y-fz*.7-2.6,*b),c.curve_to(ex+s*3,y-fz*.7+.4,ex-s*2,y-dz*.6+.8,a[0],a[1]+2.6),c.close_path(),c.fill())); mat(p,m,bisel(m,1.5),k.get('sobr',cb),base=k.get('sobrb',1.7),cont=None,tr=.3)
    # nariz e boca
    for s in(-1,1): risco(p,[(cx+s*4.6,ny+3),(cx+s*5.4,ny+5),(cx+s*4,ny+6),(cx+s*2.4,ny+5.2)],1,pl[1])
    risco(p,[(cx+3,hy-3),(cx+3.8,hy+2),(cx+3.6,hy+5),(cx+4.4,ny+2)],.9,pl[2]); ch(p,ret(int(cx-2),int(ny+1),2,2),pl[6],.7)
    by=hy+17.5; so=mood.get('sorri',0); tw=mood.get('torto',0); bw=k.get('boca',7.5); lab=k.get('labio','a84440')
    if mood.get('dentes'):
        m=cam(lambda c:(c.move_to(cx-bw,by-so),c.curve_to(cx-bw*.4,by+.3,cx+bw*.4,by+.3,cx+bw,by-so-tw),c.curve_to(cx+bw*.5,by+5.5,cx-bw*.5,by+5.5,cx-bw,by-so),c.fill())); ch(p,m,'6a1c24'); ch(p,m&(yy<by+2.2),'f6ecd8')
    else:
        m=cam(lambda c:(c.move_to(cx-bw*.8,by-so*.8),c.curve_to(cx-2,by-2.6,cx+2,by-2.6,cx+bw*.8,by-so*.8-tw),c.curve_to(cx+3,by+4.6,cx-3,by+4.6,cx-bw*.8,by-so*.8),c.fill())); mat(p,m,bisel(m,3),pal('3a0c18 6a2028 943238 b84a48 d06a60 e69080 f8c0ac') if not k.get('labio') else k['labio'],base=2.7,cont=None,tr=.3)
    risco(p,[(cx-bw,by-so),(cx-bw*.35,by+.8),(cx+bw*.35,by+.8),(cx+bw,by-so-tw)],1.3,'3c1018')
    # barba
    if 'barba' in k: k['barba'](p,cx,hy,L,A,cb,by)
    if 'frente' in k: k['frente'](p,cx,hy,L,A,cb,fio)
    if 'extra' in k: k['extra'](p,cx,hy,L,A,cb,pl)
    p[~quad]=0; return p
def topo(p,cx,hy,L,A,cb,h,d=0,lado=-6,base=3.0):   # cabelo a cair dos dois lados de um risco
    m=cam(lambda c:(c.move_to(cx-L-3,hy+4+d),c.curve_to(cx-L-8,hy-A-14,cx+L+8,hy-A-14,cx+L+3,hy+4+d),c.curve_to(cx+L-1,hy-6,cx+L-3,hy-14,cx+lado,hy-A+4),c.curve_to(cx-L+3,hy-14,cx-L+1,hy-6,cx-L-3,hy+4+d),c.fill())); mat(p,m,bisel(m,6)+h,cb,base=base); return m
def tranca(p,x,y0,y1,cb,s=1):
    for i,y in enumerate(np.arange(y0,y1,6.2)):
        for k in(0,1): m=cam(lambda c:(c.save(),c.translate(x+(k*2-1)*2.4+math.sin(i*.5)*1.6,y+k*3),c.rotate((k*2-1)*-.6),c.scale(1,.62),c.arc(0,0,6,0,7),c.restore(),c.fill())); mat(p,m,bisel(m,4)+np.sin((xx+yy*(k*2-1))*1.6)*.7,cb,base=3.0)
def barbaforma(p,cx,hy,L,A,cb,by,comp,larg,big=True,seed=1):
    m=cam(lambda c:(c.move_to(cx-L-.5,hy+4),c.curve_to(cx-L,hy+18,cx-larg,hy+A+4,cx-larg*.5,hy+A+comp),c.curve_to(cx-larg*.2,hy+A+comp+5,cx+larg*.2,hy+A+comp+5,cx+larg*.5,hy+A+comp),c.curve_to(cx+larg,hy+A+4,cx+L,hy+18,cx+L+.5,hy+4),c.curve_to(cx+L-3,hy+12,cx+9,hy+11,cx+7,hy+12.5),c.curve_to(cx+3,hy+11,cx-3,hy+11,cx-7,hy+12.5),c.curve_to(cx-9,hy+11,cx-L+3,hy+12,cx-L-.5,hy+4),c.fill())); b=disco(cx,by+1.5,6.6,3.4); m&=~b; mat(p,m,bisel(m,7)+np.sin((xx-cx)*1.1+np.sin(yy*.3+seed)*1.5)*1.0,cb,base=2.9)
    if big:
        for s in(-1,1): q=cam(lambda c:(c.move_to(cx,by-4),c.curve_to(cx+s*4,by-7,cx+s*11,by-5,cx+s*14,by+2),c.curve_to(cx+s*9,by+.5,cx+s*4,by,cx,by-1.5),c.fill())); mat(p,q,bisel(q,2.5)+np.sin((xx+yy*s)*1.2)*.5,cb,base=3.3)
def lenco(p,cx,hy,cor):
    for s,x in((-1,-1),(1,1)): m=cam(lambda c:(poli(c,[(cx-s*3,hy+33),(cx+s*17,hy+25),(cx+s*20,hy+33),(cx+s*2,hy+46)]),c.fill())); mat(p,m,bisel(m,4)+np.sin((xx*s+yy)*.7)*.9,PANO[cor],base=2.8)
    m=disco(cx,hy+41,5); mat(p,m,bisel(m,4),PANO[cor],base=3.2); m=cam(lambda c:(poli(c,[(cx-3,hy+44),(cx+4,hy+44),(cx+9,hy+64),(cx-2,hy+62)]),c.fill())); mat(p,m,bisel(m,3)+np.sin(xx*.9)*.6,PANO[cor],base=2.7)
def placaaco(p,cx,hy):
    for s in(-1,1):
        for i in range(3): m=cam(lambda c:(c.save(),c.translate(cx+s*(31+i*3),hy+46+i*8),c.scale(1,.62),c.arc(0,0,15-i,0,7),c.restore(),c.fill())); mat(p,m,bisel(m,8),PANO['ferro'],base=3.5); 
        q=disco(cx+s*31,hy+44,2); mat(p,q,bisel(q,2),'ouro',base=3.8)
def gorjal(p,cx,hy): m=cam(lambda c:(poli(c,[(cx-17,hy+31),(cx+17,hy+31),(cx+22,hy+42),(cx,hy+58),(cx-22,hy+42)]),c.fill())); mat(p,m,bisel(m,6),PANO['ferro'],base=3.4)
def golaV(cor,fio='ouro',w=5):
    def f(p,cx,hy):
        for s in(-1,1): m=cam(lambda c:(poli(c,[(cx+s*12,hy+27),(cx+s*(17+w*.4),hy+31),(cx+s*3,hy+66),(cx-s*2,hy+60)]),c.fill())); mat(p,m,bisel(m,3),PANO[cor],base=3.2)
    return f
def argola(p,x,y,r=4): m=disco(x,y,r)&~disco(x,y,r-1.7); mat(p,m,bisel(m,1.5),'ouro',base=4.0,cont='3a1f0c')
def capuz(p,cx,hy,cor,ab=22,al=31):
    a=cam(lambda c:(c.move_to(cx,hy-46),c.curve_to(cx+31,hy-45,cx+37,hy-8,cx+31,hy+38),c.curve_to(cx+16,hy+50,cx-16,hy+50,cx-31,hy+38),c.curve_to(cx-37,hy-8,cx-31,hy-45,cx,hy-46),c.fill())); b=cam(lambda c:(c.move_to(cx,hy-al-2),c.curve_to(cx+ab,hy-al,cx+ab+2,hy,cx+ab-3,hy+22),c.curve_to(cx+9,hy+38,cx-9,hy+38,cx-ab+3,hy+22),c.curve_to(cx-ab-2,hy,cx-ab,hy-al,cx,hy-al-2),c.fill())); m=a&~b; mat(p,m,bisel(m,8)*1.1+ruido(10,4,3)*2.5,PANO[cor],base=2.7); s=nd.binary_dilation(m,iterations=3)&b&(yy<hy+20); por(p,s*(p[...,3]>0),hx('140a14'),.35)
# ---------- os dez ----------
def brites_f(p,cx,hy,L,A,cb,fio): topo(p,cx,hy,L,A,cb,fio(1.1,.15),6,-7); tranca(p,cx+27,hy+16,hy+60,cb); m=ret(int(cx+22),int(hy+12),10,4); mat(p,m,bisel(m,2),'lacre',base=3.2)
def brites_e(p,cx,hy,L,A,cb,pl): risco(p,[(cx+13,hy-13),(cx+11,hy-4)],1.4,pl[5]); risco(p,[(cx+10,hy+5),(cx+8,hy+13)],1.4,pl[5]); risco(p,[(cx+14.2,hy-13),(cx+12.2,hy-4)],.8,'8e3a34'); risco(p,[(cx+11.2,hy+5),(cx+9.2,hy+13)],.8,'8e3a34')
def tome_b(p,cx,hy,L,A,cb,by): barbaforma(p,cx,hy,L,A,cb,by,1,12,True)
def tome_f(p,cx,hy,L,A,cb,fio): m=cam(lambda c:(c.move_to(cx-L,hy-8),c.curve_to(cx-14,hy-A-6,cx+14,hy-A-6,cx+L,hy-8),c.curve_to(cx+12,hy-17,cx+4,hy-14,cx-2,hy-19),c.curve_to(cx-8,hy-13,cx-15,hy-15,cx-L,hy-8),c.fill())); mat(p,m,bisel(m,4)+fio(),cb,base=2.8); capuz(p,cx,hy,'tunica'); q=disco(cx+13,hy+46,5); mat(p,q,bisel(q,4),'ouro',base=3.4)
def inacia_f(p,cx,hy,L,A,cb,fio):
    topo(p,cx,hy,L,A,cb,fio(1.3,.1),0,-2); m=cam(lambda c:(c.move_to(cx-L-5,hy-6),c.curve_to(cx-L-8,hy-A-18,cx+L+8,hy-A-18,cx+L+5,hy-6),c.curve_to(cx+14,hy-A+3,cx-14,hy-A+3,cx-L-5,hy-6),c.fill())); mat(p,m,bisel(m,7)+np.sin(xx*.5)*1.2,PANO['linho'],base=3.3); q=m&~nd.binary_erosion(m,iterations=3)&(yy>hy-A-4); mat(p,q,bisel(q,2),PANO['azul'],base=2.9,cont=None)
def inacia_e(p,cx,hy,L,A,cb,pl):
    c_=cam(lambda c:(c.set_line_width(1.3),c.move_to(cx+20,hy+62),c.curve_to(cx+22,hy+50,cx+27,hy+44,cx+26,hy+34),c.stroke())); ch(p,c_,'2b5a34')
    for i,(x,y,a) in enumerate([(26,36,-1.2),(25,42,-2.6),(27,46,-.3),(23,50,-2.8),(24,55,-.4)]): m=cam(lambda c:folha(c,cx+x,hy+y,a,8)); mat(p,m,bisel(m,2),'verde',base=3.6)
def balt_b(p,cx,hy,L,A,cb,by): barbaforma(p,cx,hy,L,A,cb,by,24,19,True,3)
def balt_e(p,cx,hy,L,A,cb,pl):
    por(p,g(cx-8,hy-22,6,4)*(p[...,3]>0),hx('fff6e4'),.75)
    for s in(-1,1): m=disco(cx+s*9.5,hy+1,8)&~disco(cx+s*9.5,hy+1,6.4); mat(p,m,bisel(m,1.4),'ouro',base=3.9,cont='3a1f0c'); por(p,(disco(cx+s*9.5,hy+1,6.4)&((xx-yy)%17<3)).astype(float),hx('ffffff'),.28)
    m=ret(int(cx-2),int(hy-1),4,2); ch(p,m,'e8bd4e')
    for s in(-1,1): m=cam(lambda c:(c.move_to(cx+s*(L-2),hy+2),c.curve_to(cx+s*(L+5),hy-6,cx+s*(L+6),hy+8,cx+s*(L+1),hy+12),c.fill())); mat(p,m,bisel(m,3)+np.sin(yy*1.2)*.5,cb,base=2.8)
def leonor_f(p,cx,hy,L,A,cb,fio): topo(p,cx,hy,L,A,cb,np.sin((xx-cx)*.9+np.abs(yy-hy)*.1)*.8,8,0,2.7); m=disco(cx,hy-A-10,11,8); mat(p,m,bisel(m,7)+np.sin(xx*1.1+yy*.6)*.8,cb,base=2.9); m=ret(int(cx-8),int(hy-A-5),17,3); mat(p,m,bisel(m,1.5),'ouro',base=3.8)
def leonor_e(p,cx,hy,L,A,cb,pl):
    for s in(-1,1): q=disco(cx+s*(L+2),hy+10,2.2); mat(p,q,bisel(q,2),'ouro',base=4); q=disco(cx+s*(L+2),hy+15,3,3.8); mat(p,q,bisel(q,3),'rubi',base=3.6)
    m=cam(lambda c:(c.move_to(cx+20,hy+2),c.curve_to(cx+26,hy-14,cx+36,hy-26,cx+42,hy-32),c.curve_to(cx+40,hy-20,cx+34,hy-8,cx+20,hy+2),c.fill())); mat(p,m,bisel(m,3)+np.sin((xx+yy)*1.3)*.5,PANO['linho'],base=3.6); risco(p,[(cx+40,hy-30),(cx+19,hy+4)],.9,'8a6a42',False); m=ret(int(cx-14),int(hy+47),29,3); mat(p,m,bisel(m,1.5),'ouro',base=3.7); q=disco(cx,hy+52,5); mat(p,q,bisel(q,4),'ouro',base=3.6)
def gil_b(p,cx,hy,L,A,cb,by):
    for s in(-1,1): q=cam(lambda c:(c.move_to(cx,by-4.6),c.curve_to(cx+s*5,by-7,cx+s*11,by-3,cx+s*15,by-9),c.curve_to(cx+s*13,by+1,cx+s*5,by-1.4,cx,by-2.6),c.fill())); mat(p,q,bisel(q,2),cb,base=3.0)
    m=cam(lambda c:(poli(c,[(cx-3.5,by+6),(cx+3.5,by+6),(cx+1.5,by+16),(cx-1.5,by+16)]),c.fill())); mat(p,m,bisel(m,2),cb,base=3.0)
def gil_f(p,cx,hy,L,A,cb,fio):
    topo(p,cx,hy,L,A,cb,fio(.8,.2)*1.2,14,5); m=cam(lambda c:(c.save(),c.translate(cx-4,hy-A-3),c.rotate(-.2),c.scale(1,.44),c.arc(0,0,32,0,7),c.restore(),c.fill())); mat(p,m,bisel(m,9)+ruido(8,6,3)*2,'azul',base=2.8); b=cam(lambda c:(c.move_to(cx-L-4,hy-13),c.curve_to(cx-10,hy-A+1,cx+10,hy-A-1,cx+L+3,hy-19),c.line_to(cx+L+3,hy-23),c.curve_to(cx+10,hy-A-6,cx-10,hy-A-4,cx-L-4,hy-17),c.fill())); mat(p,b,bisel(b,2),'ouro',base=3.3)
    q=cam(lambda c:(c.move_to(cx+17,hy-25),c.curve_to(cx+26,hy-46,cx+40,hy-50,cx+46,hy-46),c.curve_to(cx+42,hy-32,cx+30,hy-24,cx+17,hy-25),c.fill())); mat(p,q,bisel(q,4)+np.sin((xx*1.2+yy)*1.1)*.7,'lacre',base=3.4); risco(p,[(cx+17,hy-25),(cx+44,hy-46)],1,'ffd9a0',False)
def zul_f(p,cx,hy,L,A,cb,fio):
    m=cam(lambda c:(c.move_to(cx-L-4,hy-5),c.curve_to(cx-L-8,hy-A-17,cx+L+8,hy-A-17,cx+L+4,hy-5),c.curve_to(cx+12,hy-A+5,cx-12,hy-A+5,cx-L-4,hy-5),c.fill())); mat(p,m,bisel(m,8)+np.sin((xx-cx)*.35+(yy-hy)*.25)*1.4,'lacre',base=3.0)
    for i in range(9): x=cx-20+i*5; y=hy-A+5+((i-4)/4)**2*13; q=disco(x,y,2.4); mat(p,q,bisel(q,2),'ouro',base=4)
    for a,b in((0,9),(5,18)): m=cam(lambda c:(poli(c,[(cx+L+1,hy-10),(cx+L+8,hy-12+a),(cx+L+15,hy+8+b),(cx+L+6,hy+10+b)]),c.fill())); mat(p,m,bisel(m,3)+np.sin(xx*.8)*.7,'lacre',base=2.7)
def zul_e(p,cx,hy,L,A,cb,pl): argola(p,cx-L-1,hy+13,5); argola(p,cx+L+1,hy+13,5)
def ursel_b(p,cx,hy,L,A,cb,by):
    barbaforma(p,cx,hy,L,A,cb,by,20,25,True,5)
    for s in(-1,1): tranca(p,cx+s*11,hy+A+12,hy+A+34,cb); q=ret(int(cx+s*11-5),int(hy+A+31),10,4); mat(p,q,bisel(q,2),'ferro',base=3.6)
def ursel_f(p,cx,hy,L,A,cb,fio): m=cam(lambda c:(c.move_to(cx-6,hy-A+7),c.curve_to(cx-15,hy-A-20,cx+13,hy-A-24,cx+8,hy-A+7),c.fill())); mat(p,m,bisel(m,5)+np.sin((xx-cx)*1.1)*1.0,cb,base=3.2); por(p,g(cx-13,hy-20,5,4)*(p[...,3]>0),hx('fff0dc'),.5)
def ursel_e(p,cx,hy,L,A,cb,pl): argola(p,cx-L-1,hy+9,3.6)
def bento_f(p,cx,hy,L,A,cb,fio):
    for s in(-1,1): m=cam(lambda c:(c.move_to(cx+s*(L-1),hy+4),c.curve_to(cx+s*(L+7),hy-2,cx+s*(L+7),hy-20,cx+s*13,hy-26),c.curve_to(cx+s*17,hy-18,cx+s*(L-3),hy-12,cx+s*(L-1),hy+4),c.fill())); mat(p,m,bisel(m,4)+fio(1.4),cb,base=2.8)
    m=cam(lambda c:(c.move_to(cx-L,hy-14),c.curve_to(cx-12,hy-22,cx+12,hy-22,cx+L,hy-14),c.curve_to(cx+14,hy-26,cx-14,hy-26,cx-L,hy-14),c.fill())); mat(p,m,bisel(m,3)+np.sin(xx*1.4)*.7,cb,base=2.9); por(p,g(cx-6,hy-27,7,3)*(p[...,3]>0),hx('fff6e4'),.7)
def bento_g(p,cx,hy):
    m=cam(lambda c:(c.move_to(cx-34,hy+36),c.curve_to(cx-18,hy+20,cx+18,hy+20,cx+34,hy+36),c.curve_to(cx+20,hy+56,cx-20,hy+56,cx-34,hy+36),c.fill())); mat(p,m,bisel(m,8)+ruido(7,2,3)*2,PANO['habito'],base=2.9); q=disco(cx,hy+31,12,6); ch(p,q,'1c100c',.7)
def bento_e(p,cx,hy,L,A,cb,pl): risco(p,[(cx-13,hy+44),(cx-6,hy+62),(cx+6,hy+62),(cx+13,hy+44)],1.4,'c9a878'); m=ret(int(cx-1.5),int(hy+57),4,12)|ret(int(cx-5),int(hy+60),11,4); mat(p,m,bisel(m,2),'carvalho',base=3.6)
def xica_f(p,cx,hy,L,A,cb,fio): m=cam(lambda c:(c.move_to(cx-L-1,hy+2),c.curve_to(cx-L,hy-A-8,cx+L,hy-A-8,cx+L+1,hy+2),c.curve_to(cx+L-3,hy-10,cx+12,hy-20,cx+8,hy-22),c.curve_to(cx,hy-8,cx-14,hy-9,cx-L-1,hy+2),c.fill())); mat(p,m,bisel(m,5)+fio(1.),cb,base=2.8); capuz(p,cx,hy,'roxo',23,31)
def xica_e(p,cx,hy,L,A,cb,pl):
    m=cam(lambda c:(c.set_line_width(2),c.move_to(cx-L,hy-13),c.line_to(cx+L,hy+1),c.stroke())); ch(p,m,'120c14'); m=cam(lambda c:(c.move_to(cx+3,hy-4),c.curve_to(cx+8,hy-7,cx+15,hy-5,cx+17,hy-1),c.curve_to(cx+16,hy+8,cx+6,hy+9,cx+3,hy-4),c.fill())); mat(p,m,bisel(m,4),PANO['lacreneg'],base=1.9)
    q=cam(lambda c:(c.save(),c.translate(cx-19,hy+50),c.rotate(-.35),c.scale(1,1.2),c.arc(0,0,11,0,7),c.restore(),c.fill())); mat(p,q,bisel(q,6),PANO['linho'],base=3.7); [ch(p,disco(cx-22+i*8,hy+47-i*2.6,2.6,1.7),'1a0f16') for i in(0,1)]; risco(p,[(cx-23,hy+54),(cx-19,hy+58),(cx-15,hy+56),(cx-13,hy+50)],1.2,'8e1b1b')
GENTE=[
 dict(ela=1,s=1,pele='morena',cab='ruivo',atras='longo',roupa='ferro',gola=lambda p,cx,hy:(placaaco(p,cx,hy),gorjal(p,cx,hy),lenco(p,cx,hy,'lacre')),iris='5a7a3c',iris2='86a858',mood=dict(dentro=-2.4,fora=1.5,sorri=-1.4),abertura=.86,frente=brites_f,extra=brites_e,pestanas=1,cora=.16,orelhas=False),
 dict(s=2,pele='clara',cab='castanho',atras='capuz',pano2='tunica',roupa='tunica',iris='3f7a58',mood=dict(dentro=-1,fora=1,ergue=3,lado=1,torto=1.2),abertura=.72,olha=1.2,barba=tome_b,frente=tome_f,orelhas=False),
 dict(ela=1,s=3,pele='velha',cab='branco',atras='longo',roupa='azul',gola=golaV('linho'),iris='4a6f9a',iris2='7aa0c8',mood=dict(dentro=-1.6,fora=.6,sorri=.4),abertura=.8,velho=1,frente=inacia_f,extra=inacia_e,sobrb=2.8,larg=20,cora=.3),
 dict(s=4,pele='rosada',cab='castanho',roupa='carvalho',gola=golaV('ambar'),iris='6a5230',mood=dict(dentro=2.2,fora=.4,alto=-1.5),velho=1,barba=balt_b,extra=balt_e,sobrb=3.0,larg=21.5,cora=.35),
 dict(ela=1,s=5,pele='morena',cab='preto',roupa='vinho',gola=golaV('ouro',w=4),iris='4a2c1a',iris2='7a4a28',mood=dict(dentro=-.6,fora=1.4,ergue=3.4,lado=-1,sorri=.8,torto=2.4),abertura=.78,frente=leonor_f,extra=leonor_e,pestanas=1,larg=20,labio=pal('3a0818 6a1428 9c2038 c03448 d85a60 ee8c88 ffc4b8')),
 dict(s=6,pele='clara',cab='louro',atras='longo',roupa='lacre',gola=golaV('ouro'),iris='3a78b0',iris2='6aa8dc',mood=dict(dentro=2.4,fora=1.6,alto=-1.5,sorri=2.6,dentes=1),barba=gil_b,frente=gil_f,larg=20,orelhas=False,cora=.3),
 dict(ela=1,s=7,pele='escura',cab='preto',atras='longo',roupa='turq',gola=golaV('linho'),iris='3a2212',iris2='6e4422',mood=dict(dentro=-.4,fora=2.2,sorri=1.8,torto=.8),abertura=.9,frente=zul_f,extra=zul_e,pestanas=1,larg=20.5,labio=pal('26060e 4e141c 7c2830 a24444 c0665c dc9080 f4c4b0'),cora=.18),
 dict(s=8,pele='rosada',cab='laranja',roupa='couro',gola=golaV('carvalho',w=9),iris='4a86b8',mood=dict(dentro=3.6,fora=-1.2,sorri=-1.2),abertura=1.12,barba=ursel_b,frente=ursel_f,extra=ursel_e,larg=24,alt=27,ombros=47,sobrb=2.7,cora=.4),
 dict(s=9,pele='rosada',cab='castanho',roupa='habito',gola=bento_g,iris='5a4426',mood=dict(dentro=1.2,fora=.8,sorri=2.2,torto=1.6),ri=1,frente=bento_f,extra=bento_e,larg=23.5,bochecha=1.3,queixo=.8,cora=.5),
 dict(ela=1,s=10,pele='morena',cab='preto',atras='capuz',pano2='roxo',roupa='roxo',iris='7a5ab0',iris2='a886dc',mood=dict(dentro=-1.2,fora=1.6,ergue=1.5,lado=-1,sorri=1.,torto=2.2),abertura=.82,pala=1,frente=xica_f,extra=xica_e,pestanas=1,larg=19.5,orelhas=False)]
if __name__=='__main__':
    at=Image.new('RGBA',(960,112))
    for i,k in enumerate(GENTE): q=busto(k)[OY:OY+112,OX:OX+96]; at.paste(Image.fromarray(np.clip(np.concatenate([q[...,:3],q[...,3:4]*255],2),0,255).astype(np.uint8)),(i*96,0))
    at.save(os.path.join(RAIZ,'imagens','retratos.png'))

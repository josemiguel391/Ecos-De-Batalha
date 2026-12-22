#!/usr/bin/env python3
"""Pinta todas as peças da interface: molduras, botões, livro, vitrais, fitas, lacres, retratos emoldurados.
Três estilos: "cronica" (o livro do Gil), "vitral" (o que fica para sempre) e "salao" (a guerra).
uso: python3 ferramentas/moldes/gerar_moldes.py [nome]     (numpy, scipy, Pillow e cairocffi)"""
import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from pincel import *
os.makedirs(os.path.join(RAIZ,'imagens','ui'),exist_ok=True)
VERDE_A=['lacre','verde','azul','ametista','ambar','vinho','lacreneg','turq','couro','ferro']      # cores das fitas e dos vidros, por ordem

def quina(m,k):   # corta os cantos
    a=np.minimum(np.where(m,xx,1e9).min(),1e9); ys,xs=np.where(m); x0,x1,y0,y1=xs.min(),xs.max(),ys.min(),ys.max()
    return m&~((np.minimum(xx-x0,x1-xx)+np.minimum(yy-y0,y1-yy))<k)
# ---------- molduras que esticam: (margem + miolo que se repete + margem) ----------
def pele(p,m,est,base=0.,s=1,per=48):
    if est=='cronica': mat(p,m,rper(per,24,40+s,4)*5+rper(per,6,41+s,2)*.8,'papel',base=4.75+base,g=.9,tr=.4,cont=None,mod=-np.clip(rper(per,24,43+s,3)-.6,0,1)*5)
    elif est=='salao': mat(p,m,rper(per,4,7+s,3)*2.2+rper(per,24,8+s,3)*3,'couro',base=1.55+base,tr=.6,cont=None)
    else: mat(p,m,rper(per,6,3+s,3)*1.4+rper(per,24,5+s,3)*3,'pedraneg',base=1.4+base,tr=.55,cont=None)
def grande(est):
    p=novo(); M=28; P=48; N=2*M+P; o=20; t=ret(o,o,N,N); d=np.minimum(np.minimum(xx-o,o+N-1-xx),np.minimum(yy-o,o+N-1-yy))
    if est=='cronica':
        m=ret(o+3,o+3,N-6,N-6); m&=(d-3)>3.4*rper(P,8,61,3)**1.3; e=edt(m)
        sombra(p,m,2,4,2.5,.55); ch(p,nd.binary_dilation(m)&~m,'4a2c14'); mat(p,m,rper(P,24,40,4)*5+rper(P,6,41,2)*.8+bisel(m,2),'papel',base=4.75,g=.9,tr=.4,cont=None,mod=-np.clip(1-e/11,0,1)**1.4*2.0-np.clip(rper(P,24,43,3)-.6,0,1)*5)
        for k,c,a in((12,'8a5a2a',.9),(14,'8a5a2a',.45)): ch(p,(d==k)&ret(o+k,o+k,N-2*k,N-2*k),c,a)
        for i in(0,1):
            for j in(0,1):
                X=o+13+i*(N-27); Y=o+13+j*(N-27); sx=1-2*i; sy=1-2*j; v=cam(lambda c:(voluta(c,X,Y,math.atan2(0,sx),6.5,sx*sy,.9),voluta(c,X,Y,math.atan2(sy,0),6.5,-sx*sy,.9))); v&=ret(o+10,o+10,N-20,N-20); v&=(np.abs(xx-X)<14)&(np.abs(yy-Y)<14); mat(p,v,bisel(v,1.3),'couro',base=2.6,cont=None); q=disco(X+.5,Y+.5,4.2); mat(p,q,bisel(q,3),'ouro',base=3.6); q=disco(X+.5,Y+.5,2); mat(p,q,bisel(q,2),'rubi',base=3.8,cont=None)
    elif est=='salao':
        m=quina(ret(o+2,o+2,N-4,N-4),7); sombra(p,m,2,5,3,.7); pele(p,m,est); f=m&~quina(ret(o+10,o+10,N-20,N-20),5); mat(p,f,bisel(f,4)*1.1+rper(P,4,5,2)*1.1,'ferro',base=2.6); w=quina(ret(o+10,o+10,N-20,N-20),5)&~quina(ret(o+14,o+14,N-28,N-28),4); mat(p,w,bisel(w,2)+rper(P,3,9,2)*1.2,'carvalho',base=2.3,cont='0c0606')
        v=(d==17)&ret(o+17,o+17,N-34,N-34)&((xx+yy)%6<4); ch(p,v,'985840',.7)
        for i in(0,1):
            for j in(0,1):
                X=o+1+i*(N-3); Y=o+1+j*(N-3); sx=1-2*i; sy=1-2*j; q=cam(lambda c:(poli(c,[(X,Y),(X+25*sx,Y),(X+20*sx,Y+7*sy),(X+11*sx,Y+11*sy),(X+7*sx,Y+20*sy),(X,Y+25*sy)]),c.fill())); mat(p,q,bisel(q,3.5)*1.1+rper(P,4,5,2),'ferro',base=3.4); g=disco(X+6*sx+.5,Y+6*sy+.5,4); mat(p,g,bisel(g,4),'ouro',base=3.4)
        for k in(M+12,M+36):
            for X,Y in((o+k,o+6),(o+k,o+N-7),(o+6,o+k),(o+N-7,o+k)): g=disco(X+.5,Y+.5,1.9); mat(p,g,bisel(g,2),'ferro',base=4.2)
    else:
        m=quina(ret(o+2,o+2,N-4,N-4),6); sombra(p,m,1,5,3.5,.75); pele(p,m,est); f=m&~ret(o+11,o+11,N-22,N-22); mat(p,f,bisel(f,4)*1.15+rper(P,5,5,3)*1.4,'pedraneg',base=2.7); 
        g=ret(o+5,o+5,N-10,N-10)&~ret(o+8,o+8,N-16,N-16); c=['azul','ametista','turq','azul','vinho','ambar']
        for k in range(16):   # tira de vidrinhos na pedra
            a=((xx-o+yy-o)//6).astype(int); s_=g&(a%16==k)&((xx-o+yy-o)%6!=0); mat(p,s_,rper(P,4,k,2)*1.6,c[k%6],base=2.2+(k%3)*.4,cont=None)
        ch(p,g&((xx-o+yy-o)%6==0),'07070c'); ch(p,(ret(o+4,o+4,N-8,N-8)&~g&~ret(o+8,o+8,N-16,N-16)),'07070c'); ch(p,ret(o+11,o+11,N-22,N-22)&~ret(o+12,o+12,N-24,N-24),'c99532')
        for i in(0,1):
            for j in(0,1): X=o+7+i*(N-14); Y=o+7+j*(N-14); q=disco(X,Y,7); mat(p,q,bisel(q,3),'pedraneg',base=3); q=disco(X,Y,4.2); mat(p,q,rper(P,5,3)*1.5,'rubi' if (i+j)%2 else 'ambar',base=3.1,cont='07070c')
    guardar(p,f'{est}_grande',o-6,o-6,N+12,N+16)
def fino(est):
    p=novo(); M=7; P=32; N=2*M+P; o=20; d=np.minimum(np.minimum(xx-o,o+N-1-xx),np.minimum(yy-o,o+N-1-yy))
    if est=='cronica':
        m=ret(o+1,o+1,N-2,N-2); m&=(d-1)>2.6*rper(P,8,65,3)**1.3; e=edt(m); sombra(p,m,1,3,2,.55); ch(p,nd.binary_dilation(m)&~m,'5a3a1c'); mat(p,m,rper(P,16,50,3)*4+rper(P,5,51,2)*.7+bisel(m,2),'papel',base=4.8,g=.9,tr=.4,cont=None,mod=-np.clip(1-e/6,0,1)**1.4*1.6)
    elif est=='salao':
        m=quina(ret(o+1,o+1,N-2,N-2),4); sombra(p,m,1,3,2,.65); pele(p,m,est,.0,1,P); f=m&~ret(o+5,o+5,N-10,N-10); mat(p,f,bisel(f,2.6)*1.1+rper(P,4,5,2),'ferro',base=2.8); 
        for i in(0,1):
            for j in(0,1): g=disco(o+4.5+i*(N-9),o+4.5+j*(N-9),2.4); mat(p,g,bisel(g,2.4),'ouro',base=3.4)
    else:
        m=quina(ret(o+1,o+1,N-2,N-2),4); sombra(p,m,1,3,2,.65); pele(p,m,est,-.1,1,P); f=m&~ret(o+4,o+4,N-8,N-8); mat(p,f,bisel(f,2)*1.1+rper(P,4,5,2),'pedraneg',base=2.9); ch(p,ret(o+4,o+4,N-8,N-8)&~ret(o+5,o+5,N-10,N-10),'c99532')
    guardar(p,f'{est}_fino',o-4,o-4,N+8,N+10)
def rolo_():
    """pergaminho pendurado num rolo, para a barra de cima e para a companhia"""
    p=novo(); M=16; P=32; N=2*M+P; o=30; hh=60
    x0,x1=o+7,o+N-7; m=(xx>=x0)&(xx<x1)&(yy>=o+4)&(yy<o+hh); dx=np.minimum(xx-x0,x1-1-xx); dy=o+hh-1-yy; m&=(np.minimum(dx,dy)>2.6*rper(P,8,66,3)**1.3); e=edt(m); sombra(p,m,1,4,2.5,.6); ch(p,nd.binary_dilation(m)&~m,'5a3a1c'); mat(p,m,rper(P,16,50,3)*4+rper(P,5,51,2)*.7+bisel(m,2),'papel',base=4.8,g=.9,tr=.4,cont=None,mod=-np.clip(1-e/6,0,1)**1.4*1.6-np.clip(1-(yy-o-9)/6,0,1)*1.6)
    y=o+5; m=(xx>=x0-3)&(xx<x1+3)&(yy>=y-5)&(yy<=y+5); mat(p,m,np.sqrt(np.clip(1-((yy-y)/5.6)**2,0,1))*5.6+rper(P,4,5,2)*.5,'papel2',base=2.9,som=(1,4,2,.5),cont='3a2010')
    for X in(x0-6,x1+1): q=(xx>=X)&(xx<X+5)&(yy>=y-7)&(yy<=y+7); mat(p,q,np.sqrt(np.clip(1-((yy-y)/7.6)**2,0,1))*7,'carvalho',base=3.2)
    for X in(x0-8,x1+8): q=disco(X+.5,y+.5,3.6); mat(p,q,bisel(q,4),'ouro',base=3.5)
    guardar(p,'cronica_rolo',o-4,o-4,N+8,hh+12)
def placa(est,estado):
    p=novo(); M=8; P=24; N=2*M+P; hh=28; o=20; m=quina(ret(o+1,o+1,N-2,hh-3),3); r=rper(P,5,71,2)
    def liso(ramp,base,alt=2.6,g=1.,cont='1a0f0a'): sombra(p,m,1,2,1.3,.5); mat(p,m,bisel(m,alt)*1.1+r*1.1+rper(P,12,72,2)*2,ramp,base=base,g=g,cont=cont,tr=.45)
    def fio(k,c,a=1.): w=quina(ret(o+1+k,o+1+k,N-2-2*k,hh-3-2*k),max(1,3-k)); ch(p,w&~nd.binary_erosion(w),c,a)
    if est=='cronica':
        if estado=='normal': liso('papel',5.15,2,.9,'5a3a1c'); fio(2,'9a6a34',.8)
        elif estado=='hover': liso('papel',5.7,2,.9,'7f141a'); fio(2,'a8242a',.95)
        elif estado=='escolhido': liso('lacre',2.45,2.6,1.,'2c0509'); fio(1,'c99532'); 
        elif estado=='principal': liso('lacre',2.9,3.2,1.,'2c0509'); fio(1,'e8bd4e'); fio(3,'520a10',.7)
        else: mat(p,m,r*1.0,'papel2',base=4.2,cont='a07a4c',tr=.4,a=.55)
    elif est=='salao':
        if estado in('normal','hover'): liso('ferro',2.2 if estado=='normal' else 2.9)
        elif estado=='escolhido': liso('ouro',2.6)
        elif estado=='principal': liso('lacre',2.8); fio(1,'c99532')
        else: liso('ferro',1.2,1.6,.7)
    else:
        a=quina(ret(o+1,o+1,N-2,hh-3),3); sombra(p,a,1,2,1.5,.55); mat(p,a,bisel(a,2)+r,'pedraneg',base=2.6 if estado!='desligado' else 1.8,cont='050509'); i=quina(ret(o+4,o+4,N-8,hh-9),2)
        cor,b={'normal':('azul',1.35),'hover':('azul',2.3),'escolhido':('ambar',2.0),'principal':('rubi',2.4),'desligado':('pedraneg',1.0)}[estado]; mat(p,i,rper(P,6,75,3)*2.2,cor,base=b,cont='050509',tr=.7,mod=np.clip((o+10-yy)/10,-.5,1)*.6)
        if estado!='desligado': l=i&((((xx-o)*1.+(yy-o)*.45)%24<1.1)|(((xx-o)*1.-(yy-o)*.6)%48<1.0)); ch(p,l,'07070c',.85)
        if estado in('escolhido','principal'): fio(0,'c99532')
    guardar(p,f'{est}_placa_{estado}',o-2,o-2,N+4,hh+4)
def cartao(est,tipo):
    """caixa dentro das janelas: '' normal, sim (aceso), nao (apagado), alerta"""
    p=novo(); M=8; P=32; N=2*M+P; o=20; m=quina(ret(o,o,N,N),3); d=np.minimum(np.minimum(xx-o,o+N-1-xx),np.minimum(yy-o,o+N-1-yy))
    if est=='cronica':
        b={'':5.35,'sim':5.2,'nao':3.9,'alerta':4.6}[tipo]; mat(p,m,rper(P,16,80,3)*3.5+rper(P,5,81,2)*.6,'papel',base=b,g=.8,tr=.4,cont=None,a=.92 if tipo!='nao' else .5)
        if tipo=='sim': ch(p,m,'e8bd4e',.28)
        if tipo=='alerta': ch(p,m,'c0503a',.20)
        c={'':'9a6a34','sim':'a8700e','nao':'a68050','alerta':'8e1b1b'}[tipo]; b0=m&~nd.binary_erosion(m); ch(p,b0,c); b1=quina(ret(o+2,o+2,N-4,N-4),3); b1&=~nd.binary_erosion(b1); ch(p,b1,c,.45 if tipo!='sim' else .9)
    elif est=='salao':
        r,b={'':('couro',.9),'sim':('ouro',1.5),'nao':('ferro',.9),'alerta':('lacre',1.6)}[tipo]; mat(p,m,-bisel(m,2.5)*.9+rper(P,5,82,3)*1.6,r,base=b,tr=.5,cont='080304'); 
        if tipo in('sim','alerta'): b1=quina(ret(o+2,o+2,N-4,N-4),3); ch(p,b1&~nd.binary_erosion(b1),'e8bd4e' if tipo=='sim' else 'cb3f3a',.8)
    else:
        r,b={'':('pedraneg',.75),'sim':('ambar',1.05),'nao':('pedraneg',.35),'alerta':('rubi',1.0)}[tipo]; mat(p,m,-bisel(m,2.5)*.8+rper(P,6,83,3)*1.5,r,base=b,tr=.5,cont='050509'); b1=quina(ret(o+1,o+1,N-2,N-2),3); ch(p,b1&~nd.binary_erosion(b1),{'':'4a5070','sim':'f8b43c','nao':'2c3048','alerta':'e8564e'}[tipo],.75)
    guardar(p,f'{est}_cartao_{tipo or "normal"}',o-1,o-1,N+2,N+2)
# ---------- fitas, vidros e lacres ----------
def fitas():
    at=Image.new('RGBA',(336,len(VERDE_A)*56))
    for i,c in enumerate(VERDE_A):
        for a in(0,1):
            p=novo(); w=78 if a else 70; m=cam(lambda k:(poli(k,[(10,10),(10+w,10),(10+w-7,22),(10+w,34),(10,34)]),k.fill())); mat(p,m,np.sin(xx*.36+i)*.8+np.sin(xx*.11)*1.6+bisel(m,2),c,base=3.0 if a else 2.2,som=(1,3,1.6,.5)); ch(p,m&((yy==12)|(yy==31)),R[c][5],.75 if a else .5); ch(p,m&((yy==13)|(yy==32)),R[c][0],.5)
            im=guardar(p,'_t',10,8,84,28); at.paste(im,(a*168,i*56))
    at.save(os.path.join(RAIZ,'imagens','ui','fitas.png')); os.remove(os.path.join(RAIZ,'imagens','ui','_t.png'))
def panos(p,m,seed,cores,n=26,brilho=0.,foco=None,forte=1.,lin=1.7):
    g=np.random.default_rng(seed); ys,xs=np.where(m); k=g.choice(len(ys),n); Q=np.stack([xs[k],ys[k]],1).astype(float); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1; X=xx[y0:y1,x0:x1]; Y=yy[y0:y1,x0:x1]; mm=m[y0:y1,x0:x1]
    for _ in range(3):
        w=((X[...,None]-Q[:,0])**2+(Y[...,None]-Q[:,1])**2).argmin(2)
        for i in range(n):
            q=mm&(w==i)
            if q.any(): Q[i]=X[q].mean(),Y[q].mean()
    d=np.sqrt((X[...,None]-Q[:,0])**2+(Y[...,None]-Q[:,1])**2); so=np.sort(d,2); w=np.full((H,W),-1); w[y0:y1,x0:x1]=d.argmin(2); c_=np.zeros((H,W),bool); c_[y0:y1,x0:x1]=(so[...,1]-so[...,0])<lin
    fx,fy=foco or (xs.mean(),ys.mean()); R0=max(np.ptp(xs),np.ptp(ys))/2+1; luz=1-np.hypot(xx-fx,yy-fy)/R0/1.25; tx=ruido(5,seed,3)
    for i in range(n): q=m&(w==i)&~c_; mat(p,q,tx*2.2,cores[g.integers(len(cores))],base=2.0+g.random()*.9+brilho,mod=luz*1.9*forte,cont=None,tr=.8)
    ch(p,m&c_,'0b0a12')
def pedra(p,m,b=1.9,r=4,som=(1,3,2,.6),seed=5): mat(p,m,bisel(m,r)*1.1+ruido(6,seed,3)*1.5+ruido(30,seed+1,3)*2.5,'pedraneg',base=b,som=som,cont='050509')
def vidros():
    """placa de pedra com um vidro redondo: separadores do vitral (mesmo tamanho das fitas)"""
    at=Image.new('RGBA',(336,len(VERDE_A)*56))
    for i,c in enumerate(VERDE_A):
        for a in(0,1):
            p=novo(); w=78 if a else 70; m=quina(ret(10,10,w,24),4); pedra(p,m,2.7 if a else 1.9,3); 
            if a: b=quina(ret(11,11,w-2,22),4); ch(p,b&~nd.binary_erosion(b),'c99532')
            q=disco(23,22,11.5); pedra(p,q,3 if a else 2.3,2.5,None); q=disco(23,22,9); c2={'lacre':'rubi','lacreneg':'ametista','couro':'vinho','ferro':'turq'}.get(c,c); panos(p,q,90+i,[c2],7,.7 if a else -.7,forte=.7)
            im=guardar(p,'_t',10,8,84,28); at.paste(im,(a*168,i*56))
    at.save(os.path.join(RAIZ,'imagens','ui','vidros.png')); os.remove(os.path.join(RAIZ,'imagens','ui','_t.png'))
def lacres():
    """selos sem desenho (o ícone é posto pelo jogo): linhas = cor, colunas = tamanho 24, 18, 14 (raio)"""
    cs=['lacre','lacreneg','ouro','azul','verde']; at=Image.new('RGBA',(112*3,112*len(cs)))
    for i,c in enumerate(cs):
        for j,r in enumerate((22,16,12)):
            p=novo(); x=y=40; a=np.arctan2(yy-y,xx-x); rr=np.hypot(xx-x,yy-y); g=np.random.default_rng(i*3+j); b=r*(1+.06*np.sin(a*3+g.random()*6)+.05*np.sin(a*5+g.random()*6)+.03*np.sin(a*8+g.random()*6)); m=rr<b; mat(p,m,bisel(m,r*.32)*1.1-np.where(rr<r*.72,1.6,0)+ruido(6,i)*1.1,c,g=1.05,base=2.9,som=(1,3,1.6,.5)); im=guardar(p,'_t',x-28,y-28,56,56); at.paste(im,(j*112,i*112))
    at.save(os.path.join(RAIZ,'imagens','ui','lacres.png')); os.remove(os.path.join(RAIZ,'imagens','ui','_t.png'))
def iniciais():
    t=38; at=Image.new('RGBA',(13*(t+4)*2,4*(t+4)*2)); cs=['azul','lacre']; L='ABCDEFGHIJKLMNOPQRSTUVWXYZ'
    for k in range(52):
        p=novo(); capital(p,L[k%26],20,20,t,cs[k//26]); im=guardar(p,'_t',19,19,t+4,t+4); at.paste(im,(k%13*(t+4)*2,k//13*(t+4)*2))
    at.save(os.path.join(RAIZ,'imagens','ui','iniciais.png')); os.remove(os.path.join(RAIZ,'imagens','ui','_t.png'))
# ---------- as janelas grandes ----------
LW,LH=618,386     # tamanho do livro; as fitas saem para a direita
def capa(p):
    m=ret(6,4,LW-6,LH-14); mat(p,m,bisel(m,6)+ruido(5,1,3)*1.6,'couro',base=2.5,som=(3,6,5,.7)); fr=ret(9,7,LW-12,LH-20)&~ret(11,9,LW-16,LH-24); mat(p,fr,bisel(fr,1),'ouro',base=2.6,cont=None)
    for i in range(4): k=ret(17-i,11+i,LW-28+2*i,LH-28-i); ch(p,k,['8a6a42','c9ab78','9c7b4e','d8bd8c'][i])
    return ret(14,15,LW-22,LH-37)
def cantos(p):
    for i in(0,1):
        for j in(0,1):
            X=6+i*(LW-6); Y=4+j*(LH-14); sx=1-2*i; sy=1-2*j; q=cam(lambda c:(poli(c,[(X-3*sx,Y-3*sy),(X+40*sx,Y-3*sy),(X+34*sx,Y+8*sy),(X+19*sx,Y+11*sy),(X+11*sx,Y+19*sy),(X+8*sx,Y+34*sy),(X-3*sx,Y+40*sy)]),c.fill())); v=cam(lambda c:(voluta(c,X+6*sx,Y+6*sy,math.atan2(0,sx),17,sx*sy,1.3),voluta(c,X+6*sx,Y+6*sy,math.atan2(sy,0),17,-sx*sy,1.3)))&q
            mat(p,q,bisel(q,3)+v*2.0,'ouro',base=3.0,som=(1,2,2,.5)); g=disco(X+6*sx,Y+6*sy,4.4); mat(p,g,bisel(g,4),'rubi',base=3.6)
def vinha(p,x,y0,y1,seed=0):
    v=cam(lambda c:ramo(c,x,y0,x,y1,12,1.2,2.2,18)); mat(p,v,bisel(v,1.4),'verde',base=3.0,cont='3a2416')
    for k in range(int((y1-y0)/33)): q=disco(x+(-1)**k*5,y0+12+k*33,2.6); mat(p,q,bisel(q,2),'rubi' if k%2 else 'ouro',base=3.6)
def caracol(p,x,y):
    corpo=cam(lambda c:(c.new_path(),c.move_to(x-28,y+14),c.curve_to(x-10,y+6,x+14,y+8,x+22,y+2),c.curve_to(x+26,y-4,x+27,y-10,x+31,y-12),c.curve_to(x+38,y-12,x+38,y-4,x+34,y+4),c.curve_to(x+30,y+14,x+20,y+14,x-28,y+14),c.close_path(),c.fill())); mat(p,corpo,bisel(corpo,4),'osso',base=3.1,cont='2b1712')
    a=cam(lambda c:[c.set_line_width(1.2)]+[(c.move_to(x+33,y-11),c.line_to(x+31+k,y-21),c.stroke(),c.arc(x+31+k,y-21,1.4,0,7),c.fill()) for k in(0,9)]); ch(p,a,'2b1712')
    s=disco(x+2,y-4,14); d=np.hypot(xx-x-2,yy-y+4); an=np.arctan2(yy-y+4,xx-x-2); mat(p,s,bisel(s,6)*1.2+np.sin(d*1.15-an)*1.1,'lacre',base=3.2,cont='2b1712')
    k=cam(lambda c:(poli(c,[(x-6,y-17),(x+5,y-17),(x+6,y-32),(x-5,y-32)]),c.fill(),c.arc(x+1,y-37,5,0,7),c.fill(),poli(c,[(x-1,y-18),(x+7,y-18),(x+12,y-8),(x+7,y-7)]),c.fill())); mat(p,k,bisel(k,4),'ferro',base=3.6,cont='14100f'); ch(p,ret(x+1,y-38,5,1),'14100f'); q=cam(lambda c:folha(c,x-1,y-42,-2.4,12)); mat(p,q,bisel(q,2),'lacre',base=3.4)
    l=cam(lambda c:(c.set_line_width(1.8),c.move_to(x-20,y-18),c.line_to(x+54,y-34),c.stroke())); mat(p,l,bisel(l,1),'carvalho',base=4,cont='2b1712'); f=cam(lambda c:(poli(c,[(x+40,y-32),(x+28,y-22),(x+34,y-23),(x+30,y-16),(x+45,y-31)]),c.fill())); mat(p,f,np.sin(xx*.6),'azul',base=3.4,cont='2b1712'); e=disco(x-4,y-25,6,7); mat(p,e,bisel(e,3),'azul',base=3.4,cont='14100f'); ch(p,ret(x-5,y-31,2,13)&e,'e8bd4e'); ch(p,ret(x-9,y-26,11,2)&e,'e8bd4e')
def livro():
    p=novo(); e=capa(p); meio=LW//2+3; pagina(p,e,11,0,0,meio); ch(p,ret(meio-1,15,2,LH-37),'3a2114',.75); ch(p,ret(meio-3,15,1,LH-37)|ret(meio+1,15,1,LH-37),'6b4524',.5); cantos(p); vinha(p,26,50,LH-46); guardar(p,'cronica_livro',0,0,LW+8,LH)
def folha_():
    p=novo(); e=capa(p); pagina(p,e,23,0,0,-400); cantos(p); vinha(p,26,50,LH-46); vinha(p,LW-21,50,LH-46); guardar(p,'cronica_folha',0,0,LW+8,LH)
def bicho(): p=novo(); caracol(p,60,70); guardar(p,'caracol',28,8,90,80)
def muralha():
    p=novo(); m=ret(6,4,LW-6,LH-14); par=np.where((yy//24)%2==0,(xx%48<1.3),((xx+24)%48<1.3))|(yy%24<1.3); mat(p,m,bisel(m,5)+ruido(6,3,3)*1.3+ruido(50,5,3)*4-np.where(par,1.2,0),'pedraneg',base=1.1,som=(0,6,6,.75),tr=.5)
    f=m&~ret(20,18,LW-34,LH-42); pedra(p,f,2.5,5,None)
    g=ret(10,8,LW-14,LH-22)&~ret(16,14,LW-26,LH-34); cs=['azul','ametista','turq','azul','rubi','ambar','verde','azul','vinho','ambar']; a=((xx+yy)//13).astype(int)
    for k in range(10): s=g&(a%10==k)&((xx+yy)%13>=1.2); mat(p,s,ruido(5,k,3)*2,cs[k],base=2.35,cont=None,tr=.8,mod=(ruido(90,9,2)-.5)*3)
    ch(p,g&((xx+yy)%13<1.2),'07070c'); w=(ret(9,7,LW-12,LH-20)&~ret(10,8,LW-14,LH-22))|(ret(16,14,LW-26,LH-34)&~ret(17,15,LW-28,LH-36)); ch(p,w,'07070c'); ch(p,ret(20,18,LW-34,LH-42)&~ret(21,19,LW-36,LH-44),'c99532')
    for i in(0,1):
        for j in(0,1): X=13+i*(LW-19); Y=11+j*(LH-27); q=disco(X,Y,13); pedra(p,q,2.8,4); q=disco(X,Y,9.5); panos(p,q,20+i+2*j,['ambar','rubi'],9,.5)
    for k,(co,X) in enumerate([('4a80d8',90),('966ede',250),('f8b43c',420),('c02a3e',540)]):   # luz colorida a cair na parede
        z=cam(lambda c:(poli(c,[(X-26,19),(X+20,19),(X+90,LH-26),(X-10,LH-26)]),c.fill())).astype(np.float32); por(p,nd.gaussian_filter(z,9)*(.75+.25*(B>0))*np.clip(1-(yy-19)/330,0,1)*ret(21,19,LW-36,LH-44),hx(co),.10)
    guardar(p,'vitral_muralha',0,0,LW+8,LH)
# ---------- retratos, cenas e vitrais ----------
def aros():
    """aro redondo dos companheiros (normal e escolhido) e o quadro grande de folha de ouro"""
    at=Image.new('RGBA',(208,104))
    for a in(0,1): p=novo(); q=disco(40,40,23)&~disco(40,40,18); mat(p,q,bisel(q,2.5)*1.2,'ouro' if a else 'couro',base=3.7 if a else 3.1,som=(1,3,1.5,.45)); p[disco(40,40,17.4)]=0; at.paste(guardar(p,'_t',14,14,52,52),(a*104,0))
    at.save(os.path.join(RAIZ,'imagens','ui','aros.png')); os.remove(os.path.join(RAIZ,'imagens','ui','_t.png'))
    p=novo(); x=y=20; w,h=96,112; moldura_ouro(p,x,y,w,h,7); c=ret(x,y,w,h); lo=((xx-x+yy-y)%12<1)|((xx-x-(yy-y))%12==0); mat(p,c,np.where(lo,0,1.)+ruido(20,5)*3,'ouro',base=3.6,cont=None,g=.8); hl=np.hypot(xx-(x+47.5),yy-(y+44)); mat(p,(hl<=36)&c,ruido(12,8)*2,'vinho',base=1.9,cont=None); an=(hl<39)&(hl>36)&c; mat(p,an,bisel(an,1.5),'ouro',base=4.5,cont='5a3208'); guardar(p,'quadro',x-10,y-10,w+20,h+22)
    p=novo(); w,h=250,78; moldura_ouro(p,x,y,w,h,7,campo='lacre'); p[ret(x,y,w,h)]=0; guardar(p,'moldura_cena',x-10,y-10,w+20,h+22)
def ogiva(p,x,y,w,h,e=7): a=cam(lambda c:(arco(c,x-e,y-e*1.4,w+2*e,h+e*2.4),c.fill())); b=cam(lambda c:(arco(c,x,y,w,h),c.fill())); pedra(p,a&~b,2.6,e*.7); i=cam(lambda c:(arco(c,x-1,y-1.4,w+2,h+2.4),c.fill()))&~b; ch(p,i,'c99532'); return b
def janelas():
    """vitrais altos para as grandes notícias, com uma figura ao meio"""
    for nome,cs,cf,ic,ci_ in [('dragao',['rubi','vinho','lacre','ambar'],['ambar','rubi'],'dragon-head','lacreneg'),('vitoria',['azul','turq','azul','verde'],['ambar','ouro'],'laurels','ouro'),('sucessao',['azul','ametista','azul'],['ambar','ametista'],'crown','ouro'),('fim',['pedraneg','azul','ametista'],['azul','pedraneg'],'tombstone','pedra'),('coracao',['vinho','rubi','ametista'],['ambar','rubi'],'hearts','rubi'),('livro',['azul','turq','ametista'],['ambar','turq'],'open-book','osso')]:
        p=novo(); x,y,w,h=30,24,132,190; b=ogiva(p,x,y,w,h); s=nd.gaussian_filter(b.astype(np.float32),12); panos(p,b,len(nome)*3,cs,44,.15,(x+w/2,y+92)); cx,cy=x+w/2,y+94; a=disco(cx,cy,48); panos(p,a,len(nome),cf,22,.6,(cx,cy)); o=disco(cx,cy,50)&~disco(cx,cy,47); mat(p,o,bisel(o,1.5),'ouro',base=3.6,cont='0b0a12')
        k=icone(ic,cx-34,cy-34,68); ch(p,nd.binary_dilation(k,iterations=2),'0b0a12'); mat(p,k,bisel(k,4)*1.1+ruido(6,3)*1.4,ci_,base=2.9,cont=None); f=b&(yy>=y+h-22); panos(p,f,5,[cs[0],cs[1]],14,.2); ch(p,b&(np.abs(yy-(y+h-22))<1.2),'c99532'); guardar(p,'vitral_'+nome,x-14,y-18,w+28,h+34)
def glorias():
    """as quatro janelas da glória, que se acendem conforme te aproximas de ganhar"""
    for nome,cs,cf,ic,ci_ in [('conquista',['rubi','vinho','lacre'],['ambar','rubi'],'castle','pedra'),('comercio',['turq','azul','turq'],['ambar','turq'],'trade','carvalho'),('cultura',['ametista','azul','vinho'],['ambar','ametista'],'lyre','ouro'),('doge',['azul','verde','turq'],['ambar','verde'],'crown','ouro')]:
        p=novo(); x,y,w,h=30,24,106,158; b=ogiva(p,x,y,w,h,6); panos(p,b,len(nome)*5+3,cs,34,.15,(x+w/2,y+78)); cx,cy=x+w/2,y+80; a=disco(cx,cy,38); panos(p,a,len(nome)+2,cf,17,.6,(cx,cy)); o=disco(cx,cy,40)&~disco(cx,cy,37); mat(p,o,bisel(o,1.5),'ouro',base=3.6,cont='0b0a12')
        k=icone(ic,cx-27,cy-27,54); ch(p,nd.binary_dilation(k,iterations=2),'0b0a12'); mat(p,k,bisel(k,4)*1.1+ruido(6,3)*1.4,ci_,base=2.9,cont=None); f=b&(yy>=y+h-18); panos(p,f,5,[cs[0],cs[1]],11,.2); ch(p,b&(np.abs(yy-(y+h-18))<1.2),'c99532'); guardar(p,'vitral_'+nome,x-12,y-14,w+24,h+28)
def estatuas():
    for nome,cav in(('cavaleiro',False),('morte',True)):
        p=novo(); estatua(p,70,330,True,cav); guardar(p,'estatua_'+nome,16,26,110,312)
        if not cav: continue
def estatua(p,cx,base,esq=True,caveira=False):
    s=1; X=lambda v:cx+s*v; y0=base; tx=ruido(5,3,3)*1.6+ruido(16,9,3)*3
    def peca(f,r,b=3.,g=1.): m=cam(f); mat(p,m,bisel(m,r)*1.15+tx,'pedra',base=b,g=g,cont='0c0b12')
    peca(lambda c:(c.rectangle(cx-44,y0-26,88,30),c.fill()),4,2.7); peca(lambda c:(c.rectangle(cx-38,y0-36,76,12),c.fill()),4,3.1)
    peca(lambda c:(poli(c,[(X(-36),y0-36),(X(36),y0-36),(X(30),y0-150),(X(34),y0-218),(X(20),y0-244),(X(-20),y0-244),(X(-34),y0-218),(X(-31),y0-150)]),c.fill()),9,2.3)
    for k,a in((-26,-28),(-16,-20),(18,16),(28,25)): peca(lambda c:(poli(c,[(X(k-4),y0-37),(X(k+5),y0-37),(X(a+3),y0-190),(X(a-1),y0-190)]),c.fill()),4,2.6)
    for k in(-1,1): peca(lambda c:(poli(c,[(X(k*8-8),y0-37),(X(k*8+7),y0-37),(X(k*7+6),y0-100),(X(k*7-6),y0-100)]),c.fill()),6,3.0)
    peca(lambda c:(poli(c,[(X(-21),y0-84),(X(-9),y0-78),(X(0),y0-86),(X(9),y0-78),(X(21),y0-84),(X(16),y0-150),(X(-16),y0-150)]),c.fill()),7,3.0)
    peca(lambda c:(poli(c,[(X(-19),y0-146),(X(19),y0-146),(X(23),y0-214),(X(-23),y0-214)]),c.fill()),10,3.1)
    if caveira:
        for i in range(5):
            for k in(-1,1): peca(lambda c:(c.set_line_width(3.4),c.move_to(X(k*2),y0-204+i*10),c.curve_to(X(k*12),y0-210+i*10,X(k*18),y0-202+i*10,X(k*15),y0-193+i*10),c.stroke()),2,3.6)
    else:   # peitoral com uma cruz
        peca(lambda c:(c.rectangle(cx-2.5,y0-208,5,52),c.fill(),c.rectangle(cx-12,y0-196,24,5),c.fill()),2,3.6)
    peca(lambda c:(c.rectangle(cx-18,y0-150,36,7),c.fill()),3,3.4)
    for k in(-1,1):
        peca(lambda c:(c.set_line_width(12 if not caveira else 7),c.move_to(X(k*26),y0-208),c.line_to(X(k*27),y0-172),c.line_to(X(k*6),y0-156),c.stroke()),6,3.0); peca(lambda c:(c.save(),c.translate(X(k*25),y0-214),c.scale(1,.8),c.arc(0,0,13,0,7),c.restore(),c.fill()),8,3.2)
    peca(lambda c:(poli(c,[(cx-4,y0-160),(cx+4,y0-160),(cx+3.4,y0-52),(cx,y0-40),(cx-3.4,y0-52)]),c.fill()),2.6,3.7); peca(lambda c:(c.rectangle(cx-15,y0-166,30,5),c.fill()),2.4,3.5); peca(lambda c:(c.rectangle(cx-3,y0-184,6,20),c.fill()),3,3.3); peca(lambda c:(c.arc(cx,y0-188,5,0,7),c.fill()),4,3.6)
    for k in(-3,4): peca(lambda c:(c.arc(cx+k,y0-172+k,6,0,7),c.fill()),4,3.2)
    if caveira:
        peca(lambda c:(poli(c,[(cx-22,y0-222),(cx+22,y0-222),(cx+20,y0-262),(cx+10,y0-280),(cx,y0-286),(cx-10,y0-280),(cx-20,y0-262)]),c.fill()),8,2.6); peca(lambda c:(c.arc(cx,y0-254,14,0,7),c.fill(),c.rectangle(cx-8,y0-246,16,17),c.fill()),7,3.7)
        for k in(-1,1): ch(p,disco(cx+k*6,y0-252,4,4.6),'08070c'); q=disco(cx+k*6,y0-252,1.3); ch(p,q,'cb3f3a')
        ch(p,disco(cx,y0-244,1.8,2.6),'08070c'); [ch(p,ret(cx-7+i*3,y0-237,1,6),'15141b') for i in range(5)]
    else:
        peca(lambda c:(poli(c,[(cx-24,y0-218),(cx+24,y0-218),(cx+17,y0-232),(cx-17,y0-232)]),c.fill()),5,2.8); peca(lambda c:(poli(c,[(cx-15,y0-228),(cx+15,y0-228),(cx+16,y0-262),(cx+9,y0-276),(cx-9,y0-276),(cx-16,y0-262)]),c.fill()),9,3.3); ch(p,ret(cx-13,y0-257,26,3),'08070c'); m=ret(cx-1.5,y0-276,3,48); mat(p,m,bisel(m,1.5),'pedra',base=4.0,cont=None); [ch(p,ret(cx+k,y0-244+j*4,1,2),'08070c') for k in(-8,-5,5,8) for j in range(3)]
        for k in(-1,1): peca(lambda c:(c.set_line_width(5),c.move_to(X(k*14),y0-268),c.curve_to(X(k*26),y0-272,X(k*30),y0-284,X(k*27),y0-298),c.stroke()),3,3.3)
def relogio():
    p=novo(); x=y=40; q=disco(x,y,27)&~disco(x,y,20.4); mat(p,q,bisel(q,3.2)*1.1,'ouro',base=3.2,som=(1,4,2.5,.55)); p[disco(x,y,20)]=0
    for a in range(12): t=a*math.pi/6; ch(p,disco(x+math.cos(t)*23.8,y+math.sin(t)*23.8,1.3),'3a1f0c')
    guardar(p,'relogio',x-32,y-32,64,64)
    p=novo(); s=disco(30,30,7); r=cam(lambda c:[(poli(c,[(30+math.cos(a+.25)*7,30+math.sin(a+.25)*7),(30+math.cos(a)*13,30+math.sin(a)*13),(30+math.cos(a-.25)*7,30+math.sin(a-.25)*7)]),c.fill()) for a in np.arange(0,6.28,.785)]); mat(p,r|s,bisel(r|s,4),'ambar',base=4.2,cont='3a1f0c'); l=disco(70,30,8)&~disco(74.5,27.5,7); mat(p,l,bisel(l,3),'osso',base=4.3,cont='101830'); guardar(p,'astros',14,14,74,32)
def tinta():
    """o mundo desenhado a tinta, para o mapa pequeno e para a vista do mundo inteiro"""
    global W,H
    v=Image.open(os.path.join(RAIZ,'imagens','vista.png')).convert('RGB'); w,h=720,540; a=np.array(v.resize((w,h),Image.LANCZOS),float); b=a[...,2]-a[...,0]; g=a.mean(2); r=a[...,0]-a[...,1]
    mar=(nd.gaussian_filter(b,.8)>16)&(a[...,2]>70)&(nd.gaussian_filter(a[...,0],.8)<118); mar=nd.binary_opening(mar,iterations=1); terra=~mar; Y,X=np.mgrid[0:h,0:w]; rn=np.random.default_rng(3)
    def n(e,s): q=np.random.default_rng(s).random((int(h/e)+3,int(w/e)+3)); return nd.zoom(q,(h/(q.shape[0]-1),w/(q.shape[1]-1)),order=3)[:h,:w]
    P=np.stack(R['papel']); B2=np.tile(BAY,(h//4+1,w//4+1))[:h,:w]; t=4.7+(n(60,1)-.5)*1.6+(n(14,2)-.5)*.9; d=np.minimum(np.minimum(X,w-1-X),np.minimum(Y,h-1-Y)); t-=np.clip(1-d/26,0,1)**1.5*2.2; t-=np.where(mar,.45,0); im=P[np.clip(np.floor(t+B2*.45+.5),0,6).astype(int)]
    def tin(m,c,k): im[m]=im[m]*(1-k)+hx(c)*k
    e=nd.distance_transform_edt(mar)
    for k,al in((3,.75),(6,.55),(10,.4),(15,.25)): tin(mar&(np.abs(e-k)<.6)&(B2>-.3),'4f7480',al)
    tin(mar&(e>20)&((Y%9)<1)&(np.sin(X*.35+Y)>.55)&(n(40,6)>.5),'5f8088',.5)
    verde=terra&(a[...,1]>a[...,0]+6); seco=terra&(r>14); frio=terra&(g>165)&(np.abs(r)<18); queim=terra&(g<82)&(np.abs(r)<16)
    f=lambda m:nd.gaussian_filter(m.astype(float),2.5)
    for m,c,k in((verde,'8f9a58',.42),(seco,'cf8f4a',.34),(frio,'f6f2e4',.65),(queim,'5a4640',.6)):
        q=f(m); im[:]=im*(1-(q*k*terra)[...,None])+hx(c)*(q*k*terra)[...,None]
    som=nd.gaussian_filter(g,1)-nd.gaussian_filter(g,5); tin(terra&(som<-6),'6b4524',.5); tin(terra&(som>9),'fbf1d6',.35)
    # montes e árvores desenhados à pena
    gr=np.hypot(*np.gradient(nd.gaussian_filter(g,1.4))); ocup=np.zeros((h,w),bool)
    def pena(px,py,pts,c='4a2c18'):
        for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
            for u in np.linspace(0,1,int(max(abs(x1-x0),abs(y1-y0)))*2+2): i,j=int(round(py+y0+(y1-y0)*u)),int(round(px+x0+(x1-x0)*u)); 0<=i<h and 0<=j<w and im.__setitem__((i,j),hx(c))
    f_v=nd.gaussian_filter(verde.astype(float),3)
    c=[(gr[y,x],x,y) for y in range(8,h-8,5) for x in range(8,w-8,6) if terra[y,x] and nd.distance_transform_edt is not None and terra[y-5:y+4,x-5:x+6].all()]; c.sort(reverse=True); nm=0
    for v_,x,y in c:
        if nm>190 or v_<7: break
        if ocup[y-6:y+7,x-9:x+10].any(): continue
        ocup[y-4:y+5,x-6:x+7]=1; nm+=1; s=4+nm%3; [im.__setitem__((slice(y-s+k,y-s+k+1),slice(x-k,x)),hx('efd9a8')) for k in range(1,s)]; [im.__setitem__((slice(y-s+k,y-s+k+1),slice(x+1,x+k)),hx('b98d54')) for k in range(1,s)]; pena(x,y,[(-s,0),(0,-s),(s,0)]); pena(x,y,[(1,-s+2),(2,-1)],'7a5230')
    for _ in range(5200):
        x,y=rn.integers(6,w-6),rn.integers(6,h-6)
        if f_v[y,x]>.75 and not ocup[y-2:y+3,x-2:x+3].any(): ocup[y-1:y+3,x-2:x+3]=1; im[y-1,x-1:x+2]=hx('6b7a40'); im[y-2,x]=hx('6b7a40'); im[y,x]=hx('4a2c18')
    cst=nd.binary_dilation(terra)&mar; tin(cst,'3a2110',1)
    Image.fromarray(np.clip(im,0,255).astype(np.uint8)).resize((w*2,h*2),Image.NEAREST).save(os.path.join(RAIZ,'imagens','ui','mapa_tinta.png')); m=Image.fromarray(np.clip(im,0,255).astype(np.uint8)).resize((288,216),Image.LANCZOS); q=np.array(m,float); t=np.array(Image.fromarray((cst*255).astype(np.uint8)).resize((288,216),Image.BOX),float)/255; q=q*(1-np.clip(t*1.6,0,.85)[...,None])+hx('3a2110')*np.clip(t*1.6,0,.85)[...,None]; Image.fromarray(q.astype(np.uint8)).save(os.path.join(RAIZ,'imagens','ui','mapa_tinta_p.png'))
def tudo():
    for e in('cronica','vitral','salao'):
        grande(e); fino(e); [placa(e,s) for s in('normal','hover','escolhido','desligado','principal')]; [cartao(e,s) for s in('','sim','nao','alerta')]
    rolo_(); fitas(); vidros(); lacres(); iniciais(); livro(); folha_(); bicho(); muralha(); aros(); janelas(); glorias(); estatuas(); relogio(); tinta()
if __name__=='__main__':
    if len(sys.argv)>1: [eval(a if '(' in a else a+'()') for a in sys.argv[1:]]
    else: tudo()

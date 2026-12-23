#!/usr/bin/env python3
"""Os veteranos: 16 caras todas com a mesma medida, e por cima, em folhas à parte, armaduras, elmos, feridas e lama.
O jogo sobrepõe-nas (scripts/jogo/rosto.gd). Saída: imagens/veteranos.png, células de 96 x 112, 8 por linha."""
from rua import *
from rua import OX, OY, CX
HY=OY+47; L_,A_=21,27
def solto(f=0.): return lambda p,cx,hy,L,A,cb,fio: topo(p,cx,hy,L,A,cb,fio(1.2,.16),4+f,-6)
def rapado(p,cx,hy,L,A,cb,fio): m=cam(lambda c:(c.move_to(cx-L-1,hy-4),c.curve_to(cx-L-2,hy-A-9,cx+L+2,hy-A-9,cx+L+1,hy-4),c.curve_to(cx+L-3,hy-15,cx+9,hy-A+9,cx,hy-A+9),c.curve_to(cx-9,hy-A+9,cx-L+3,hy-15,cx-L-1,hy-4),c.fill())); mat(p,m,bisel(m,5)+ruido(3,5,2)*2,cb,base=2.5)
def coque(p,cx,hy,L,A,cb,fio): m=disco(cx+4,hy-A-10,10,8); mat(p,m,bisel(m,6)+fio(),cb,base=2.7); topo(p,cx,hy,L,A,cb,fio(1.,.1),0,5)
def duastr(p,cx,hy,L,A,cb,fio): topo(p,cx,hy,L,A,cb,fio(),6,0); tranca(p,cx-26,hy+12,hy+52,cb); tranca(p,cx+26,hy+12,hy+52,cb,2)
def franja(p,cx,hy,L,A,cb,fio): m=cam(lambda c:(c.move_to(cx-L-3,hy+8),c.curve_to(cx-L-7,hy-A-14,cx+L+7,hy-A-14,cx+L+3,hy+8),c.curve_to(cx+L-1,hy-3,cx+L-2,hy-10,cx+L-5,hy-10),c.line_to(cx-L+5,hy-11),c.curve_to(cx-L+2,hy-10,cx-L+1,hy-3,cx-L-3,hy+8),c.fill())); mat(p,m,bisel(m,6)+fio(1.4,.05),cb,base=2.9)
bg=lambda g_=1.:(lambda *a:bigode(*a,g_=g_)); cu=lambda *a:curta(*a)
M=lambda **k:k
C=[dict(pele='clara',cab='castanho',frente=solto(),barba=cu,iris='4a86b8',mood=M(dentro=1.2,fora=.4)),
 dict(pele='morena',cab='preto',frente=rapado,barba=bg(1.1),iris='4a2c1a',mood=M(dentro=2.4,fora=-.4,sorri=-.8)),
 dict(ela=1,pele='rosada',cab='louro',frente=duastr,iris='4a86b8',mood=M(dentro=1.4,fora=1.4,sorri=.4),pestanas=1,cora=.4),
 dict(pele='escura',cab='preto',frente=rapado,iris='3a2212',mood=M(dentro=-.4,fora=1.4,sorri=1.8,torto=1.)),
 dict(pele='rosada',cab='ruivo',frente=solto(3),barba=cu,iris='5a7a3c',mood=M(dentro=-1.,fora=1.,sorri=2.2),cora=.6,bochecha=1.),
 dict(ela=1,pele='escura',cab='preto',frente=coque,iris='4a2c1a',mood=M(dentro=2.,fora=1.6,sorri=-.4),pestanas=1,abertura=.85),
 dict(pele='velha',cab='branco',frente=careca,barba=cu,iris='4a6f9a',velho=1,mood=M(dentro=1.6,fora=.2,sorri=-.6),abertura=.8),
 dict(pele='clara',cab='louro',frente=franja,iris='3a78b0',mood=M(dentro=-1.8,fora=1.,sorri=.8),abertura=1.12,cora=.45),
 dict(ela=1,pele='morena',cab='castanho',atras='longo',frente=solto(4),iris='3f7a58',mood=M(dentro=.4,fora=2.2,ergue=1.4,sorri=1.4,torto=1.6),pestanas=1,orelhas=False),
 dict(pele='rosada',cab='castanho',frente=careca,barba=bg(1.2),iris='5a4a3a',mood=M(dentro=3.,fora=-.6,sorri=-1.),bochecha=1.2,cora=.5,sobrb=2.4),
 dict(pele='morena',cab='castanho',frente=franja,barba=cu,iris='6a5230',mood=M(dentro=-.4,fora=1.,sorri=.2),abertura=.9),
 dict(ela=1,pele='clara',cab='ruivo',frente=franja,iris='5a7a3c',mood=M(dentro=2.6,fora=.6,sorri=-.8),pestanas=1,cora=.5),
 dict(pele='escura',cab='branco',frente=rapado,barba=cu,iris='3a2212',velho=1,mood=M(dentro=.2,fora=.8,sorri=.6),abertura=.85),
 dict(pele='clara',cab='preto',atras='longo',frente=solto(5),iris='8a9a3a',mood=M(dentro=1.8,fora=1.8,ergue=1.2,sorri=.2,torto=1.4),abertura=.8,orelhas=False),
 dict(pele='rosada',cab='louro',frente=rapado,barba=bg(.8),iris='4a86b8',mood=M(dentro=-1.,fora=1.4,sorri=2.6,dentes=1),cora=.5),
 dict(ela=1,pele='velha',cab='branco',frente=coque,iris='4a6f9a',velho=1,mood=M(dentro=1.,fora=1.,sorri=.8),abertura=.8)]
for i,c in enumerate(C): c.update(s=60+i,larg=L_,alt=A_,roupa=['tunica','couro','carvalho','linho'][i%4],gola=golaV('couro',w=5))
def malha_(p):
    cx,hy=CX,HY; o=cam(lambda c:(c.move_to(cx-45,OY+114),c.curve_to(cx-45,OY+86,cx-26,OY+82,cx-15,OY+75),c.curve_to(cx-7,OY+88,cx+7,OY+88,cx+15,OY+75),c.curve_to(cx+26,OY+82,cx+45,OY+86,cx+45,OY+114),c.close_path(),c.fill())); mat(p,o,bisel(o,14)*1.1+np.sin(xx*1.6+(np.floor(yy/3)%2)*np.pi)*.8+np.sin(yy*2.1)*.7,PANO['ferro'],base=2.5)
    m=cam(lambda c:(poli(c,[(cx-20,hy+38),(cx-10,hy+36),(cx+14,hy+70),(cx+2,hy+70)]),c.fill())); mat(p,m,bisel(m,3),PANO['couro'],base=3.)
def placas_(p,cor='ferro',orla=None):
    cx,hy=CX,HY; malha_(p)
    o=cam(lambda c:(c.move_to(cx-27,OY+114),c.curve_to(cx-29,OY+96,cx-22,OY+88,cx-13,OY+84),c.curve_to(cx-5,OY+93,cx+5,OY+93,cx+13,OY+84),c.curve_to(cx+22,OY+88,cx+29,OY+96,cx+27,OY+114),c.close_path(),c.fill())); mat(p,o,bisel(o,12)*1.3-np.abs(xx-cx)*.03,PANO[cor],base=3.2)
    for s in(-1,1):
        for i in range(3): m=cam(lambda c:(c.save(),c.translate(cx+s*(32+i*3),hy+45+i*8),c.scale(1,.62),c.arc(0,0,15-i,0,7),c.restore(),c.fill())); mat(p,m,bisel(m,8),PANO[cor],base=3.5)
        if orla: m=cam(lambda c:(c.set_line_width(2),c.save(),c.translate(cx+s*32,hy+45),c.scale(1,.62),c.arc(0,0,13,0,7),c.restore(),c.stroke())); mat(p,m,bisel(m,1),orla,base=3.8,cont=None)
    m=cam(lambda c:(poli(c,[(cx-16,hy+33),(cx+16,hy+33),(cx+21,hy+42),(cx,hy+55),(cx-21,hy+42)]),c.fill())); mat(p,m,bisel(m,6),PANO[cor] if not orla else orla,base=3.4)
def nasal_(p):
    cx,hy=CX,HY; m=cam(lambda c:(c.move_to(cx-24,hy-10),c.curve_to(cx-24,hy-40,cx-8,hy-52,cx,hy-56),c.curve_to(cx+8,hy-52,cx+24,hy-40,cx+24,hy-10),c.curve_to(cx+10,hy-15,cx-10,hy-15,cx-24,hy-10),c.fill())); mat(p,m,bisel(m,11)*1.2,'ferro',base=3.3)
    b=cam(lambda c:(c.set_line_width(5),c.move_to(cx-24,hy-11),c.curve_to(cx-10,hy-16,cx+10,hy-16,cx+24,hy-11),c.stroke())); mat(p,b,bisel(b,2),PANO['couro'],base=3.6); n=cam(lambda c:(poli(c,[(cx-3,hy-15),(cx+3,hy-15),(cx+2.4,hy+8),(cx-2.4,hy+8)]),c.fill())); mat(p,n,bisel(n,2),'ferro',base=3.8)
    for x in(-18,-9,9,18): q=disco(cx+x,hy-13+abs(x)*.12,1.4); mat(p,q,bisel(q,1),'ouro',base=4.)
def fechado_(p,met='ferro',orla=None,pluma=None):
    cx,hy=CX,HY
    if pluma:
        for i in range(3): m=cam(lambda c:(c.move_to(cx+2,hy-48),c.curve_to(cx+6+i*6,hy-68-i*2,cx+30+i*3,hy-62+i*4,cx+36+i*2,hy-34+i*8),c.curve_to(cx+28,hy-46+i*5,cx+16,hy-50+i*3,cx+2,hy-44),c.fill())); mat(p,m,bisel(m,5)+np.sin((xx-yy)*.8)*.9,PANO[pluma],base=2.8)
    m=cam(lambda c:(c.move_to(cx-25,hy+20),c.curve_to(cx-28,hy-46,cx-12,hy-52,cx,hy-52),c.curve_to(cx+12,hy-52,cx+28,hy-46,cx+25,hy+20),c.curve_to(cx+20,hy+28,cx+17,hy+26,cx+16,hy+12),c.curve_to(cx+20,hy-14,cx+12,hy-15,cx,hy-15),c.curve_to(cx-12,hy-15,cx-20,hy-14,cx-16,hy+12),c.curve_to(cx-17,hy+26,cx-20,hy+28,cx-25,hy+20),c.fill())); mat(p,m,bisel(m,9)*1.2,PANO[met],base=3.3)
    v=cam(lambda c:(c.move_to(cx-25,hy-18),c.curve_to(cx-22,hy-38,cx+22,hy-38,cx+25,hy-18),c.curve_to(cx+12,hy-25,cx-12,hy-25,cx-25,hy-18),c.fill())); mat(p,v,bisel(v,5)*1.2,PANO[met],base=3.7)
    for s in(-1,1): ch(p,ret(int(cx+s*9-5),int(hy-30),10,2),'120c14'); q=disco(cx+s*24,hy-17,3.4); mat(p,q,bisel(q,2),orla or 'couro',base=3.8)
    c_=ret(int(cx-1.5),int(hy-52),3,17); mat(p,c_,bisel(c_,1.5),orla or PANO[met],base=4.1)
def pala_(p):
    cx,hy=CX,HY; m=cam(lambda c:(c.set_line_width(2.4),c.move_to(cx-21,hy-17),c.curve_to(cx-6,hy-10,cx+6,hy-6,cx+21,hy+3),c.stroke())); ch(p,m,'1a1216')
    m=cam(lambda c:(c.move_to(cx+2.5,hy-5),c.curve_to(cx+7,hy-8,cx+16,hy-6,cx+17.5,hy-1),c.curve_to(cx+17,hy+9,cx+5,hy+10,cx+2.5,hy-5),c.fill())); mat(p,m,bisel(m,4),PANO['couro'],base=1.6)
P0=PELE['clara']
def cic1(p): cicatriz(p,[(CX-13,HY-14),(CX-9,HY-5),(CX-10,HY+6),(CX-7,HY+14)],P0)
def cic2(p): cicatriz(p,[(CX+4,HY+22),(CX+10,HY+15),(CX+16,HY+11)],P0); [risco(p,[(CX+x-1.6,HY+y-2.4),(CX+x+1.6,HY+y+2.4)],1,'8e3a34') for x,y in((7,18),(11,14.5))]
def ligcab(p):
    cx,hy=CX,HY; m=cam(lambda c:(c.move_to(cx-23,hy-18),c.curve_to(cx-10,hy-27,cx+10,hy-25,cx+23,hy-10),c.line_to(cx+22,hy+1),c.curve_to(cx+10,hy-14,cx-10,hy-17,cx-23,hy-9),c.fill())); mat(p,m,bisel(m,4)+np.sin((yy*1.4-xx*.5))*.7,PANO['linho'],base=3.1); e=disco(cx+22,hy+2,6,8); mat(p,e,bisel(e,4)+np.sin(yy*1.3)*.7,PANO['linho'],base=3.1); por(p,g(cx+22,hy+2,3.4,4)*e,hx('a8242a'),.75)
def lignar(p):
    cx,hy=CX,HY; m=cam(lambda c:(poli(c,[(cx-21,hy+3),(cx-5,hy+2),(cx+5,hy+2),(cx+21,hy+3),(cx+21,hy+9),(cx+6,hy+13),(cx-6,hy+13),(cx-21,hy+9)]),c.fill())); mat(p,m,bisel(m,3)+np.sin(yy*1.5)*.6,PANO['linho'],base=3.1); por(p,g(cx+1,hy+8,2.8,2.4)*m,hx('a8242a'),.6)
def lama(n,s0):
    def f(p):
        r=np.random.default_rng(s0); m=np.zeros(xx.shape,bool)
        for _ in range(n):
            x,y=CX-44+r.random()*88,OY+20+(r.random()**.6)*92; a=1+r.random()**2*5
            if abs(x-CX)<15 and abs(y-HY-2)<12: continue
            m|=((xx-x)/a)**2+((yy-y)/(a*.8))**2<1
            if r.random()<.35: m|=ret(int(x),int(y),1,int(3+r.random()*8))
        mat(p,m,bisel(m,2),pal('1a0f0a 2e1c12 46301e 5e432c 765a3e 8c7050 a48a68'),base=2.4,cont=None)
    return f
CAM=[malha_,placas_,lambda p:placas_(p,'ferro','ouro'),nasal_,fechado_,lambda p:fechado_(p,'ferro','ouro','lacre'),pala_,cic1,cic2,ligcab,lignar,lama(26,3),lama(64,5)]
if __name__=='__main__':
    n=len(C)+len(CAM); at=Image.new('RGBA',(768,112*(-(-n//8))))
    for i in range(n):
        if i<16: p=busto(C[i])
        else: p=novo(); CAM[i-16](p); p[~ret(OX,OY,96,112)]=0
        q=p[OY:OY+112,OX:OX+96]; at.paste(Image.fromarray(np.clip(np.concatenate([q[...,:3],q[...,3:4]*255],2),0,255).astype(np.uint8)),(i%8*96,i//8*112))
    at.save(os.path.join(RAIZ,'imagens','veteranos.png'))

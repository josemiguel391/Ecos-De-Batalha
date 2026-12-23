#!/usr/bin/env python3
"""A gente que se encontra pelo caminho (capitães, estalajadeiros, sargentos, senhores, o rival...), com os
mesmos pincéis dos companheiros. Saída: imagens/rua.png (16 retratos de 96 x 112, duas filas)."""
from retratos import *
from retratos import OX, OY, CX

def aba(p,cx,hy,A,cor,larg=36,alto=5,y=0,copa=20,copaalt=20,fita='ouro',inc=-.06):
    m=cam(lambda c:(c.move_to(cx-copa,hy-A+4+y),c.curve_to(cx-copa+2,hy-A-copaalt+y,cx+copa-2,hy-A-copaalt-2+y,cx+copa,hy-A+3+y),c.close_path(),c.fill())); mat(p,m,bisel(m,8)+ruido(7,4,3)*2,PANO[cor],base=2.9)
    b=ret(int(cx-copa),int(hy-A-1+y),copa*2+1,4); mat(p,b,bisel(b,2),PANO[fita],base=3.4)
    m=cam(lambda c:(c.save(),c.translate(cx,hy-A+6+y),c.rotate(inc),c.scale(1,alto/larg),c.arc(0,0,larg,0,7),c.restore(),c.fill())); mat(p,m,bisel(m,4)+np.sin(xx*.35)*.4,PANO[cor],base=3.1)
def capitao_f(p,cx,hy,L,A,cb,fio):
    topo(p,cx,hy,L,A,cb,fio(),4,-4)
    m=cam(lambda c:(c.move_to(cx-L-13,hy-12),c.curve_to(cx-22,hy-A-26,cx+22,hy-A-28,cx+L+13,hy-14),c.curve_to(cx+14,hy-A+9,cx-14,hy-A+9,cx-L-13,hy-12),c.fill())); mat(p,m,bisel(m,8)+ruido(8,5,3)*2,PANO['azul'],base=2.4); q=m&~nd.binary_erosion(m,iterations=3)&(yy>hy-A-3); mat(p,q,bisel(q,2),'ouro',base=3.6,cont=None)
    q=disco(cx,hy-A-7,5); mat(p,q,bisel(q,4),'ouro',base=3.8); ch(p,ret(int(cx-1),int(hy-A-11),2,8)|ret(int(cx-4),int(hy-A-6),8,2),'5a1410')
def capita_f(p,cx,hy,L,A,cb,fio):
    topo(p,cx,hy,L,A,cb,fio(1.2,.2),8,6); m=cam(lambda c:(c.move_to(cx-L-3,hy-9),c.curve_to(cx-L-3,hy-A-9,cx+L+3,hy-A-9,cx+L+3,hy-12),c.curve_to(cx+10,hy-A+9,cx-10,hy-A+9,cx-L-3,hy-9),c.fill())); mat(p,m,bisel(m,5)+np.sin((xx-yy)*.5)*.9,'turq',base=2.9)
    for a in(0,8): m=cam(lambda c:(poli(c,[(cx+L,hy-13),(cx+L+13,hy-9+a),(cx+L+10,hy+1+a),(cx+L-1,hy-7)]),c.fill())); mat(p,m,bisel(m,3),'turq',base=2.6)
def sarg_f(p,cx,hy,L,A,cb,fio):
    m=cam(lambda c:(c.move_to(cx-20,hy-A+8),c.curve_to(cx-20,hy-A-22,cx+20,hy-A-22,cx+20,hy-A+8),c.close_path(),c.fill())); mat(p,m,bisel(m,10)*1.2,'ferro',base=3.4)
    m=cam(lambda c:(c.save(),c.translate(cx,hy-A+9),c.scale(1,.24),c.arc(0,0,34,0,7),c.restore(),c.fill())); mat(p,m,bisel(m,5),'ferro',base=3.2); m=ret(int(cx-1.5),int(hy-A-15),3,20); mat(p,m,bisel(m,1.5),'ferro',base=4.2)
def bigode(p,cx,hy,L,A,cb,by,g_=1.):
    for s in(-1,1): q=cam(lambda c:(c.move_to(cx,by-5),c.curve_to(cx+s*6,by-9,cx+s*13*g_,by-5,cx+s*17*g_,by+5),c.curve_to(cx+s*10,by+3,cx+s*4,by+1,cx,by-1.5),c.fill())); mat(p,q,bisel(q,3)+np.sin((xx+yy*s)*1.2)*.6,cb,base=3.1)
def turbante(cor,joia='rubi'):
    def f(p,cx,hy,L,A,cb,fio):
        m=cam(lambda c:(c.move_to(cx-L-7,hy-9),c.curve_to(cx-L-13,hy-A-22,cx+L+13,hy-A-22,cx+L+7,hy-9),c.curve_to(cx+12,hy-A+8,cx-12,hy-A+8,cx-L-7,hy-9),c.fill())); mat(p,m,bisel(m,9)+np.sin((xx-cx)*.3*np.sign(xx-cx)+(yy-hy)*.42)*1.5,PANO[cor],base=3.0); q=disco(cx,hy-A+1,5,6); mat(p,q,bisel(q,4),'ouro',base=3.6); q=disco(cx,hy-A+1,2.6,3.4); mat(p,q,bisel(q,3),joia,base=3.8)
    return f
def careca(p,cx,hy,L,A,cb,fio):
    por(p,g(cx-8,hy-22,6,4)*(p[...,3]>0),hx('fff6e4'),.7)
    for s in(-1,1): m=cam(lambda c:(c.move_to(cx+s*(L-1),hy+4),c.curve_to(cx+s*(L+6),hy-2,cx+s*(L+5),hy-14,cx+s*(L-3),hy-16),c.curve_to(cx+s*(L-1),hy-8,cx+s*(L-2),hy-4,cx+s*(L-1),hy+4),c.fill())); mat(p,m,bisel(m,3)+fio(1.4),cb,base=2.8)
def lencocab(cor):
    def f(p,cx,hy,L,A,cb,fio):
        topo(p,cx,hy,L,A,cb,fio(),2,-5); m=cam(lambda c:(c.move_to(cx-L-5,hy+3),c.curve_to(cx-L-9,hy-A-15,cx+L+9,hy-A-15,cx+L+5,hy+3),c.curve_to(cx+15,hy-A+2,cx-15,hy-A+2,cx-L-5,hy+3),c.fill())); mat(p,m,bisel(m,7)+np.sin(xx*.6+yy*.3)*.8,PANO[cor],base=3.0)
    return f
def avental(p,cx,hy): golaV('couro')(p,cx,hy); m=cam(lambda c:(poli(c,[(cx-17,hy+47),(cx+17,hy+47),(cx+21,hy+70),(cx-21,hy+70)]),c.fill())); mat(p,m,bisel(m,4)+ruido(8,9,3)*2,PANO['linho'],base=3.1)
def palha_f(p,cx,hy,L,A,cb,fio): topo(p,cx,hy,L,A,cb,fio(1.4,.2),6,3); aba(p,cx,hy,A,'ambar',38,8,2,19,17,'carvalho',.05)
def coroa_f(p,cx,hy,L,A,cb,fio):
    topo(p,cx,hy,L,A,cb,fio(1.,.1),10,-4); m=cam(lambda c:(poli(c,[(cx-L-3,hy-14),(cx-L-4,hy-A-9),(cx-14,hy-A-3),(cx-8,hy-A-16),(cx,hy-A-5),(cx+8,hy-A-16),(cx+14,hy-A-3),(cx+L+4,hy-A-9),(cx+L+3,hy-14),(cx+10,hy-A+7),(cx-10,hy-A+7)]),c.fill())); mat(p,m,bisel(m,3)*1.2,'ouro',base=3.4)
    for x,j in((-13,'azul'),(0,'rubi'),(13,'azul')): q=disco(cx+x,hy-A+3-abs(x)*-.25,2.8); mat(p,q,bisel(q,2),j,base=3.7)
def tiara_f(p,cx,hy,L,A,cb,fio): topo(p,cx,hy,L,A,cb,fio(1.,.1),12,0); tranca(p,cx-27,hy+12,hy+56,cb); m=cam(lambda c:(c.set_line_width(4),c.move_to(cx-L+1,hy-13),c.curve_to(cx-10,hy-A,cx+10,hy-A,cx+L-1,hy-13),c.stroke())); mat(p,m,bisel(m,2),'ouro',base=3.6); q=disco(cx,hy-A+4,4,5); mat(p,q,bisel(q,3),'rubi',base=3.8)
def rival_f(p,cx,hy,L,A,cb,fio): topo(p,cx,hy,L,A,cb,fio(1.1,.18)*1.2,10,9,2.8); m=cam(lambda c:(c.move_to(cx+2,hy-A+3),c.curve_to(cx-10,hy-20,cx-14,hy-10,cx-12,hy-3),c.curve_to(cx-19,hy-12,cx-14,hy-A+2,cx+2,hy-A+3),c.fill())); mat(p,m,bisel(m,2),cb,base=3.1)
def cicatriz(p,pts,pl):
    risco(p,pts,2.2,'8e3a34'); risco(p,[(x-.8,y) for x,y in pts],.9,pl[5])
def rival_g(p,cx,hy): placaneg(p,cx,hy); m=cam(lambda c:(poli(c,[(cx-18,hy+30),(cx+18,hy+30),(cx+23,hy+43),(cx,hy+60),(cx-23,hy+43)]),c.fill())); mat(p,m,bisel(m,6),'pedraneg',base=3.6); m=cam(lambda c:(poli(c,[(cx+22,hy+34),(cx+48,hy+42),(cx+48,hy+70),(cx+28,hy+70)]),c.fill())); mat(p,m,bisel(m,5)+np.sin((xx+yy)*.4)*1.2,PANO['vinho'],base=2.8)
def placaneg(p,cx,hy):
    for s in(-1,1):
        for i in range(3): m=cam(lambda c:(c.save(),c.translate(cx+s*(31+i*3),hy+46+i*8),c.scale(1,.62),c.arc(0,0,15-i,0,7),c.restore(),c.fill())); mat(p,m,bisel(m,8),'pedraneg',base=3.4)
def rival_e(n):
    def f(p,cx,hy,L,A,cb,pl):
        if n>0: cicatriz(p,[(cx+7,hy-15),(cx+11,hy-5),(cx+10,hy+7),(cx+13,hy+14)],pl)
        if n>1: cicatriz(p,[(cx-15,hy+4),(cx-9,hy+11),(cx-3,hy+20)],pl); m=cam(lambda c:(c.move_to(cx+3,hy-4),c.curve_to(cx+8,hy-7,cx+15,hy-5,cx+17,hy-1),c.curve_to(cx+16,hy+8,cx+6,hy+9,cx+3,hy-4),c.fill())); mat(p,m,bisel(m,4),PANO['lacreneg'],base=1.9); m=cam(lambda c:(c.set_line_width(2),c.move_to(cx-L,hy-14),c.line_to(cx+L,hy)
            ,c.stroke())); ch(p,m,'120c14')
    return f
def mascara(p,cx,hy,L,A,cb,pl): m=cam(lambda c:(c.move_to(cx-L-1,hy+4),c.curve_to(cx-8,hy+8,cx+8,hy+8,cx+L+1,hy+4),c.curve_to(cx+L,hy+22,cx+9,hy+34,cx,hy+38),c.curve_to(cx-9,hy+34,cx-L,hy+22,cx-L-1,hy+4),c.fill())); mat(p,m,bisel(m,7)+np.sin((xx-cx)*.3+yy*.5)*.8,PANO['lacreneg'],base=2.9)
def circo_f(p,cx,hy,L,A,cb,fio):
    topo(p,cx,hy,L,A,cb,fio(.7,.3)*1.5,8,-8)
    for s,cor in((-1,'lacre'),(1,'ambar')): m=cam(lambda c:(c.move_to(cx,hy-A+4),c.curve_to(cx+s*8,hy-A-26,cx+s*34,hy-A-24,cx+s*40,hy-10),c.curve_to(cx+s*30,hy-A-2,cx+s*22,hy-16,cx+s*(L+1),hy-13),c.curve_to(cx+s*12,hy-A+3,cx+s*4,hy-A+3,cx,hy-A+4),c.fill())); mat(p,m,bisel(m,6)+np.sin(yy*.6+xx*.3)*.7,PANO[cor],base=3.1); q=disco(cx+s*40,hy-8,4.2); mat(p,q,bisel(q,3),'ouro',base=3.9)
def malhacab(p,cx,hy,L,A,cb,fio): capuz(p,cx,hy,'linho',19,24); q=(p[...,3]>0)&(yy<hy+40)&~disco(cx,hy-1,19,25); por(p,(q&((xx+yy)%4<2)).astype(float),hx('1b1f28'),.45); por(p,q.astype(float),hx('626c7b'),.35)
def forja_b(p,cx,hy,L,A,cb,by): barbaforma(p,cx,hy,L,A,cb,by,15,22,True,8)
def curta(p,cx,hy,L,A,cb,by): barbaforma(p,cx,hy,L,A,cb,by,3,14,True,4)
def longa(p,cx,hy,L,A,cb,by): barbaforma(p,cx,hy,L,A,cb,by,18,17,True,6)
RUA=[
 dict(s=21,pele='morena',cab='branco',roupa='azul',gola=golaV('ouro'),iris='4a86b8',mood=dict(dentro=1.,fora=.6,sorri=1.2,torto=1.6),velho=1,barba=curta,frente=capitao_f,larg=22,cora=.4),
 dict(ela=1,s=22,pele='morena',cab='louro',atras='longo',roupa='turq',gola=golaV('linho'),iris='3f7a58',iris2='6aa884',mood=dict(dentro=-.4,fora=1.6,sorri=1.6,torto=1.6),abertura=.85,frente=capita_f,pestanas=1,cora=.35,orelhas=False),
 dict(s=23,pele='rosada',cab='castanho',roupa='ferro',gola=lambda p,cx,hy:(placaaco(p,cx,hy),gorjal(p,cx,hy)),iris='5a4a3a',mood=dict(dentro=3.2,fora=-.6,sorri=-1.),abertura=.8,barba=lambda *a:bigode(*a,g_=1.1),frente=sarg_f,larg=23,queixo=.75,sobrb=2.5,cora=.4),
 dict(s=24,pele='morena',cab='preto',roupa='vinho',gola=golaV('ouro',w=7),iris='4a2c1a',mood=dict(dentro=-1.,fora=1.2,sorri=2.2,torto=.6),abertura=.75,barba=curta,frente=turbante('verde'),larg=23.5,bochecha=.9,cora=.25,orelhas=False),
 dict(s=25,pele='rosada',cab='ruivo',roupa='carvalho',gola=avental,iris='5a7a3c',mood=dict(dentro=-1.,fora=1.,sorri=2.6),barba=lambda *a:bigode(*a,g_=1.15),frente=careca,larg=25,bochecha=1.5,queixo=.85,cora=.6,ombros=46),
 dict(ela=1,s=26,pele='clara',cab='ruivo',roupa='verde',gola=avental,iris='3f7a58',mood=dict(dentro=-.6,fora=1.2,ergue=1.6,sorri=2.2),frente=lencocab('lacre'),larg=22,bochecha=1.,cora=.45,pestanas=1,orelhas=False),
 dict(s=27,pele='clara',cab='louro',roupa='tunica',gola=golaV('linho'),iris='3a78b0',mood=dict(dentro=-1.6,fora=1.,sorri=1.8,torto=1.),abertura=1.1,frente=palha_f,larg=19.5,cora=.4),
 dict(s=28,pele='escura',cab='preto',roupa='couro',gola=avental,iris='3a2212',mood=dict(dentro=1.6,fora=.2),barba=forja_b,frente=careca,larg=24,ombros=47,sobrb=2.4),
 dict(s=29,pele='velha',cab='branco',atras='longo',roupa='lacre',gola=golaV('linho',w=9),iris='4a6f9a',mood=dict(dentro=1.4,fora=1.4,alto=-1.),velho=1,barba=longa,frente=coroa_f,larg=20.5,abertura=.75,orelhas=False),
 dict(ela=1,s=30,pele='clara',cab='preto',atras='longo',roupa='roxo',gola=golaV('ouro'),iris='5a7a3c',mood=dict(dentro=.6,fora=2.2,ergue=1.,sorri=.2,torto=.6),abertura=.75,frente=tiara_f,larg=19.5,pestanas=1,orelhas=False,labio=pal('3a0818 6a1428 9c2038 c03448 d85a60 ee8c88 ffc4b8')),
 dict(s=31,pele='clara',cab='preto',atras='longo',roupa='pedraneg',gola=rival_g,iris='8a9a3a',iris2='c0d060',mood=dict(dentro=2.6,fora=2.4,ergue=2.,sorri=.6,torto=2.8),abertura=.74,frente=rival_f,extra=rival_e(0),larg=20,barba=lambda p,cx,hy,L,A,cb,by:gil_b(p,cx,hy,L,A,cb,by),orelhas=False),
 dict(s=31,pele='clara',cab='preto',atras='longo',roupa='pedraneg',gola=rival_g,iris='8a9a3a',iris2='c0d060',mood=dict(dentro=3.4,fora=1.6,sorri=-.8,torto=1.),abertura=.74,frente=rival_f,extra=rival_e(1),larg=20,barba=lambda p,cx,hy,L,A,cb,by:curta(p,cx,hy,L,A,cb,by),orelhas=False),
 dict(s=31,pele='velha',cab='preto',atras='longo',roupa='pedraneg',gola=rival_g,iris='8a9a3a',iris2='c0d060',pala=1,mood=dict(dentro=3.8,fora=.6,sorri=-1.4),abertura=.7,frente=rival_f,extra=rival_e(2),larg=20,barba=lambda p,cx,hy,L,A,cb,by:longa(p,cx,hy,L,A,cb,by),orelhas=False),
 dict(s=33,pele='morena',cab='castanho',atras='capuz',pano2='carvalho',roupa='carvalho',iris='6a5230',mood=dict(dentro=3.2,fora=-.4),abertura=.68,frente=lambda p,cx,hy,L,A,cb,fio:(topo(p,cx,hy,L,A,cb,fio(),0,5),capuz(p,cx,hy,'carvalho')),extra=mascara,orelhas=False),
 dict(ela=1,s=34,pele='escura',cab='laranja',roupa='ambar',gola=golaV('lacre',w=9),iris='6c42b6',iris2='a886dc',mood=dict(dentro=-1.6,fora=2.4,ergue=1.4,sorri=2.8,dentes=1),abertura=1.1,frente=circo_f,larg=21,pestanas=1,cora=.6,orelhas=False),
 dict(s=35,pele='clara',cab='castanho',roupa='ferro',gola=lambda p,cx,hy:(placaaco(p,cx,hy),lenco(p,cx,hy,'azul')),iris='4a86b8',mood=dict(dentro=.8,fora=1.,alto=-.5),abertura=.85,barba=lambda *a:bigode(*a,g_=.8),frente=malhacab,larg=20.5,orelhas=False)]
if __name__=='__main__':
    at=Image.new('RGBA',(768,224))
    for i,k in enumerate(RUA): q=busto(k)[OY:OY+112,OX:OX+96]; at.paste(Image.fromarray(np.clip(np.concatenate([q[...,:3],q[...,3:4]*255],2),0,255).astype(np.uint8)),(i%8*96,i//8*112))
    at.save(os.path.join(RAIZ,'imagens','rua.png'))

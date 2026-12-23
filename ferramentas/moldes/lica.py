#!/usr/bin/env python3
"""A liça dos torneios: bancadas cheias, galhardetes e a barreira às riscas. imagens/ui/lica.png (193x75, mostra-se a 4x)"""
import numpy as np, os
from PIL import Image
W,H=193,75; R=np.random.default_rng(11); yy,xx=np.mgrid[0:H,0:W].astype(float)
B=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.5; D=np.tile(B,(H//4+1,W//4+1))[:H,:W]
cs=np.array([[84,140,196],[126,178,214],[176,212,222],[226,232,214]],float); u=np.clip(yy/34*3+D*.8,0,2.999).astype(int); im=cs[u]
for k in range(7):
    cx,cy,w=R.random()*W,3+R.random()*12,9+R.random()*16
    for j in range(4):
        e=np.abs(xx-cx-j*2)<w*(1-j*.2); im[e&(np.abs(yy-cy+j)<.6)]=[(255,255,250),(244,248,250),(226,236,244),(200,216,232)][3-j]
# torres da cidade
for x,y,w,h in((8,10,8,24),(18,17,24,16),(44,12,7,22),(150,14,9,20),(160,20,24,14),(186,11,7,22)):
    im[y:y+h,x:x+w]=(150,146,160); im[y:y+h,x:x+2]=(190,184,188); im[y:y+h,x+w-2:x+w]=(112,108,130); im[y-2:y,x:x+w:3]=(150,146,160); im[y-2:y,x+1:x+w:3]=(150,146,160)
    im[y+5:y+8,x+w//2]=(70,66,92)
# bancadas
def pano(x0,x1,y,c1,c2,ab=6):
    for x in range(x0,x1):
        c=c1 if ((x-x0)//ab)%2==0 else c2; on=int(1.6*np.sin((x-x0)*np.pi/ab)**2)
        im[y:y+4+on,x]=c; im[y+3+on,x]=np.array(c)*.72; im[y,x]=np.minimum(255,np.array(c)*1.15)
peles=[(232,184,138),(214,160,112),(185,130,90),(240,200,160)]; roupas=[(178,58,48),(58,104,168),(226,176,74),(86,132,72),(128,72,140),(230,222,200),(70,58,64),(196,110,50)]
def gente(x0,x1,ys):
    for r,y in enumerate(ys):
        im[y-1:y+5,x0:x1]=np.array((74,50,36))*(1-.08*r)
        x=x0+1+(r%2)*2
        while x<x1-3:
            if R.random()<.94:
                p=peles[R.integers(4)]; c=roupas[R.integers(8)]; dy=int(R.random()<.35)
                im[y-2-dy:y-dy,x:x+3]=p; im[y-3-dy,x:x+3]=[(60,40,30),(150,96,40),(214,178,90),c][R.integers(4)]; im[y-dy:y+3,max(x0,x-1):x+4]=c; im[y+2,max(x0,x-1):x+4]=np.array(c)*.7
                if R.random()<.14: im[y-6-dy:y-1-dy,min(x1-1,x+4)]=p
            x+=5
for x0,x1 in((2,74),(119,191)):
    im[24:53,x0:x1]=(92,62,42); gente(x0,x1,[33,39,45]); im[49:54,x0:x1]=(112,76,50); im[49,x0:x1]=(150,106,68); im[53,x0:x1]=(58,38,28)
    pano(x0-1,x1+1,23,(184,52,46),(238,226,196)); 
    for x in range(x0,x1+1,18): im[24:54,min(x,W-1)]=(66,44,32)
# tribuna do senhor, ao meio
im[16:54,78:115]=(104,68,46); im[22:40,81:112]=(52,34,44)
for i,x in enumerate((86,95,104)):
    c=[(58,104,168),(214,166,60),(150,60,90)][i]; im[27:31,x:x+4]=peles[i]; im[25:27,x:x+4]=(226,176,74) if i==1 else (80,50,36); im[31:39,x-1:x+5]=c; im[36:39,x-1:x+5]=np.array(c)*.7
pano(76,117,14,(214,166,60),(120,34,40),5); im[40:43,79:114]=(150,106,68); pano(79,114,43,(120,34,40),(214,166,60),7); im[48:54,79:114]=(84,56,40)
# galhardetes
for x,c in((3,(58,104,168)),(39,(214,166,60)),(75,(184,52,46)),(117,(184,52,46)),(154,(86,132,72)),(189,(128,72,140))):
    im[4:24,x]=(70,50,40)
    for q in range(9): im[5+q//3:10-q//3,min(W-1,x+1+q)]=np.array(c)*(1.1 if q%4<2 else .85)
# areia
g=yy>=54; t=np.clip((yy-54)/21*3+D*1.1+.3,0,3.999).astype(int); gc=np.array([[222,192,136],[206,172,116],[186,150,98],[164,128,82]],float); im[g]=gc[t][g]
for _ in range(320):
    x,y=R.integers(0,W),R.integers(56,H); im[y,x]*=.86 if R.random()<.6 else 1.1
im[54,:]=(96,70,48)
Image.fromarray(np.clip(im,0,255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','imagens','ui','lica.png'))

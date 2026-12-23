#!/usr/bin/env python3
"""O sítio dos duelos: fim de tarde numa encruzilhada. imagens/ui/arena.png (193x75, mostra-se a 4x)"""
import numpy as np, os
from PIL import Image
W,H=193,75; R=np.random.default_rng(4); yy,xx=np.mgrid[0:H,0:W].astype(float)
B=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.5; D=np.tile(B,(H//4+1,W//4+1))[:H,:W]
cs=np.array([[74,104,158],[126,146,180],[206,176,160],[246,204,140],[252,226,170]],float)
u=np.clip(yy/50*4+D*.8,0,3.999).astype(int); im=cs[u]
s=(xx-150)**2+(yy-36)**2; im[s<90]=(255,240,200); im[(s<170)&(s>=90)&(D>0)]=(255,226,160)
for k in range(9):
    cx,cy,w=R.random()*W,6+R.random()*22,10+R.random()*20
    for j in range(4):
        e=np.abs(xx-cx-j*2)<w*(1-j*.2); im[e&(np.abs(yy-cy+j)<.6)]=[(255,236,206),(250,214,180),(232,190,170),(200,166,170)][3-j]
def serra(b,a,c,l,f,s0):
    x=np.arange(W); p=b+a*(np.sin(x*f+s0)+.5*np.sin(x*f*2.7+s0*2)+.3*np.sin(x*f*6.1)); m=yy>p; im[m]=c; im[(yy>p)&(yy<p+1.5)]=l
serra(43,4,(120,126,160),(160,160,186),.05,1); serra(47,3,(88,112,124),(124,146,146),.07,3); serra(51,2,(66,98,72),(98,132,84),.09,5)
# castelo ao longe
for x,y,w,h in((24,34,5,14),(32,38,14,10),(46,33,5,15)): im[y:y+h,x:x+w]=(86,88,112); im[y:y+h,x]=(140,136,150); im[y-1,x:x+w:2]=(86,88,112)
g=yy>=53; t=np.clip((yy-53)/22*3+D*1.1+.4,0,3.999).astype(int); gc=np.array([[126,150,66],[104,134,58],[84,116,52],[64,96,46]],float); im[g]=gc[t][g]
c=np.abs(xx-96-(yy-53)*.5*np.sin(yy*.2))-(yy-50)*5.2; e=g&(c<0)&(yy>55); im[e]=np.array([[188,154,104],[170,136,90],[150,118,78],[132,102,68]],float)[t][e]
for _ in range(260):
    x,y=R.integers(0,W),R.integers(54,H); im[y,x]=im[y,x]*(.82 if R.random()<.5 else 1.16)
for _ in range(70):
    x,y=R.integers(0,W),R.integers(58,H-1)
    if c[y,x]>0: im[y-2:y+1,x]=(150,176,80); im[y-1,min(W-1,x+1)]=(56,86,42)
def arv(x,y,r,cor):
    im[y-r//2:y+1,x-1:x+2]=(74,52,38)
    for ox,oy,q in((0,-r,r*.8),(-r*.6,-r*.7,r*.6),(r*.6,-r*.75,r*.6),(0,-r*1.5,r*.55)):
        m=((xx-x-ox)/q)**2+((yy-y-oy)/(q*.8))**2+D*.25<1; im[m]=cor; l=m&((xx-x-ox)/q+(yy-y-oy)/q<-.45); im[l]=np.minimum(255,np.array(cor)*1.35); d=m&((xx-x-ox)/q+(yy-y-oy)/q>.6); im[d]=np.array(cor)*.66
arv(8,58,13,(86,122,54)); arv(184,60,15,(150,108,46)); arv(168,56,8,(104,130,58)); arv(66,54,5,(74,106,56))
im[46:60,118:120]=(92,64,44); im[47:50,112:122]=(150,104,64); im[52:55,118:128]=(130,88,54)
Image.fromarray(np.clip(im,0,255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','imagens','ui','arena.png'))

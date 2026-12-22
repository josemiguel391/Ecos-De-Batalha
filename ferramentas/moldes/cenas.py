#!/usr/bin/env python3
"""As miniaturas das dez histórias, como as dos livros iluminados: um céu, umas serras e gente em silhueta. Saída: imagens/ui/cenas.png"""
import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from pincel import *
X0,Y0,LC,AC=20,20,250,78
CEUS={'poente':'241a3e 43264f 7a3550 b8504a e2804a f4b562 ffe09a','noite':'070a1e 0e1534 18244e 27386c 3c548c 5c7aae 8ea8cc','aurora':'2a3458 4a5480 7c7a9c b49aa4 e0b8a0 f6d6a8 fff0c8','tempestade':'0c1218 18242c 283a42 3c545a 56747a 7c989a a8bcb8','dia':'2c5c94 3f7cb4 5a9ccc 82bcdc aed6e4 d4eaea f4f8ec','febre':'141c14 243424 3c5234 5e7446 88945a b8b478 e4d8a0','forja':'14080c 2c0e10 541a14 8c2e16 c8541a f08c30 ffd070'}
def cena(nome,ceu,serras,fig,astro=None,luz=None,frente='140a16',semente=7,extra=None):
    p=novo(); x,y,w,h=X0,Y0,LC,AC; c=ret(x,y,w,h); v=(yy-y)/h; C=[hx(k) for k in CEUS[ceu].split()]
    mat(p,c,np.zeros((H,W)),C,base=0,mod=v*8.0+(ruido(40,semente,4,.4,1.6)-.5)*2.6,cont=None,tr=1)
    if astro: ax,ay,r,cor=astro; s=disco(x+ax,y+ay,r)&c; ch(p,disco(x+ax,y+ay,r+3)&c&(B>0),cor,.6); ch(p,s,cor)
    if ceu=='noite':
        g=np.random.default_rng(semente)
        for _ in range(60): i,j=int(y+g.random()*h*.6),int(x+g.random()*w); p[i,j,:3]=hx('e8f0ff') if g.random()>.5 else hx('8ea8cc')
    for k,(b,a,cor) in enumerate(serras): ch(p,c&(v>b-a/h*(ruido(50-k*12,semente+30+k,4)*2-1)*1.6),cor)
    if extra: extra(p,c,x,y,w,h)
    m=cam(lambda k:fig(k,x,y+h,w))&c; ch(p,m,frente)
    if luz:
        lx,cl=luz; e=m&~np.roll(m,-1,1)&(xx<x+lx); d=m&~np.roll(m,1,1)&(xx>=x+lx); ch(p,e|d,cl,.85); ch(p,m&~np.roll(m,1,0),cl,.45)
    ch(p,c&(v>.965-.03*ruido(9,3)),frente); return p[y:y+h,x:x+w]
def pessoa(k,x,g,t=38,capa=True,joelhos=False,lanca=False,larg=1.):
    if joelhos: k.arc(x-2,g-t*.62,t*.1,0,7); k.fill(); poli(k,[(x-5,g-t*.52),(x+4,g-t*.54),(x+9,g-3),(x-7,g-3)]); k.fill(); return
    k.arc(x,g-t+t*.1,t*.105,0,7); k.fill(); a=t*.2*larg; poli(k,[(x-a*.65,g-t*.82),(x+a*.65,g-t*.82),(x+a*(1.15 if capa else .7),g-t*.16),(x-a*(1.25 if capa else .7),g-t*.16)]); k.fill(); k.rectangle(x-a*.5,g-t*.2,a*.38,t*.2); k.rectangle(x+a*.15,g-t*.2,a*.38,t*.2); k.fill()
    if lanca: k.set_line_width(1.2); k.move_to(x+a*1.3,g-2); k.line_to(x+a*1.1,g-t*1.4); k.stroke()
def aves(k,pts):
    k.set_line_width(1.1)
    for a,b in pts: k.move_to(a-4,b-2); k.line_to(a,b); k.line_to(a+4,b-2); k.stroke()
def arvore(k,x,g,t): k.rectangle(x-t*.03,g-t*.4,t*.06,t*.4); k.fill(); [ (poli(k,[(x-t*(.26-i*.06),g-t*(.25+i*.2)),(x+t*(.26-i*.06),g-t*(.25+i*.2)),(x,g-t*(.6+i*.2))]),k.fill()) for i in range(3)]
def casa(k,x,g,l,a,t): k.rectangle(x,g-a,l,a); k.fill(); poli(k,[(x-3,g-a),(x+l+3,g-a),(x+l/2,g-a-t)]); k.fill()
def brites(k,x,g,w):
    for i,X in enumerate([14,24,41,52,66,205,214,229,243]):
        a=(-1)**i*(.05+.03*(i%3)); k.set_line_width(1.3); k.move_to(x+X,g-4); k.line_to(x+X+math.sin(a)*46,g-32-(i*7)%15); k.stroke()
        if i in(1,6): poli(k,[(x+X+2,g-44),(x+X+18,g-41),(x+X+11,g-35),(x+X+17,g-28),(x+X+2,g-30)]); k.fill()
    for X,al in((84,42),(97,34),(164,48),(178,27)): k.rectangle(x+X,g-al,8,al); k.rectangle(x+X-2,g-al,12,4); k.fill()
    pessoa(k,x+118,g,42); pessoa(k,x+146,g,38,joelhos=True); k.set_line_width(1.5); k.move_to(x+134,g-4); k.line_to(x+134,g-15); k.stroke(); aves(k,[(x+150,g-62),(x+162,g-55),(x+60,g-58)])
def tome(k,x,g,w):
    [arvore(k,x+X,g,t) for X,t in((8,66),(26,52),(44,74),(206,70),(224,56),(242,78),(66,40))]
    for i in range(7): X=x+92+i*15; a=20+(i%3)*6+(8 if i in(2,4) else 0); poli(k,[(X-4,g),(X+4,g),(X+3,g-a),(X-3,g-a-2)]); k.fill()
    k.rectangle(x+118,g-36,24,5); k.fill(); pessoa(k,x+84,g,30); k.set_line_width(1); k.move_to(x+88,g-17); k.line_to(x+97,g-20); k.stroke()
def inacia(k,x,g,w):
    for X,l,a,t in((4,30,22,16),(38,26,18,14),(170,34,26,18),(208,30,20,15)): casa(k,x+X,g,l,a,t)
    pessoa(k,x+112,g,38); k.arc(x+121,g-20,2.4,0,7); k.fill()
    for X in(132,146,158): k.save(); k.translate(x+X,g-4); k.scale(1,.32); k.arc(0,0,9,0,7); k.restore(); k.fill(); k.arc(x+X-8,g-7,2.6,0,7); k.fill()
    aves(k,[(x+80,g-56),(x+90,g-60)])
def baltasar(k,x,g,w):
    k.rectangle(x,g-34,w*.36,6); k.rectangle(x+w*.62,g-34,w*.4,6); k.fill()
    for X in(16,56,176,218): k.rectangle(x+X,g-34,10,34); k.fill()
    for X in(36,197): k.set_line_width(5); k.arc(x+X,g-10,15,math.pi,2*math.pi); k.stroke()
    poli(k,[(x+90,g-28),(x+98,g-34),(x+104,g-22),(x+99,g-16)]); k.fill(); k.rectangle(x+118,g-6,7,5); k.rectangle(x+134,g-9,9,6); k.fill(); pessoa(k,x+72,g-34,30,False); k.set_line_width(1.2); k.move_to(x+168,g-34); k.line_to(x+168,g-70); k.line_to(x+138,g-64); k.line_to(x+138,g-46); k.stroke(); k.rectangle(x+133,g-46,10,7); k.fill()
def leonor(k,x,g,w):
    for X,l,a in((0,26,38),(28,20,30),(50,24,44),(180,26,40),(208,18,32),(228,24,46)): k.rectangle(x+X,g-a,l,a); k.fill()
    k.rectangle(x+80,g-62,13,62); k.fill(); poli(k,[(x+78,g-62),(x+95,g-62),(x+86.5,g-76)]); k.fill(); k.save(); k.translate(x+146,g-34); k.scale(1,.9); k.arc(0,0,20,math.pi,0); k.restore(); k.fill(); k.rectangle(x+126,g-34,40,34); k.rectangle(x+145,g-60,2,10); k.fill(); pessoa(k,x+110,g,30); k.rectangle(x+113,g-19,8,6); k.fill()
def gil(k,x,g,w):
    pessoa(k,x+125,g-12,38,False); k.save(); k.translate(x+134,g-30); k.rotate(-.5); k.scale(1,.65); k.arc(0,0,7,0,7); k.restore(); k.fill(); k.set_line_width(1.6); k.move_to(x+136,g-31); k.line_to(x+150,g-42); k.stroke(); k.rectangle(x+104,g-12,46,12); k.fill()
    for i,X in enumerate(range(8,100,13)): pessoa(k,x+X,g,22+(i*5)%7)
    for i,X in enumerate(range(160,248,13)): pessoa(k,x+X,g,22+(i*3)%8)
    k.set_line_width(1.2); k.move_to(x+20,g-70); k.curve_to(x+80,g-54,x+170,g-54,x+232,g-70); k.stroke(); [ (poli(k,[(x+X,g-64+abs(X-126)*-.03+3),(x+X+9,g-64+abs(X-126)*-.03+3),(x+X+4.5,g-53)]),k.fill()) for X in range(36,220,17)]
def zuleima(k,x,g,w):
    poli(k,[(x+92,g-16),(x+170,g-18),(x+160,g-5),(x+102,g-5)]); k.fill(); k.rectangle(x+126,g-68,2.4,52); k.rectangle(x+148,g-58,2,42); k.rectangle(x+107,g-52,2,36); k.fill()
    for X,Y,l,a in((114,64,26,22),(116,40,24,18),(139,54,20,17),(141,36,18,13),(99,48,17,24)): k.move_to(x+X,g-Y); k.line_to(x+X+l,g-Y); k.curve_to(x+X+l+4,g-Y+a*.5,x+X+l,g-Y+a,x+X+l-2,g-Y+a); k.line_to(x+X+3,g-Y+a); k.curve_to(x+X+7,g-Y+a*.6,x+X+4,g-Y+a*.3,x+X,g-Y); k.fill()
    k.rectangle(x+224,g-52,9,52); k.rectangle(x+221,g-57,15,6); k.fill(); poli(k,[(x+221,g-57),(x+236,g-57),(x+228.5,g-66)]); k.fill(); poli(k,[(x+200,g),(x+212,g-9),(x+242,g-11),(x+250,g)]); k.fill()
def ursel(k,x,g,w):
    poli(k,[(x+106,g-16),(x+142,g-16),(x+137,g-10),(x+128,g-8),(x+131,g),(x+113,g),(x+116,g-8)]); k.fill(); pessoa(k,x+90,g,44,False,larg=1.5); k.set_line_width(4); k.move_to(x+97,g-32); k.line_to(x+110,g-44); k.stroke(); k.set_line_width(2); k.move_to(x+108,g-36); k.line_to(x+116,g-54); k.stroke(); k.rectangle(x+110,g-60,15,8); k.fill(); k.rectangle(x+112,g-19,42,2.4); k.fill()
    for X,a in((0,78),(16,60),(222,64),(238,78)): poli(k,[(x+X-6,g),(x+X+16,g),(x+X+12,g-a),(x+X-2,g-a)]); k.fill()
    k.rectangle(x,g-78,w,7); k.fill(); [ (k.rectangle(x+X,g-71,1.4,a),k.fill(),k.rectangle(x+X-3,g-71+a,8,3),k.fill()) for X,a in((46,20),(60,28),(180,22),(196,16))]
def bento(k,x,g,w):
    casa(k,x+150,g,42,32,20); k.rectangle(x+186,g-60,14,60); k.fill(); poli(k,[(x+183,g-60),(x+203,g-60),(x+193,g-76)]); k.fill(); k.set_line_width(1.4); k.move_to(x+171,g-52); k.line_to(x+171,g-62); k.move_to(x+167,g-59); k.line_to(x+175,g-59); k.stroke(); pessoa(k,x+138,g,33,larg=1.35)
    for i,X in enumerate(range(12,122,14)): pessoa(k,x+X,g,24+(i*7)%8); 
    k.set_line_width(1.2); k.move_to(x+32,g-14); k.line_to(x+34,g); k.stroke(); arvore(k,x+226,g,56)
def xica(k,x,g,w):
    for X,l,a,t in((-6,54,30,18),(52,40,22,15),(150,48,28,17),(202,56,36,20)): casa(k,x+X,g,l,a,t)
    k.rectangle(x+96,g-16,50,16); k.fill()
    for X,s in((78,1),(170,-1)): k.save(); k.translate(x+X,g-(37 if s>0 else 45)); k.scale(s,1); k.arc(4,-19,3.4,0,7); k.fill(); poli(k,[(0,-15),(7,-14),(4,-4),(-9,-1),(-14,-9)]); k.fill(); k.set_line_width(2.2); k.move_to(3,-5); k.line_to(9,-1); k.line_to(8,4); k.move_to(-1,-4); k.line_to(-7,2); k.stroke(); k.restore()
    k.rectangle(x+22,g-58,7,14); k.rectangle(x+226,g-66,7,14); k.fill()
def mar_(p,c,x,y,w,h):
    m=c&(yy>y+h*.72+np.sin(xx*.25)*1.2); ch(p,m,'14242c'); ch(p,m&((yy+np.round(np.sin(xx*.3)*1.5)).astype(int)%4==0)&(B>-.2),'4c6a70',.7); ch(p,disco(x+229,y+h-54,7)&c,'ffd070',.55); ch(p,disco(x+229,y+h-54,3)&c,'fff4c0')
def fogo_(p,c,x,y,w,h): 
    for r,a in((40,.12),(28,.18),(16,.28)): ch(p,disco(x+128,y+h-14,r)&c,'ffb040',a)
def velas_(p,c,x,y,w,h): [ (ch(p,disco(x+X,y+h-Y,7)&c,'ffe08a',.22),ch(p,disco(x+X,y+h-Y,2)&c,'fff4c0')) for X,Y in((14,12),(50,10),(184,14),(222,11),(121,20))]
def janelas_(p,c,x,y,w,h): [ch(p,ret(x+X,y+h-Y,3,4)&c,'ffd070') for X,Y in((8,24),(16,30),(58,34),(186,30),(236,36),(234,22),(212,20))]
S={'brites':cena('b','poente',[(.62,9,'6b3350'),(.72,6,'45243f'),(.84,3,'2a162a')],brites,(175,44,12,'fff3c4'),(175,'e2804a')),
 'tome':cena('t','noite',[(.6,10,'141e42'),(.78,5,'0c1430')],tome,(150,20,9,'e8f0ff'),(150,'5c7aae'),'050814',11),
 'inacia':cena('i','febre',[(.58,8,'2c3e28'),(.78,4,'1a2818')],inacia,(60,22,9,'e4d8a0'),(118,'b8b478'),'0a120c',13,velas_),
 'baltasar':cena('ba','dia',[(.5,14,'5a86a0'),(.66,9,'3c6478'),(.9,2,'244454')],baltasar,None,(60,'d4eaea'),'14202a',15),
 'leonor':cena('l','aurora',[(.66,5,'6c6888'),(.8,3,'46466a')],leonor,(116,38,10,'fff0c8'),(116,'f6d6a8'),'1a1a30',17,janelas_),
 'gil':cena('g','noite',[(.62,8,'18244e'),(.8,4,'0e1534')],gil,(200,18,8,'fff4d8'),(125,'e0a050'),'0a0814',19,velas_),
 'zuleima':cena('z','tempestade',[(.6,6,'20303a')],zuleima,(70,18,8,'c8d8d4'),(228,'7c989a'),'060a0e',21,mar_),
 'ursel':cena('u','forja',[(.7,6,'2c0e10')],ursel,None,(128,'f08c30'),'100608',23,fogo_),
 'bento':cena('be','aurora',[(.56,12,'8a80a0'),(.7,8,'5c5c80'),(.84,3,'3a3c5c')],bento,(206,26,11,'fff0c8'),(206,'f6d6a8'),'1c1a2c',25),
 'xica':cena('x','noite',[(.55,6,'141e42'),(.72,3,'0c1430')],xica,(124,26,15,'f4f0d8'),(124,'8ea8cc'),'05060f',27,janelas_)}
if __name__=='__main__':
    at=Image.new('RGB',(LC*2*2,AC*2*5))
    for i,k in enumerate(['brites','tome','inacia','baltasar','leonor','gil','zuleima','ursel','bento','xica']): at.paste(Image.fromarray(np.clip(S[k][...,:3],0,255).astype(np.uint8)).resize((LC*2,AC*2),Image.NEAREST),(i%2*LC*2,i//2*AC*2))
    at.save(os.path.join(RAIZ,'imagens','ui','cenas.png'))

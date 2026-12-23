#!/usr/bin/env python3
"""As miniaturas da crónica: uma por cada género de página (ver scripts/regras/cronica.gd). Saída: imagens/ui/cronica.png"""
import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from cenas import *
def lanca(k,x,g,a,inc=0.): k.set_line_width(1.2); k.move_to(x,g); k.line_to(x+math.sin(inc)*a,g-math.cos(inc)*a); k.stroke()
def bandeira(k,x,g,a,l=16,d=1): k.set_line_width(1.6); k.move_to(x,g); k.line_to(x,g-a); k.stroke(); poli(k,[(x,g-a),(x+l*d,g-a+3),(x+l*.7*d,g-a+7),(x+l*d,g-a+11),(x,g-a+12)]); k.fill()
def cavalo(k,x,g,t=34,d=1):
    k.save(); k.translate(x,g); k.scale(d*t/34,t/34); poli(k,[(-15,-19),(8,-20),(14,-30),(20,-31),(25,-24),(22,-22),(17,-22),(13,-12),(-14,-11)]); k.fill()
    for a,b in((-13,-17),(-9,-6),(7,3),(11,18)): poli(k,[(a-2,-13),(a+2,-13),(b+1,0),(b-1.5,0)]); k.fill()
    k.set_line_width(2); k.move_to(-15,-18); k.curve_to(-22,-17,-22,-8,-20,-5); k.stroke(); k.arc(-1,-36,3.4,0,7); k.fill(); poli(k,[(-5,-33),(3,-33),(4,-17),(-6,-17)]); k.fill(); k.set_line_width(1.3); k.move_to(-2,-24); k.line_to(24,-44); k.stroke(); k.restore()
def torre(k,x,g,l,a,te=1):
    k.rectangle(x,g-a,l,a); k.rectangle(x-2,g-a-3,l+4,5); k.fill()
    for i in range(int(l//5)+1): k.rectangle(x-2+i*5,g-a-6,3,4); k.fill()
    if te: poli(k,[(x-3,g-a-4),(x+l+3,g-a-4),(x+l/2,g-a-4-l*1.1)]); k.fill()
def partida(k,x,g,w):
    cavalo(k,x+66,g,36); [pessoa(k,x+100+i*13,g,26+(i*5)%6,lanca=i%2==0) for i in range(7)]; bandeira(k,x+90,g,54); [casa(k,x+X,g,l,a,t) for X,l,a,t in((-4,24,18,14),(24,20,15,12))]; aves(k,[(x+190,g-60),(x+203,g-55),(x+214,g-62)])
def vitoria(k,x,g,w):
    poli(k,[(x+70,g),(x+100,g-12),(x+150,g-12),(x+182,g)]); k.fill(); pessoa(k,x+124,g-11,36,larg=1.1); bandeira(k,x+134,g-10,56,22); [pessoa(k,x+X,g-(4 if 84<X<170 else 0),24,lanca=True) for X in(20,34,50,66,92,156,176,192,208,226)]; [lanca(k,x+X,g,26,i) for X,i in((10,.5),(240,-.6),(80,.8))]
def derrota(k,x,g,w):
    [lanca(k,x+X,g,a,i) for X,a,i in((22,34,.2),(40,28,-.3),(58,38,.1),(188,36,.25),(206,30,-.2),(230,38,.05))]; bandeira(k,x+88,g,38,16,-1); pessoa(k,x+128,g,36,joelhos=True); [ (k.save(),k.translate(x+X,g-3),k.scale(1,.35),k.arc(0,0,9,0,7),k.restore(),k.fill()) for X in(30,70,104,160,196,222)]; aves(k,[(x+110,g-52),(x+122,g-60),(x+140,g-50),(x+154,g-58),(x+170,g-46)]); arvore(k,x+248,g,60)
def mar(k,x,g,w):
    for X,e,d in((70,1.,1),(176,1.05,-1)):
        k.save(); k.translate(x+X,g-10); k.scale(e*d,e); poli(k,[(-34,-10),(30,-10),(40,-20),(28,4),(-26,4),(-38,-18)]); k.fill(); k.rectangle(-3,-58,2.4,50); k.rectangle(14,-46,2,38); k.fill()
        for a,b,l,h in((-22,-54,36,20),(-24,-32,40,20),(6,-44,20,26)): k.move_to(a,b); k.line_to(a+l,b); k.curve_to(a+l+7,b+h*.4,a+l+4,b+h*.8,a+l,b+h); k.line_to(a,b+h); k.curve_to(a+6,b+h*.7,a+6,b+h*.3,a,b); k.fill()
        k.restore()
def cerco(k,x,g,w):
    torre(k,x+150,g,16,48); torre(k,x+224,g,18,54); k.rectangle(x+160,g-34,70,34); k.fill(); [ (k.rectangle(x+166+i*8,g-38,4,5),k.fill()) for i in range(8)]
    k.save(); k.translate(x+62,g); poli(k,[(-22,0),(-14,0),(4,-34),(0,-36)]); poli(k,[(22,0),(14,0),(-2,-34),(2,-36)]); k.fill(); k.rectangle(-26,-6,52,4); k.fill(); k.set_line_width(3); k.move_to(-26,-12); k.line_to(30,-58); k.stroke(); k.rectangle(-32,-18,12,12); k.fill(); k.restore(); k.arc(x+126,g-58,3.4,0,7); k.fill(); [pessoa(k,x+X,g,24,lanca=True) for X in(8,20,104,116,128,140)]
def tomada(k,x,g,w):
    torre(k,x+88,g,24,56); torre(k,x+140,g,24,56); k.rectangle(x+108,g-44,36,44); k.fill(); k.rectangle(x,g-32,90,32); k.rectangle(x+162,g-32,90,32); k.fill(); [ (k.rectangle(x+4+i*9,g-36,5,5),k.fill()) for i in list(range(10))+list(range(18,28))]; bandeira(k,x+100,g-70,18,18); bandeira(k,x+152,g-70,18,18)
def casamento(k,x,g,w):
    for X in(98,150): k.rectangle(x+X,g-56,5,56); k.fill()
    k.set_line_width(5); k.arc(x+126.5,g-54,26,math.pi,0); k.stroke(); pessoa(k,x+117,g,36); pessoa(k,x+137,g,34,larg=1.2); k.set_line_width(2); k.move_to(x+120,g-20); k.line_to(x+134,g-20); k.stroke(); [pessoa(k,x+X,g,22+(i*5)%7) for i,X in enumerate((14,28,42,56,72,182,196,210,226,240))]; k.set_line_width(1); k.move_to(x+4,g-70); k.curve_to(x+40,g-54,x+70,g-56,x+98,g-60); k.move_to(x+154,g-60); k.curve_to(x+184,g-56,x+214,g-54,x+248,g-70); k.stroke()
def nascimento(k,x,g,w):
    k.rectangle(x+86,g-16,80,16); k.rectangle(x+84,g-34,5,34); k.rectangle(x+164,g-24,5,24); k.fill(); k.arc(x+100,g-22,5,0,7); k.fill(); k.save(); k.translate(x+128,g-17); k.scale(1,.3); k.arc(0,0,30,0,7); k.restore(); k.fill(); k.save(); k.translate(x+112,g-24); k.scale(1,.7); k.arc(0,0,6,0,7); k.restore(); k.fill(); pessoa(k,x+66,g,36); pessoa(k,x+188,g,32,larg=1.2); k.rectangle(x+206,g-14,20,3); k.rectangle(x+210,g-24,3,10); k.fill()
def morte(k,x,g,w):
    poli(k,[(x+84,g-14),(x+168,g-14),(x+172,g),(x+80,g)]); k.fill(); k.save(); k.translate(x+126,g-17); k.scale(1,.2); k.arc(0,0,34,0,7); k.restore(); k.fill(); k.arc(x+97,g-20,4,0,7); k.fill(); k.rectangle(x+122,g-26,1.6,10); k.rectangle(x+118,g-24,9,1.4); k.fill(); [pessoa(k,x+X,g,30+(i%3)*3,joelhos=i in(2,5)) for i,X in enumerate((20,40,62,190,212,234))]; [ (k.rectangle(x+X,g-50,3,50),k.fill()) for X in(76,174)]
def traicao(k,x,g,w):
    pessoa(k,x+112,g,42,larg=1.15); pessoa(k,x+138,g,40); k.set_line_width(2.2); k.move_to(x+134,g-26); k.line_to(x+122,g-20); k.stroke(); k.set_line_width(1.4); k.move_to(x+124,g-21); k.line_to(x+115,g-18); k.stroke(); [ (k.rectangle(x+X,g-78,7,78),k.rectangle(x+X-3,g-78,13,5),k.fill()) for X in(18,54,192,228)]; k.rectangle(x,g-78,w,4); k.fill()
def dragao(k,x,g,w):
    k.save(); k.translate(x+118,g-38); k.scale(.92,.92); poli(k,[(-60,8),(-30,2),(-8,-4),(14,-4),(34,-12),(48,-22),(62,-20),(70,-13),(58,-12),(48,-10),(36,2),(18,10),(-8,10),(-34,8)]); k.fill(); poli(k,[(-6,-2),(-24,-30),(-60,-26),(-46,-18),(-52,-6),(-34,-8),(-30,4)]); poli(k,[(8,-2),(4,-32),(38,-31),(26,-22),(34,-12),(20,-12)]); k.fill(); poli(k,[(50,-22),(40,-30),(54,-24)]); k.fill(); k.restore(); [casa(k,x+X,g,l,a,t) for X,l,a,t in((150,22,14,11),(180,26,17,13),(214,20,13,10))]; [pessoa(k,x+X,g,16) for X in(16,28,44)]
def obra(k,x,g,w):
    torre(k,x+100,g,18,50); torre(k,x+136,g,18,50); k.rectangle(x+114,g-40,26,40); k.fill(); poli(k,[(x+112,g-40),(x+142,g-40),(x+127,g-70)]); k.fill(); k.set_line_width(1.6); k.move_to(x+190,g); k.line_to(x+190,g-66); k.line_to(x+158,g-58); k.line_to(x+158,g-46); k.stroke(); k.rectangle(x+152,g-46,12,8); k.fill(); [pessoa(k,x+X,g,20,False) for X in(40,58,76,206,222)]; k.rectangle(x+66,g-6,10,6); k.rectangle(x+30,g-9,9,9); k.fill()
def paz(k,x,g,w):
    pessoa(k,x+104,g,38); pessoa(k,x+146,g,38); k.set_line_width(2.4); k.move_to(x+109,g-23); k.line_to(x+141,g-23); k.stroke(); bandeira(k,x+78,g,52,16,-1); bandeira(k,x+172,g,52,16); [pessoa(k,x+X,g,24,lanca=True) for X in(20,36,52,198,214,230)]
def jura(k,x,g,w):
    k.rectangle(x+136,g-12,44,12); k.rectangle(x+168,g-52,8,52); k.fill(); pessoa(k,x+154,g-10,36,larg=1.2); k.set_line_width(1.8); k.move_to(x+148,g-34); k.line_to(x+112,g-26); k.stroke(); pessoa(k,x+108,g,38,joelhos=True); [pessoa(k,x+X,g,28,lanca=True) for X in(20,40,60,204,224,242)]
def coroa(k,x,g,w):
    poli(k,[(x+60,g),(x+76,g-10),(x+176,g-10),(x+192,g)]); k.fill(); k.rectangle(x+106,g-34,4,26); k.rectangle(x+142,g-34,4,26); k.fill(); pessoa(k,x+126,g-8,38,larg=1.3); poli(k,[(x+119,g-46),(x+133,g-46),(x+135,g-54),(x+130,g-50),(x+126,g-56),(x+122,g-50),(x+117,g-54)]); k.fill(); bandeira(k,x+90,g-8,60,18,-1); bandeira(k,x+162,g-8,60,18); [pessoa(k,x+X,g,22,joelhos=i%2==0) for i,X in enumerate((14,32,50,202,220,238))]
def adeus(k,x,g,w):
    pessoa(k,x+150,g,30); k.set_line_width(1.6); k.move_to(x+156,g-18); k.line_to(x+160,g); k.stroke(); k.arc(x+144,g-20,4.5,0,7); k.fill(); arvore(k,x+30,g,64); arvore(k,x+52,g,48); k.rectangle(x+84,g-24,3,24); k.rectangle(x+78,g-24,20,8); k.fill(); aves(k,[(x+196,g-56),(x+208,g-62),(x+218,g-54)])
def tochas(p,c,x,y,w,h): [ (ch(p,disco(x+X,y+h-54,9)&c,'ffb040',.25),ch(p,disco(x+X,y+h-54,3)&c,'fff0a0')) for X in(77,175)]
def lareira(p,c,x,y,w,h): [ (ch(p,disco(x+211,y+h-27,r)&c,'ffd070',a)) for r,a in((26,.14),(15,.2),(3,1.))]
def incendio(p,c,x,y,w,h): [ (ch(p,disco(x+X,y+h-20,r)&c,'ff9030',a)) for X in(160,192,222) for r,a in((20,.18),(11,.3),(5,.6))]
def porta_(p,c,x,y,w,h): m=ret(x+117,y+h-28,18,28)&c; ch(p,m,'ffe09a'); ch(p,disco(x+126,y+h-28,9)&c,'ffe09a'); ch(p,ret(x+124,y+h-15,4,15)&c,'140a16'); ch(p,disco(x+126,y+h-17,2)&c,'140a16')
def ondas(p,c,x,y,w,h):
    m=c&(yy>y+h*.80+np.sin(xx*.25)*1.2); ch(p,m,'14242c'); ch(p,m&((yy+np.round(np.sin(xx*.3)*1.5)).astype(int)%4==0)&(B>-.2),'4c6a70',.7)
L=[cena('a','aurora',[(.6,10,'8a80a0'),(.74,6,'5c5c80'),(.86,3,'3a3c5c')],partida,(212,30,11,'fff0c8'),(200,'f6d6a8'),'1c1a2c',31),
 cena('b','poente',[(.62,9,'6b3350'),(.76,5,'45243f')],vitoria,(124,42,22,'ffe09a'),(124,'f4b562'),'140a16',32),
 cena('c','tempestade',[(.6,8,'20303a'),(.76,5,'141f28')],derrota,None,(128,'7c989a'),'060a0e',33),
 cena('d','noite',[(.62,3,'18244e')],mar,(124,20,11,'f4f0d8'),(124,'8ea8cc'),'05060f',34,ondas),
 cena('e','forja',[(.62,7,'541a14'),(.78,4,'2c0e10')],cerco,None,(150,'f08c30'),'100608',35,fogo_),
 cena('f','dia',[(.5,12,'5a86a0'),(.66,8,'3c6478')],tomada,(212,20,9,'f4f8ec'),(126,'d4eaea'),'14202a',36,None),
 cena('g','aurora',[(.62,8,'8a80a0'),(.78,4,'5c5c80')],casamento,(126,40,16,'fff0c8'),(126,'fff0c8'),'1c1a2c',37),
 cena('h','noite',[(.0,0,'2a1a2c'),(.72,2,'1c1020')],nascimento,None,(200,'ffd070'),'0a0610',38,lareira),
 cena('i','noite',[(.6,6,'141e42'),(.78,3,'0c1430')],morte,(126,16,8,'e8f0ff'),(126,'ffd070'),'05060f',39,tochas),
 cena('j','forja',[(.7,2,'2c0e10')],traicao,None,(126,'f08c30'),'100608',40,None),
 cena('k','forja',[(.6,10,'541a14'),(.76,6,'2c0e10')],dragao,(60,20,9,'ffd070'),(180,'ff9030'),'100608',41,incendio),
 cena('l','dia',[(.54,10,'5a86a0'),(.7,6,'3c6478')],obra,(40,18,9,'f4f8ec'),(90,'d4eaea'),'14202a',42),
 cena('m','aurora',[(.6,9,'8a80a0'),(.78,5,'5c5c80')],paz,(126,34,13,'fff0c8'),(126,'fff0c8'),'1c1a2c',43),
 cena('n','poente',[(.0,0,'43264f'),(.74,2,'241a3e')],jura,None,(150,'f4b562'),'140a16',44,None),
 cena('o','aurora',[(.56,12,'b49aa4'),(.72,6,'7c7a9c')],coroa,(126,34,24,'fff0c8'),(126,'fff0c8'),'1c1a2c',45),
 cena('p','poente',[(.6,8,'7a3550'),(.76,5,'43264f')],adeus,(176,44,13,'ffe09a'),(176,'f4b562'),'140a16',46)]
_g=L[5]; _y,_x=np.mgrid[:AC,:LC]; _m=((abs(_x-126)<9)&(_y>=AC-24)&(_y<AC-2))|((_x-126)**2+(_y-(AC-24))**2<81); _g[_m,:3]=hx('ffe09a'); _p=((abs(_x-126)<3)&(_y>=AC-14)&(_y<AC-2))|((_x-126)**2+(_y-(AC-16))**2<8); _g[_p,:3]=hx('14202a')
if __name__=='__main__':
    at=Image.new('RGB',(LC*4,AC*2*8))
    for i,a in enumerate(L): at.paste(Image.fromarray(np.clip(a[...,:3],0,255).astype(np.uint8)).resize((LC*2,AC*2),Image.NEAREST),(i%2*LC*2,i//2*AC*2))
    at.save(os.path.join(RAIZ,'imagens','ui','cronica.png')); print(at.size)

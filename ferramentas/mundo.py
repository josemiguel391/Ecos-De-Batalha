"""Desenha o mundo da campanha a partir da planta (ferramentas/planta.png, o mapa que o Miguel escolheu).

Tira da planta o contorno das terras; as regiões e os rios são indicados aqui, em pixels da planta.
Escreve imagens/mundo.png, com um ponto por cada 8 passos do jogo:
    vermelho = distância à costa (128 = a linha da costa; mais = terra; cada unidade são 4 passos)
    verde    = (região + 8 se houver mata) x 15; regiões: 0 erva, 1 neve, 2 cinza, 3 areia, 4 jardim, 5 terra seca, 6 trópico, 7 estepe
    azul     = rio (128 = a margem; mais = dentro de água; cada unidade é 1 passo)
uso: python3 ferramentas/mundo.py [previa.png]
"""
import os, sys
import numpy as np, cv2

L0, L, A, P = 19200, 25600, 14400, 8     # L0: até onde vai o mundo antigo; daí para lá é a Outra Margem
E = L0 / 16000                       # as posições em baixo foram escolhidas num mundo de 16000 x 12000
W0, W, H = L0 // P, L // P, A // P
aqui = os.path.dirname(os.path.abspath(__file__))
planta = cv2.imread(os.path.join(aqui, 'planta.png')); ph, pw = planta.shape[:2]
OX, OY = 30, 22                      # canto da planta na imagem original (as coordenadas em baixo são da original)
def M(x, y): return ((x - OX) * L0 / pw, (y - OY) * A / ph)
ESC = L0 / pw

def mais(g, a, b0, b, sem):
    n = g.random((a, b0), dtype=np.float32); return np.concatenate([n, np.random.default_rng(sem + 90001 + b).random((a, b - b0), dtype=np.float32)], 1)
def ruido(escala, oitavas=4, semente=0, ganho=0.55):
    g = np.random.default_rng(semente); out = np.zeros((H, W), np.float32); amp = 1.0
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    for _ in range(oitavas):
        n = mais(g, int(A / escala) + 4, int(L0 / escala) + 4, int(L / escala) + 4, semente)
        out += amp * cv2.remap(n, xx * P / escala + 1, yy * P / escala + 1, cv2.INTER_CUBIC); amp *= ganho; escala /= 2.05
    velho = out[:, :W0]; out = out - velho.mean(); return out / velho.std()
def sinal(t): return cv2.distanceTransform(t, cv2.DIST_L2, 5) - cv2.distanceTransform(1 - t, cv2.DIST_L2, 5)

# ---------- terra e mar ----------
b = planta.astype(int); h = cv2.cvtColor(planta, cv2.COLOR_BGR2HSV)
mar = ((b[:, :, 0] - b[:, :, 2]) > 28) & (h[:, :, 0] > 84) & (h[:, :, 0] < 125) & (h[:, :, 1] > 70)
t = cv2.morphologyEx((~mar).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3)))
t[0] = t[-1] = 0; t[:, 0] = t[:, -1] = 0
sd = cv2.resize(sinal(t), (W0, H), interpolation=cv2.INTER_CUBIC) * ESC; sd = np.concatenate([sd, np.full((H, W - W0), -260, np.float32)], 1)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); X, Y = xx * P, yy * P
def ilha(px, py, rx, ry):            # terra a mais, para caber uma cidade
    global sd; rx, ry = rx * 1.15, ry * 1.15; cx, cy = M(px, py); q = np.hypot((X - cx) / rx, (Y - cy) / ry); sd = np.maximum(sd, (1 - q) * min(rx, ry))
def limpar(px, py, r):               # tirar terra
    global sd; cx, cy = M(px, py); sd = np.minimum(sd, np.hypot(X - cx, Y - cy) - r)
sd += np.where(Y > 9000, np.clip(1 - np.hypot((X - M(545, 700)[0]) / 2000, (Y - M(545, 700)[1]) / 1700), 0, 1) * 60, 0)   # os atóis um pouco mais gordos
for i in [(548, 706, 330, 270), (452, 684, 250, 210), (640, 742, 270, 200), (502, 640, 190, 150), (424, 480, 330, 330), (545, 250, 210, 190), (562, 380, 190, 170)]: ilha(*i)
def fita(pts, larg):                 # uma língua de terra ao longo de uma linha; a largura muda de ponto para ponto
    global sd; q = [M(*p) for p in pts]; m = np.full((H, W), -9e9, np.float32)
    for (a, b), l0, l1 in zip(zip(q[:-1], q[1:]), larg[:-1], larg[1:]):
        ux, uy = b[0] - a[0], b[1] - a[1]; f = np.clip(((X - a[0]) * ux + (Y - a[1]) * uy) / (ux * ux + uy * uy), 0, 1); m = np.maximum(m, (l0 + (l1 - l0) * f) * ESC - np.hypot(X - a[0] - ux * f, Y - a[1] - uy * f))
    sd = np.maximum(sd, m)
# a ilha da República quase toca no continente do nascente: entre os dois só passa o canal
fita([(545, 404), (580, 402), (612, 398), (660, 392)], [36, 30, 26, 34])
CANAL = [(588, 340), (586, 372), (581, 402), (574, 434), (570, 470)]; CANAL_L = 9.5
# ---------- a Outra Margem: um continente a nascente e as ilhas pelo caminho ----------
nova = np.full((H, W), -9e9, np.float32)
def monte(px, py, rx, ry): 
    global nova; cx, cy = M(px, py); q = np.hypot((X - cx) / rx, (Y - cy) / ry); nova = np.maximum(nova, (1 - q) * min(rx, ry))
def baia(px, py, rx, ry):
    global nova; cx, cy = M(px, py); q = np.hypot((X - cx) / rx, (Y - cy) / ry); nova = np.minimum(nova, (q - 1) * min(rx, ry))
for i in [(1275,150,1750,1450),(1240,275,1500,1500),(1290,395,1450,1500),(1225,500,1500,1250),(1290,610,1500,1350),(1235,700,1050,850)]: monte(*i)
for i in [(1165,372,850,560),(1385,300,620,760),(1385,505,560,620),(1160,620,560,520),(1210,60,520,420)]: baia(*i)
for i in [(1092,232,330,260),(1118,268,200,150),(1096,440,420,330),(1128,466,240,190),(1108,610,360,270),(1140,735,330,230),(1372,240,260,200),(1376,560,250,260),(1100,345,190,140),(1070,300,130,110),(1128,560,170,120),(1082,680,220,150),(1165,680,170,130),(1100,130,240,170),(1140,170,170,120),(1375,430,200,230),(1180,780,190,90)]: monte(*i)
nova += (ruido(1700, 4, 61, .6) * 250 + ruido(620, 4, 62, .6) * 120) * (nova > -2500); nova[:, :int(19350 / P)] = -9e9; nova = np.minimum(nova, np.minimum(np.minimum(L - 220 - X, Y - 260), A - 260 - Y) * 1.4)
sd = np.maximum(sd, nova)
sd = cv2.GaussianBlur(sd, (0, 0), 1.2) + ruido(260, 5, 3, .62) * 17
terra = (sd > 0).astype(np.uint8)
n, lab, st, _ = cv2.connectedComponentsWithStats(terra, connectivity=4)
for i in range(1, n):
    if st[i, 4] < 90: terra[lab == i] = 0
n, lab, st, _ = cv2.connectedComponentsWithStats(1 - terra, connectivity=4)
for i in range(1, n):
    if st[i, 4] < 6000: terra[lab == i] = 1
terra = (cv2.GaussianBlur(terra.astype(np.float32), (0, 0), 1.1) > .5).astype(np.uint8)
dist = sinal(terra) * P
q_ = [M(*p) for p in CANAL]; dc = np.full((H, W), 9e9, np.float32)
for a, b in zip(q_[:-1], q_[1:]):
    ux, uy = b[0] - a[0], b[1] - a[1]; f = np.clip(((X - a[0]) * ux + (Y - a[1]) * uy) / (ux * ux + uy * uy), 0, 1); dc = np.minimum(dc, np.hypot(X - a[0] - ux * f, Y - a[1] - uy * f))
no_canal = (dc < CANAL_L * ESC / 2 + 60) & (dist > -40); terra[dc < CANAL_L * ESC / 2] = 0; dist = sinal(terra) * P

# ---------- rios (da nascente à foz) ----------
RIOS = [
    ('Rio Corvo', 66, [(172,505),(205,520),(250,492),(300,482),(340,488),(372,478),(395,470)]),
    ('Rio das Cinzas', 58, [(330,330),(300,372),(318,405),(345,425),(372,440),(400,455)]),
    ('Rio Branco', 50, [(372,165),(330,185),(300,196),(285,222),(255,240)]),
    ('Rio Seco', 48, [(330,600),(352,625),(375,640),(405,650),(440,660)]),
    ('Rio Dourado', 82, [(800,468),(775,500),(745,520),(728,545),(752,570),(740,600),(700,620),(660,645),(640,672),(612,690)]),
    ('Rio Lótus', 64, [(880,150),(835,160),(798,180),(775,222),(735,240),(700,262),(672,292),(640,302)]),
    ('Rio dos Cavalos', 58, [(805,325),(775,372),(738,385),(705,412),(672,402),(645,420),(620,432)]),
    ('Rio da Aurora', 54, [(830,385),(862,420),(880,455),(912,478),(935,495)]),
    ('Rio Lilás', 62, [(1330,120),(1300,165),(1262,190),(1240,230),(1205,262),(1168,290),(1140,300)]),
    ('Rio Sem Fundo', 56, [(1330,400),(1295,440),(1262,470),(1225,488),(1180,500),(1140,512)]),
    ('Rio das Cobras', 50, [(1250,560),(1280,600),(1300,650),(1330,690),(1370,720)]),
]
def alisar(p, n=3):
    p = np.array(p, np.float32)
    for _ in range(n):
        a, c = p[:-1], p[1:]; p = np.concatenate([p[:1], np.stack([a * .75 + c * .25, a * .25 + c * .75], 1).reshape(-1, 2), p[-1:]])
    return p
rio = np.full((H, W), -128, np.float32); ouro = np.full((H, W), 9e9, np.float32)
wx, wy = ruido(420, 3, 90) * 42, ruido(420, 3, 91) * 42
for nome, larg, pts in RIOS:
    q = alisar([M(*p) for p in pts]); m = np.ones((H * 2, W * 2), np.uint8)
    cv2.polylines(m, [np.round(q / P * 2 * 16).astype(np.int32)], False, 0, 1, cv2.LINE_8, 4)
    d = cv2.resize(cv2.distanceTransform(m, cv2.DIST_L2, 5), (W, H), interpolation=cv2.INTER_AREA) * P / 2
    d = cv2.remap(d, xx + wx / P, yy + wy / P, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    if nome == 'Rio Dourado': ouro = d
    rio = np.maximum(rio, larg * 1.12 / 2 * np.clip(.4 + np.hypot(X - q[0][0], Y - q[0][1]) / 900, 0, 1) - d)

cx_, cy_ = M(581, 404); PC = (cx_, cy_); trav = (np.abs(Y - cy_) < 34) & (np.abs(X - cx_) < CANAL_L * ESC / 2 + 26) & (dist < 6); rio[trav] = 60      # aqui passa a ponte do canal
# ---------- regiões: (tipo, x, y, raio x, raio y) em pixels da imagem ----------
REG = [(1,250,110,235,118),(1,430,140,80,95),(1,90,190,80,90),(1,655,92,70,34),(1,880,108,80,30),(2,370,295,200,150),(5,290,670,240,122),(5,440,570,70,60),
       (4,760,190,270,125),(7,800,372,260,112),(3,810,600,265,150),(6,545,705,130,95),(6,645,655,42,42),(5,520,420,90,70),
       (1,1290,75,120,52),(4,1270,190,150,120),(0,1240,330,150,60),(2,1300,410,100,86),(0,1200,470,80,40),(5,1235,535,175,62),(6,1290,625,150,90),(3,1235,725,110,48),(7,1096,445,70,52),(7,1112,610,70,60),(7,1150,740,60,40),(7,1095,280,60,70),(6,1100,130,60,50)]
melhor = np.zeros((H, W), np.float32); reg = np.zeros((H, W), np.uint8)
for k, (tp, x, y, rx, ry) in enumerate(REG):
    cx, cy = M(x, y); d = 1 - ((X - cx) / rx / ESC) ** 2 - ((Y - cy) / ry / ESC) ** 2 + ruido(700, 4, 40 + k) * .10
    if tp in (6, 5) and rx < 50: d *= 4
    m = d > melhor; melhor[m] = d[m]; reg[m] = tp
# a terra queimada enche o anel de montanhas e acaba nelas
ANEL = [(291,229),(320,222),(365,216),(410,222),(452,228),(474,250),(481,280),(471,308),(465,336),(440,368),(395,372),(350,362),(310,352),(275,335),(256,305),(262,280),(276,256)]
anel = np.zeros((H, W), np.uint8); cv2.fillPoly(anel, [np.round(alisar([M(*p) for p in ANEL + ANEL[:1]], 2) / P).astype(np.int32)], 1); d_anel = sinal(anel) * P + ruido(160, 3, 78) * 9
fora_ = (reg == 2) & (d_anel <= 0) & (X < L0); reg[fora_] = np.where(Y[fora_] < M(0, 236)[1] + ruido(300, 3, 79)[fora_] * 60, 1, 0); reg[d_anel > 0] = 2
reg[no_canal & (reg != 0)] = 5; reg[(dist > -400) & (np.abs(X - M(505, 0)[0]) < 95 * ESC) & (np.abs(Y - M(0, 405)[1]) < 46 * ESC) & (reg == 0)] = 5
reg[(reg == 3) & (ouro + ruido(300, 3, 77) * 30 < 170)] = 6          # as margens verdes do Rio Dourado

im = np.dstack([np.clip(np.round(rio) + 128, 0, 255), reg * 30.0, np.clip(np.round(dist / 4) + 128, 0, 255)]).astype(np.uint8)
cv2.imwrite(os.path.join(aqui, '..', 'imagens', 'mundo.png'), im)
print('terra: %d%%' % round(100 * terra.mean()))
if len(sys.argv) > 1:
    cores = np.array([(62,122,66),(220,232,245),(76,69,70),(219,176,112),(88,153,80),(155,149,79),(70,150,70),(150,160,86)], np.uint8)
    v = cores[reg].astype(np.float32); v[terra == 0] = (34, 84, 120); v[(terra == 0) & (dist > -90)] = (70, 150, 165); v[(terra == 1) & (rio > 0)] = (50, 120, 190)
    v = v[:, :, ::-1].astype(np.uint8).copy()
    for i in range(0, L, 1000): cv2.line(v, (i // P, 0), (i // P, H), (0, 0, 0), 1); cv2.putText(v, str(i // 1000), (i // P + 2, 14), 0, .5, (255, 255, 255), 1)
    for i in range(0, A, 1000): cv2.line(v, (0, i // P), (W, i // P), (0, 0, 0), 1); cv2.putText(v, str(i // 1000), (2, i // P + 14), 0, .5, (255, 255, 255), 1)
    cv2.imwrite(sys.argv[1], v)

# ================= povoações, serras, estradas, pontes, matas e a grelha dos caminhos =================
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
C = 40; GX, GY = L // C, A // C
def em(m, x, y): return m[min(H - 1, max(0, int(y / P))), min(W - 1, max(0, int(x / P)))]
modelos = {}
import re
for l in open(os.path.join(aqui, '..', 'scripts', 'regras', 'modelos.gd')):
    k = re.match(r'\t"(\w+)": \{.*"meio": Vector2\(([-\d.]+), ([-\d.]+)\), "raio": Vector2\(([-\d.]+), ([-\d.]+)\)', l)
    if k: modelos[k[1]] = [float(v) for v in k.groups()[1:]]

# (nome, tipo, reino, x, y)   reinos: 1 Korvath 2 Skjold 3 Helara 4 Rio Dourado 5 Harmonia 6 Aldermar 7 República 8 Piratas
POV = [
    ('Torre de Aldermar','cidade',6,3500,6350), ('Guarda do Vale','vila',6,2050,7250), ('Atalaia de Ribamar','vila',6,5350,5900),
    ('Vale Fundo','aldeia',6,2700,5850), ('Ribeira','aldeia',6,4400,7650), ('Pedra Alta','aldeia',6,3300,7900), ('Ponte Velha','aldeia',6,3900,6950), ('Foz do Corvo','aldeia',6,5000,6850), ('Ilha Verde','aldeia',6,6150,7150), ('Ponta Ruiva','aldeia',6,2000,5350),
    ('Korvath','cidade',1,5600,3950), ('Cinzal','vila',1,7330,3950), ('Cova do Lobo','aldeia',1,3150,3950), ('Portão de Cinza','vila',1,5000,4850), ('Charneca','aldeia',1,4300,4500), ('Norte Velho','aldeia',1,4700,3500), ('Gralha','aldeia',1,6500,3650), ('Fojo','aldeia',1,6000,4950),
    ('Skjoldheim','cidade',2,3300,1800), ('Ravnfjord','vila',2,5950,1350), ('Hvitvik','vila',2,1100,2550), ('Ulvdal','aldeia',2,2150,1950), ('Isbre','aldeia',2,4700,1750), ('Nordvik','aldeia',2,6200,2500), ('Skarn','aldeia',2,3900,2700),
    ('Helara','cidade',3,4500,9750), ('Porto Mirtos','vila',3,6150,8550), ('Thalassa','vila',3,1900,10550), ('Olival','aldeia',3,4150,9000), ('Figueiral','aldeia',3,5300,8450), ('Vinha Alta','aldeia',3,3200,10650), ('Costa Branca','aldeia',3,5450,10000),
    ('Serenna','cidade',7,8020,6060), ('Porto Fiorino','vila',7,9750,5250), ('Basilópolis','cidade',3,9120,6000), ('Porto Lanterna','vila',7,8750,7150), ('Salinas','aldeia',7,8250,5500), ('Pescara','aldeia',7,8000,3550), ('Três Poços','aldeia',7,10900,5250),
    ('Shenhai','cidade',5,12300,3150), ('Kiyomi','vila',5,9200,2500), ('Tsurugi','vila',5,14050,2350), ('Arrozal','aldeia',5,10700,2300), ('Bambual','aldeia',5,13400,3350), ('Lótus','aldeia',5,10700,3800), ('Neve Alta','aldeia',5,9950,1350), ('Posto dos Ventos','aldeia',5,13700,5200),
    ('Nefaris','cidade',4,12200,8500), ('Kharun','vila',4,10450,10050), ('Medjara','vila',4,11700,6500), ('Sal-Amun','vila',4,14200,8450), ('Palmeiral','aldeia',4,10500,8400), ('Tamareira','aldeia',4,9500,8000), ('Duna Alta','aldeia',4,13300,9900), ('Areal','aldeia',4,11200,10750),
    ('Porto Fortuna','cidade',8,8050,10620), ('Enseada do Enforcado','vila',8,9450,11150), ('Rum Velho','aldeia',8,7350,9620), ('Ilhéu da Moeda','aldeia',8,8000,11520), ('Boca do Tubarão','aldeia',8,6560,10270),
    # a Outra Margem
    ('Porto do Meio','vila',7,17150,7050), ('Nova Serenna','cidade',7,18150,4850), ('Ulvhavn','vila',2,18950,2060), ('Forte do Fim','vila',6,18500,7700), ('Porto dos Grous','vila',5,20350,3300),
    ('Cogumelal','aldeia',5,18900,3000), ('Última Fogueira','aldeia',1,19650,5900), ('Raiz Funda','aldeia',6,18900,8650), ('Areias de Prata','aldeia',4,18960,11420), ('Porto Serpente','vila',8,20280,9880), ('Ilhéu do Farol','aldeia',7,17150,9800),
]
CAP = {1:'korvath',2:'skjoldheim',3:'helara',4:'nefaris',5:'shenhai',6:'capital',7:'serenna',8:'fortuna'}
VIL = {1:'vila_1',2:'vila_2',3:'mirtos',4:'kharun',5:'kiyomi',6:'vila_0',7:'fiorino',8:'enseada'}
ALD = {1:'aldeia_1',2:'aldeia_2',3:'aldeia_3',4:'aldeia_4',5:'aldeia_5',6:'aldeia_6',7:'aldeia_7',8:'aldeia_8'}
# quanto cada povo já cresceu: os nórdicos vivem em povoados pequenos, a República e o Império em cidades enormes
DEV = {1:.80,2:.42,3:1.05,4:1.0,5:1.35,6:1.12,7:1.3,8:.62}; CASAS = {'cidade':205,'vila':66,'aldeia':15}
VALE = {6:'nobre',1:'forja',2:'estaleiro',3:'templo',4:'celeiro',5:'mercado',7:'porto',8:'porto'}
# cordilheiras: pontos (pixels da planta original) e os passos que ficam abertos
SERRAS = [
    ('Espinha do Gigante', [(120,165),(160,140),(205,118),(250,95),(268,75)], [], 's'),
    ('Dentes do Norte', [(295,150),(320,160),(335,130)], [], 's'),
    ('Montes da Geada', [(278,232),(320,222),(365,216),(410,222),(452,228)], [(291,229,'Passo da Geada')], 's'),
    ('Dentes de Ferro', [(278,238),(274,258),(262,280),(255,302)], [(269,268,'Goela do Lobo')], 'c'), ('Muro do Nascente', [(452,228),(474,250),(481,280),(471,308),(465,336)], [(480,287,'Porta de Brasas')], 'c'),
    ('Montes de Cinza', [(248,300),(275,335),(310,352),(350,362),(395,372),(440,368),(478,350)], [(347,362,'Portão de Cinza'),(456,360,'Passo do Corvo')], 'c'),
    ('Serra do Corvo', [(330,262),(340,290)], [], 'c'), ('Serra das Brasas', [(430,255),(445,280)], [], 'c'),
    ('Serra da Fronteira', [(165,440),(190,470),(178,500)], [], 'v'),
    ('Muralha de Helara', [(210,560),(245,566),(285,572),(330,570),(375,565),(420,558),(452,548)], [(300,572,'Portas de Helara'),(398,561,'Passo das Oliveiras')], 'v'),
    ('Espinhaço', [(330,600),(300,640),(255,680),(205,700)], [(279,660,'Passo dos Pastores')], 'v'),
    ('Montes de Jade', [(690,300),(730,302),(770,300),(810,305),(850,300),(890,290)], [(750,301,'Porta de Jade'),(870,295,'Passo dos Grous')], 'v'),
    ('Muralha do Mundo', [(610,515),(650,508),(690,494),(735,472),(780,452),(825,430),(870,418),(915,408)], [(758,462,'Garganta dos Ventos'),(633,512,'Caminho das Dunas')], 'd'),
    ('Serra do Leão', [(945,375),(975,390)], [], 'd'),
    ('Montes Rubros', [(860,560),(890,600),(880,650)], [], 'd'),
    ('Costas do Dragão', [(1190,130),(1225,118),(1262,108),(1300,112),(1335,130)], [(1262,108,'Boca do Dragão')], 's'),
    ('Serra das Cinzas Frias', [(1240,372),(1275,358),(1312,352),(1345,372),(1352,405)], [(1294,355,'Passo Fumegante')], 'c'),
    ('Degraus do Gigante', [(1200,555),(1240,548),(1280,545),(1322,552)], [(1262,546,'Escada Partida')], 'v'),
]
MON = [('arvore_mae','Árvore-Mãe',2750,6550),('vulcao','Monte Brasa',5450,3300),('vulcao','Irmã Velha',6400,4250),('dragao','Ossos de Vharn',4150,4050),('farol','Farol de Ribamar',5450,7700),('farol','Farol do Fim',1950,6050),
       ('circulo','Círculo dos Reis',4650,6150),('colosso','Colosso Esquecido',12900,10350),('picos','Pilares do Céu',12900,2550),('picos',None,11500,2750),('picos',None,13100,3000),('mesas','Mesas Vermelhas',13300,8900),('mesas',None,9800,7800),('mesas',None,11700,9900),
       ('circulo','Pedras do Vento',12800,5600),('farol','Farol dos Afogados',9150,10250),('colosso','O Rei Afogado',14700,5600),
       ('vulcao','Avó Fumo',20400,6350),('picos','Pedras que Não Caem',19600,2500),('picos',None,20650,2750),('picos',None,18600,4000),('circulo','Roda dos Magos',19900,4100),('colosso','O Outro Colosso',20350,10250),('dragao','Ossos da Mãe',19900,1250),('farol','Farol do Meio',16950,6500),('mesas',None,18500,11300),('arvore_mae','Árvore-Avó',18350,8150)]
rg2 = np.random.default_rng(7)
ocup = []                                                     # (x, y, rx, ry)
def livre(x, y, rx, ry, folga=0, mar=0, rioq=0, res=None):
    for a in np.linspace(0, 6.283, 17)[:-1]:
        for f in (1.0, .55):
            u, v = x + np.cos(a) * rx * f, y + np.sin(a) * ry * f
            if not (60 < u < L - 60 and 60 < v < A - 60) or em(dist, u, v) < mar or em(rio, u, v) > -rioq: return False
    if res: rx, ry = res
    return all(np.hypot((x - o[0]) / (rx + o[2] + folga), (y - o[1]) / (ry + o[3] + folga)) > 1 for o in ocup)
def perto(x, y, rx, ry, folga, mar, rioq, ate=1400, porta=0, res=None):
    for r in range(0, ate, 40):
        for a in np.linspace(0, 6.283, max(1, r // 25) + 1)[:-1]:
            if porta and min(em(dist, x + np.cos(a) * r + d, y + np.sin(a) * r + porta + e) for d in (-60, 0, 60) for e in (30, 90, 130)) < 25: continue
            if livre(x + np.cos(a) * r, y + np.sin(a) * r, rx, ry, folga, mar, rioq, res): return x + np.cos(a) * r, y + np.sin(a) * r
    raise SystemExit('não cabe em %d,%d' % (x, y))
pov = []
for nome, tipo, reino, x, y in POV:
    x, y = x * E, y * E; casas = int(CASAS[tipo] * DEV[reino] * (1.3 if nome == 'Basilópolis' else 1)); res = 40 + 19 * np.sqrt(casas) + (30 if tipo != 'aldeia' else 20)
    mod = 'basilopolis' if nome == 'Basilópolis' else {'cidade': CAP, 'vila': VIL, 'aldeia': ALD}[tipo][reino]; _, my, rx, ry = modelos[mod]
    aq = reino == 8 or mod == 'enseada'
    X0, Y0 = perto(x, y + my, rx * (.72 if aq else 1), ry * (.72 if aq else 1), 30, 0 if aq else 25, 25, porta=0 if aq else -my, res=(res, res))
    if np.hypot(X0 - x, Y0 - my - y) > 500: print('longe:', nome, round(X0), round(Y0 - my))
    ocup.append((X0, Y0, res, res)); pov.append([nome, tipo, reino, round(X0), round(Y0 - my), mod])
def na(p, cel=False): return M(*p)
passos = []; serras = []
for nome, x, y in [(p[2], *M(p[0], p[1])) for s in SERRAS for p in s[2]]: passos.append([nome, 'passo', x, y])
for nome, pts, ps, tipo in SERRAS:
    q = np.array([M(*p) for p in pts]); seg = np.hypot(*np.diff(q, axis=0).T); tot = seg.sum(); s = 0; k = 0; dado = False
    while s <= tot:
        i = min(len(seg) - 1, int(np.searchsorted(np.cumsum(seg), s))); f = (s - (np.cumsum(seg)[i] - seg[i])) / seg[i]; x, y = q[i] + (q[i + 1] - q[i]) * min(1, f)
        g = 0 if k % 3 == 0 else (1 if k % 3 == 1 else 2); gelo = em(reg, x, y) == 1
        nomes = {'s': ['serra_4','serra_5','serra_4'], 'c': ['serra_6','serra_7','serra_6'], 'd': ['serra_9','serra_10','serra_9'], 'v': ['serra_2','serra_0','serra_2']}[tipo]
        mod = nomes[g]; _, _, rx, ry = modelos[mod]; y += rg2.uniform(-30, 30)
        if all(np.hypot(x - M(*p[:2])[0], y - M(*p[:2])[1]) > rx + 75 for p in ps) and em(dist, x, y) > 40 and livre(x, y, rx * .8, ry * .8, -40 if not serras else -45, 10, 5):
            serras.append([mod, round(x), round(y), nome if not dado and s > tot * .25 else None]); dado = dado or s > tot * .25; ocup.append((x, y, rx * .72, ry * .72))
        s += rx * 1.35; k += 1
# fechar os buracos das cordilheiras com montes pequenos (menos nos passos)
for nome, pts, ps, tipo in SERRAS:
    q = np.array([M(*p) for p in pts]); peq = {'s': 'serra_5', 'c': 'serra_8', 'd': 'serra_11', 'v': 'serra_3'}[tipo]
    for i in range(len(q) - 1):
        for f in np.arange(0, 1, 60 / np.hypot(*(q[i + 1] - q[i]))):
            x, y = q[i] + (q[i + 1] - q[i]) * f; rx, ry = modelos[peq][2:]
            if all(np.hypot(x - M(*p[:2])[0], y - M(*p[:2])[1]) > rx + 75 for p in ps) and livre(x, y, rx * .5, ry * .5, -5, 10, 5):
                serras.append([peq, round(x), round(y), None]); ocup.append((x, y, rx * .7, ry * .7))
for mod, nome, x, y in MON:
    x, y = x * E, y * E
    _, _, rx, ry = modelos[mod]; x, y = perto(x, y, rx, ry, 50, 0 if mod == 'farol' else 20, 20); serras.append([mod, round(x), round(y), nome]); ocup.append((x, y, rx, ry))

# ---------- a grelha: quanto custa andar em cada quadrado ----------
gx, gy = np.meshgrid((np.arange(GX) + .5) * C, (np.arange(GY) + .5) * C)
cd = cv2.resize(dist, (GX, GY), interpolation=cv2.INTER_AREA); cr = cv2.resize(rio, (GX, GY), interpolation=cv2.INTER_AREA)
for i in range(GY):                                            # um rio fino não pode ter buracos: conta o ponto mais molhado do quadrado
    for j in range(GX): cr[i, j] = rio[i * 5:i * 5 + 5, j * 5:j * 5 + 5].max() if cr[i, j] > -40 else cr[i, j]
bloq = np.zeros((GY, GX), bool)
for s in serras:
    _, _, rx, ry = modelos[s[0]]; bloq |= ((gx - s[1]) / rx) ** 2 + ((gy - s[2]) / ry) ** 2 < 1
for p in pov:
    _, my, rx, ry = modelos[p[5]]
    bloq |= ((gx - p[3]) / rx) ** 2 + ((gy - p[4] - my) / ry) ** 2 < 1
bloq[:1] = bloq[-1:] = True; bloq[:, :1] = bloq[:, -1:] = True
trav_g = (np.abs(gy - PC[1]) < 24) & (np.abs(gx - PC[0]) < CANAL_L * ESC / 2 + 40)
terra_g = ((cd > 6) | trav_g) & ~bloq; molhado = (cr > 0) & terra_g
def rota(custos, a, z):
    c = np.where(np.isfinite(custos), custos, 1e6)
    if not hasattr(rota, 'g') or rota.c is not custos:
        idx = np.arange(GX * GY).reshape(GY, GX); I, J, V = [], [], []
        for dy_, dx_ in ((0, 1), (1, 0), (1, 1), (1, -1)):
            a0 = idx[:GY - dy_, max(0, -dx_):GX - max(0, dx_)]; b0 = idx[dy_:, max(0, dx_):GX + min(0, dx_)]
            v = (c.flat[a0.ravel()] + c.flat[b0.ravel()]) / 2 * np.hypot(dy_, dx_); I += [a0.ravel(), b0.ravel()]; J += [b0.ravel(), a0.ravel()]; V += [v, v]
        rota.g = coo_matrix((np.concatenate(V), (np.concatenate(I), np.concatenate(J)))).tocsr(); rota.c = custos
    cel = lambda p: int(p[1] // C) * GX + int(p[0] // C)
    d, pr = dijkstra(rota.g, indices=cel(a), return_predecessors=True); k = cel(z)
    if d[k] > 9e5: return None
    out = [k]
    while out[-1] != cel(a): out.append(pr[out[-1]])
    return [((i % GX + .5) * C, (i // GX + .5) * C) for i in out[::-1]]
def porta(p): return (p[3], p[4] + 45)
def de(nome): return next(p for p in pov if p[0] == nome)
ruidoc = cv2.resize(ruido(500, 3, 55), (GX, GY))
LIG = '''Torre de Aldermar>Ponte Velha>Ribeira>Pedra Alta>Guarda do Vale>Vale Fundo>Torre de Aldermar|Vale Fundo>Ponta Ruiva|Torre de Aldermar>Atalaia de Ribamar|Ponte Velha>Foz do Corvo|Torre de Aldermar>Portão de Cinza>Korvath>Norte Velho>Skarn>Skjoldheim
Korvath>Gralha>Cinzal|Gralha>Fojo>Portão de Cinza|Portão de Cinza>Charneca>Norte Velho|Charneca>Cova do Lobo>Skarn|Fojo>Atalaia de Ribamar|Skjoldheim>Ulvdal>Hvitvik|Skjoldheim>Isbre>Ravnfjord|Isbre>Nordvik
Pedra Alta>Olival>Helara>Vinha Alta>Thalassa|Ribeira>Figueiral>Porto Mirtos|Figueiral>Helara>Costa Branca
Serenna>Basilópolis>Porto Fiorino>Três Poços>Medjara>Nefaris|Porto Fiorino>Lótus>Shenhai|Lótus>Arrozal>Kiyomi|Arrozal>Neve Alta|Shenhai>Bambual>Tsurugi|Bambual>Posto dos Ventos>Medjara|Porto Lanterna>Tamareira>Palmeiral>Kharun>Areal>Duna Alta>Nefaris|Nefaris>Sal-Amun|Palmeiral>Nefaris|Porto Lanterna>Porto Fiorino
Ulvhavn>Cogumelal>Nova Serenna>Porto dos Grous|Cogumelal>Porto dos Grous|Nova Serenna>Última Fogueira>Forte do Fim>Raiz Funda>Porto Serpente|Raiz Funda>Areias de Prata'''
estr = []; usado = np.zeros((GY, GX), bool)
for ramo in LIG.replace('\n', '|').split('|'):
    ns = ramo.split('>')
    for a, z in zip(ns, ns[1:]):
        cu = np.where(terra_g, 1.6 + .35 * ruidoc.clip(-1, 1) + 3.0 * (cd < 60) + 26.0 * molhado, np.inf); cu[usado & terra_g] = np.where(molhado, 1.0, .75)[usado & terra_g]
        pa, pz = de(a), de(z)
        for p in pov:                                          # a rua que sai da porta
            cx, cy = int(p[3] // C), int((p[4] + 45) // C); cu[cy:cy + 2, cx] = 1
        r = rota(cu, porta(pa), porta(pz))
        if r is None: print('sem estrada', a, z); continue
        for x, y in r: usado[int(y // C), int(x // C)] = True
        for (x, y), (u, v_) in zip(r, r[1:]):                  # sem passar em diagonal por cantos tapados
            if x != u and y != v_:
                k = (int(y // C), int(u // C)) if terra_g[int(y // C), int(u // C)] else (int(v_ // C), int(x // C)); usado[k] = True
        q = np.array([(pa[3], pa[4] + 6)] + r + [(pz[3], pz[4] + 6)], np.float32); q = cv2.approxPolyDP(q.reshape(-1, 1, 2), 26, False).reshape(-1, 2); estr.append([(int(u), int(v)) for u, v in q])
# pontes: onde uma estrada atravessa o rio
pontes = []
for e in estr:
    e = alisar(e, 2)
    pts = np.concatenate([np.linspace(a, z, max(2, int(np.hypot(*(z - a)) / 6)), endpoint=False) for a, z in zip(e[:-1], e[1:])]); v = [em(rio, *p) > 0 for p in pts]; i = 0
    while i < len(v):
        if v[i]:
            j = i
            while j < len(v) and v[j]: j += 1
            m = pts[(i + j) // 2]; d = pts[min(len(pts) - 1, j + 3)] - pts[max(0, i - 3)]
            if all(np.hypot(m[0] - o[0], m[1] - o[1]) > 170 for o in pontes): pontes.append([m[0], m[1], float(np.arctan2(d[1], d[0])), float(np.hypot(*d)) + (44 if np.hypot(m[0] - PC[0], m[1] - PC[1]) < 200 else 0)])
            i = j
        i += 1
NPONTE = iter(['Ponte dos Reis','Ponte do Corvo','Ponte das Runas','Ponte do Ferro','Ponte Branca','Ponte do Lobo','Ponte da Vinha','Ponte de Jade','Ponte Dourada','Ponte dos Cavalos','Ponte do Sal','Ponte da Aurora','Ponte do Meio','Ponte Torta','Ponte dos Grous','Ponte da Areia','Ponte Nova','Ponte Longa','Ponte da Feira','Ponte Velha','Ponte da Bruma'])
for p in pontes: passos.append(['Ponte dos Dois Mares' if np.hypot(p[0] - PC[0], p[1] - PC[1]) < 200 else next(NPONTE, 'Ponte'), 'ponte', p[0], p[1]])
for nome, x, y in [('Estreito de Serenna',6500,5750),('Goela do Norte',8000,2650),('Recife dos Enforcados',8700,9650),('Boca do Delta',9000,10450),('Canal Verde',5550,7600),('Porta do Sul',7100,8600),('Mar do Meio-Dia',16300,5600),('Garganta das Ilhas',17600,8700)]:
    x, y = x * E, y * E
    passos.append([nome, 'estreito', x, y])
for i_, nome in ((1, 'Canal de Serenna'),): passos.append([nome, 'canal', *M(585, 380)])
# ---------- matas: espalhadas por ruído, longe de cidades e estradas ----------
estrada_px = np.ones((H, W), np.uint8)
for e in estr: cv2.polylines(estrada_px, [np.round(alisar(e, 2) / P * 16).astype(np.int32)], False, 0, 1, cv2.LINE_8, 4)
de_estr = cv2.distanceTransform(estrada_px, cv2.DIST_L2, 5) * P
PLANO = {'cidade': ['mercado','templo','quartel','forja','celeiro','nobre'], 'vila': ['mercado','templo','quartel','forja','celeiro'], 'aldeia': ['celeiro']}
# ================= as cidades crescem =================
import urbes, base64, struct
PLANO_P = ['porto', 'estaleiro']
mar_g = (cd < -28) & ~bloq; _, labm = cv2.connectedComponents(mar_g.astype(np.uint8), connectivity=4); mar_g = labm == np.bincount(labm[mar_g]).argmax()
def leitor(campo_, x0, y0): return lambda x, y: cv2.remap(campo_, ((x + x0) / P).astype(np.float32), ((y + y0) / P).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
estr_l = [alisar(e, 2) for e in estr]; cidade_g = np.zeros((GY, GX), bool); corr = np.zeros((GY, GX), bool); URB = []; zona_px = np.zeros((H, W), np.uint8)
for i, p in enumerate(pov):
    d = np.where(mar_g, np.hypot(gx - p[3], gy - p[4]), 9e9); k = np.unravel_index(d.argmin(), d.shape); lim = {'cidade': 620, 'vila': 520, 'aldeia': 380}[p[1]]
    p.append((int(gx[k]), int(gy[k])) if d[k] < lim else None); n_c = int(CASAS[p[1]] * DEV[p[2]] * (1.3 if p[0] == 'Basilópolis' else 1)); q_ = list(PLANO[p[1]])
    if p[2] == 2 and p[1] == 'cidade': q_.remove('nobre')
    if p[6]: q_ += PLANO_P if p[1] != 'aldeia' else ['porto']
    elif p[1] == 'aldeia' and (VALE[p[2]] == 'forja' or i % 3 == 0): q_.append('forja')
    _, my, rx, ry = modelos[p[5]]
    u = urbes.crescer(100 + i, p[2], p[1], n_c, (my, rx, ry), leitor(dist, p[3], p[4]), leitor(rio, p[3], p[4]), [e - (p[3], p[4]) for e in estr_l], (p[6][0] - p[3], p[6][1] - p[4]) if p[6] else None, q_, 3 if p[0] == 'Basilópolis' else p[1] != 'aldeia' and p[2] != 8); URB.append(u)
    z, R_ = u['zona']; n_ = z.shape[0]; ch = u['cheio']
    for a in range(int((p[4] - R_) // C), int((p[4] + R_) // C) + 1):
        for b in range(int((p[3] - R_) // C), int((p[3] + R_) // C) + 1):
            if not (0 <= a < GY and 0 <= b < GX): continue
            y0, x0 = int((a * C - p[4] + R_) // 5), int((b * C - p[3] + R_) // 5); jan = np.s_[max(0, y0):max(0, y0 + 8), max(0, x0):max(0, x0 + 8)]
            if ch[jan].size and (ch[jan].mean() > .30 or (p[1] != 'aldeia' and z[jan].mean() > .5)) and not usado[a, b] and not (abs(gx[a, b] - p[3]) < 60 and 0 < gy[a, b] - p[4] < 90): cidade_g[a, b] = True
    if p[6]:                                                  # da praça ao cais fica sempre uma rua aberta
        for f in np.linspace(0, 1, 60):
            a, b = int((p[4] + 45 + (p[6][1] - p[4] - 45) * f) // C), int((p[3] + (p[6][0] - p[3]) * f) // C); cidade_g[a:a + 2, b:b + 2] = False; corr[a, b] = True
    ys, xs = np.nonzero(z | cv2.dilate(ch.astype(np.uint8), np.ones((9, 9))).astype(bool)); zona_px[np.clip(((ys * 5 + p[4] - R_) / P).astype(int), 0, H - 1), np.clip(((xs * 5 + p[3] - R_) / P).astype(int), 0, W - 1)] = 1
    print('%-22s casas %3d/%3d  distritos %d/%d  portas %d  docas %d' % (p[0], u['casas100'], n_c, len(u['lotes']), len(q_), len(u['portas']), len(u['docas'])))
zona_px = cv2.morphologyEx(zona_px, cv2.MORPH_CLOSE, np.ones((5, 5))); d_urb = cv2.distanceTransform(1 - zona_px, cv2.DIST_L2, 5) * P
corr = cv2.dilate(corr.astype(np.uint8), np.ones((2, 2))) > 0; bloq = (bloq & ~corr) | cidade_g; terra_g = (terra_g & ~cidade_g) | (corr & (cd > 6)); molhado = molhado & terra_g
# os campos de cultivo, fora das muralhas
LAV = []
for i, p in enumerate(pov):
    if em(reg, p[3], p[4]) in (1, 2) or p[2] == 8: continue
    quer_ = {'cidade': 5, 'vila': 3, 'aldeia': 2}[p[1]]; R_ = URB[i]['zona'][1]
    for _ in range(260):
        if quer_ == 0: break
        a, d = rg2.uniform(0, 6.283), rg2.uniform(.5, 1.25) * R_ + 60; x, y = p[3] + np.cos(a) * d, p[4] + np.sin(a) * d; rx, ry = rg2.uniform(95, 180), rg2.uniform(70, 120)
        if not (200 < x < L - 200 and 200 < y < A - 200): continue
        if all(em(dist, x + dx * rx, y + dy * ry) > 45 and em(rio, x + dx * rx, y + dy * ry) < -20 and em(d_urb, x + dx * rx * .7, y + dy * ry * .7) > 24 for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1))) and all(np.hypot((x - o[0]) / (rx + o[2]), (y - o[1]) / (ry + o[3])) > .95 for o in LAV) and all(np.hypot((x - o[0]) / (rx + o[2]), (y - o[1]) / (ry + o[3])) > 1 for o in ocup[len(pov):]): LAV.append((x, y, rx, ry)); quer_ -= 1
quer = np.array([.30, .12, -.10, -1.1, .10, -.12, .75, -.62], np.float32); quer2 = np.array([.12, .12, -.02, -.55, .40, .85, .75, .10], np.float32)
campo = ruido(620, 5, 21, .6) * .62 + ruido(2300, 3, 22) * .5 + cv2.GaussianBlur(np.where(X > L0, quer2[reg], quer[reg]), (0, 0), 12) + .55 * np.exp(-(np.maximum(0, -rio) / 260) ** 2) * (reg != 6)
campo -= 1.6 * np.exp(-(np.maximum(0, de_estr - 25) / 45) ** 2) + 2.5 * np.exp(-(np.maximum(0, dist - 10) / 35) ** 2)
for o in ocup[len(pov):] + LAV: campo -= 4 * (np.hypot((X - o[0]) / (o[2] + 30), (Y - o[1]) / (o[3] + 30)) < 1)
campo -= 4 * (d_urb < 40)
floresta = ((campo > .62) & (rio < -14) & (terra == 1)).astype(np.uint8); floresta = cv2.morphologyEx(floresta, cv2.MORPH_OPEN, np.ones((5, 5)))
n, lab, st, _ = cv2.connectedComponentsWithStats(floresta, connectivity=4)
for i in range(1, n):
    if st[i, 4] < 90: floresta[lab == i] = 0
n, lab, st, _ = cv2.connectedComponentsWithStats(floresta, connectivity=4); fl = []
for i in sorted(range(1, n), key=lambda i: -st[i, 4])[:90]:
    d = cv2.distanceTransform((lab == i).astype(np.uint8), cv2.DIST_L2, 5); k = np.unravel_index(d.argmax(), d.shape); fl.append([int(k[1] * P), int(k[0] * P), None])
im[:, :, 1] = (reg + 8 * floresta) * 15; cv2.imwrite(os.path.join(aqui, '..', 'imagens', 'mundo.png'), im)
NMATA = {0:['Mata do Lobo','Bosque Velho','Mata da Coruja','Mata Negra','Bosque do Corvo'],1:['Mata das Runas','Pinhal Branco','Bosque Mudo'],2:['Floresta de Korvath','Ramos Mortos'],4:['Bosque das Mil Flores','Mata das Lanternas','Jardim do Imperador','Bosque dos Grous'],5:['Ciprestal','Bosque das Musas'],3:['Oásis de Sal'],6:['Selva dos Papagaios'],7:['Mata do Falcão']}
for f in fl:
    l = NMATA.get(int(em(reg, f[0], f[1])), [])
    if l: f[2] = l.pop(0)
fl = [f for f in fl if f[2]]
col = []
for k_ in range(1500):
    x, y = (rg2.uniform(300, L0 - 300) if k_ < 900 else rg2.uniform(L0 + 300, L - 300)), rg2.uniform(300, A - 300); rx, ry = rg2.uniform(170, 260), rg2.uniform(100, 160)
    if em(dist, x, y) > 200 and livre(x, y, rx, ry, 10, 60, 40): col.append([round(x), round(y), round(rx), round(ry), round(rg2.uniform(-.3, .3), 2), round(rg2.uniform(.5, .95), 2)]); ocup.append((x, y, rx, ry))
    if len(col) >= 84: break
# ---------- grelha final ----------
def elipses(ls):
    m = np.zeros((GY, GX), bool)
    for f in ls:
        c, z = np.cos(f[4]), np.sin(f[4]); dx_, dy_ = gx - f[0], gy - f[1]; m |= ((dx_ * c + dy_ * z) / f[2]) ** 2 + ((-dx_ * z + dy_ * c) / f[3]) ** 2 < 1
    return m
cu = np.where(terra_g, 34, 0); mata = (cv2.resize(floresta.astype(np.float32), (GX, GY), interpolation=cv2.INTER_AREA) > .5) & terra_g; cu[mata] = 64; cu[usado & terra_g] = 20
passa = np.zeros((GY, GX), bool)
for x, y, a, n_ in pontes:
    al = np.abs((gx - x) * np.cos(a) + (gy - y) * np.sin(a)); de_ = np.abs(-(gx - x) * np.sin(a) + (gy - y) * np.cos(a)); passa |= (al < n_ * .5 + 70) & (de_ < 34)
cu[molhado & ~passa] = 0; cu[passa & ~bloq & ((cd > 0) | trav_g)] = 20
mar_g = (cd < -28) & ~bloq
_, lab = cv2.connectedComponents((cu > 0).astype(np.uint8), connectivity=4); _, labm = cv2.connectedComponents(mar_g.astype(np.uint8), connectivity=4)
maior = np.bincount(labm[mar_g]).argmax(); mar_g = labm == maior
band = mar_g * 1 + (usado & terra_g) * 2 + mata * 4 + (molhado & (cu > 0)) * 8 + cv2.dilate(bloq.astype(np.uint8), np.ones((7, 7))) * 16 + ((cd <= 6) & ~mar_g & ~bloq & (cd > -70)) * 64
# (a grelha escreve-se depois do relevo, para saber onde o chão é escarpado)
print('povoações %d, portos %d, montes %d, estradas %d, pontes %d, matas %d, colinas %d' % (len(pov), sum(p[6] is not None for p in pov), len(serras), len(estr), len(pontes), len(fl), len(col)))
print('bocados de terra por reino:', {p[0]: int(lab[min(GY - 1, int((p[4] + 85) // C)), int(p[3] // C)]) for p in pov if p[1] == 'cidade'})

# ---------- ruínas e marcos ----------
MNOMES = ['torre','templo','aqueduto','cemiterio','naufragio','mina','estatua','atalaia','acampamento','fonte','arco','farolim','pedras']
PORREG = {0:[0,2,3,6,7,8,9,12,5,0,8],1:[12,8,0,3,5,9],2:[0,3,5,7,8],3:[6,10,1,8,2,5,10],4:[9,12,6,8,9,7],5:[1,10,2,1,6,8],6:[4,8,9,0],7:[7,8,12,3,6,10]}
NRUINA = {'torre':['Torre do Rei Louco','Torre Partida','Torre das Gralhas','Torre Sem Porta'],'templo':['Templo da Lua Cega','Templo do Primeiro Fogo','Casa das Sete Colunas'],'cemiterio':['Campa dos Capitães','Cemitério dos Juramentos','Vala dos Mil'],'mina':['Mina do Anão Mudo','Mina das Velas','Poço Fundo'],'naufragio':['Naufrágio da Condessa','O Casco do Rei','Naufrágio da Santa Fé'],'arco':['Arco dos Vencidos','Arco da Rainha'],'fonte':['Fonte das Runas','Fonte Sem Sede'],'estatua':['O Gigante Caído','A Rainha Decapitada'],'aqueduto':['Aqueduto dos Velhos'],'pedras':['As Sete Irmãs','Pedras do Juramento']}
MARCO = []; pr = [(x, y) for _, _, x, y in passos]
for t_ in range(9000):
    if len(MARCO) >= 160: break
    x, y = (rg2.uniform(200, L0 - 200) if t_ < 6500 and len(MARCO) < 120 else rg2.uniform(L0 + 200, L - 200)), rg2.uniform(200, A - 200); d = em(dist, x, y); rgx = int(em(reg, x, y)); praia = 6 < d < 34
    if d < 6 or (d < 90 and not praia) or em(rio, x, y) > -50 or em(floresta, x, y) or em(d_urb, x, y) < 170: continue
    if x > L0 and rgx in (5, 7) and not praia: k = [[3, 3, 0, 3, 12, 8, 6], [4, 9, 8, 12, 0]][rgx == 7][int(rg2.integers(5))]; PR2 = True
    else: PR2 = False
    if not PR2: k = 4 if praia else PORREG[rgx][int(rg2.integers(len(PORREG[rgx])))]
    if ((k == 4) != praia and not PR2) or (praia and sum(m[0] == 4 for m in MARCO) > 14): continue
    if any(np.hypot(x - m[1], y - m[2]) < 620 for m in MARCO) or not livre(x, y, 50, 36, 10, 0 if praia else 40, 20) or em(de_estr, x, y) < (90 if k == 2 else 55) or any(np.hypot((x - o[0]) / o[2], (y - o[1]) / o[3]) < 1.3 for o in LAV): continue
    MARCO.append([k, x, y, None])
for m in MARCO:
    l = NRUINA.get(MNOMES[m[0]], [])
    if l and em(de_estr, m[1], m[2]) < 1600: m[3] = l.pop(0)
for m in MARCO: m[0] += urbes.MARCOS
for y in (376, 431): x = np.interp(y, [b for a, b in CANAL], [a for a, b in CANAL]); serras.append(['comporta', round(M(x, 0)[0]), round(M(0, y)[1]), None])
print('campos %d, marcos %d, ruínas com nome %d' % (len(LAV), len(MARCO), sum(m[3] is not None for m in MARCO)))
# as zonas de comércio: nome, x, y, raio, riqueza, se é no mar, e para onde escorre o comércio
ZON = [('Canal de Serenna',582,404,60,9,1,[]),('Mar do Meio',545,325,75,6,1,[0]),('Goela do Norte',545,205,70,5,1,[1]),('Mar das Velas',520,505,85,7,1,[0]),('Golfo de Ribamar',432,452,55,5,1,[3]),('Recife dos Enforcados',535,620,80,5,1,[3]),('Boca do Delta',615,680,55,6,1,[5,3]),('Costa dos Mirtos',465,600,55,4,1,[3]),
       ('Mar Gelado',375,75,95,3,1,[2]),('Costa de Jade',950,265,70,6,1,[10]),('Baía dos Ventos',975,440,70,4,1,[11]),('Costa do Leão',975,620,80,4,1,[6]),('Baía de Aldermar',190,425,70,4,1,[13]),('Mar dos Vinhedos',150,600,85,4,1,[7]),
       ('Vale do Corvo',290,440,85,5,0,[4]),('Terras de Cinza',380,300,90,4,0,[1,14]),('Planalto dos Cavalos',760,385,95,4,0,[0]),('Vale Dourado',745,575,85,6,0,[6]),('Mil Flores',800,225,95,7,0,[2,9]),('Vinhas de Helara',330,640,80,4,0,[7]),
       ('Mar da Outra Margem',1060,330,70,6,1,[9]),('Ilhas do Caminho',1062,560,75,5,1,[11]),('Bosque Lilás',1255,215,85,7,0,[20]),('Fim das Terras',1240,640,90,5,0,[21])]

def V(x, y): return 'Vector2(%g, %g)' % (round(x), round(y))
with open(os.path.join(aqui, '..', 'scripts', 'regras', 'geografia.gd'), 'w') as f:
    f.write('class_name Geografia\nextends RefCounted\n## Onde fica cada coisa no mundo. Gerado por ferramentas/mundo.py: não mexer à mão.\n\nconst LARG := %d.0\nconst ALT := %d.0\n\nconst POVOACOES := [\n' % (L, A))
    for n_, t_, r_, x, y, m_, c_ in pov: f.write('\t{"nome": "%s", "tipo": "%s", "lado": %d, "x": %d.0, "y": %d.0, "modelo": "%s"%s%s},\n' % (n_, t_, r_, x, y, m_, ', "capital": true' if m_ == 'capital' else '', ', "cais": %s' % V(*c_) if c_ else ''))
    f.write(']\n\n## As matas estão na imagem do mundo; aqui ficam só os nomes.\nconst MATAS := [\n'); [f.write('\t{"x": %d.0, "y": %d.0, "nome": "%s"},\n' % tuple(c)) for c in fl]
    f.write(']\n\nconst PAISAGEM := [\n'); [f.write('\t{"m": "%s", "x": %d.0, "y": %d.0%s},\n' % (*s[:3], ', "nome": "%s"' % s[3] if s[3] else '')) for s in serras]
    f.write(']\n\nconst ESTRADAS := [\n'); [f.write('\t[%s],\n' % ', '.join(V(*p) for p in e)) for e in estr]
    f.write(']\n\n## Pontes: meio, ângulo da estrada e comprimento.\nconst PONTES := [\n'); [f.write('\t{"x": %d.0, "y": %d.0, "ang": %.3f, "comp": %d.0},\n' % tuple(p)) for p in pontes]
    f.write(']\n\n## Os sítios apertados do mundo: passos de montanha, pontes e estreitos.\nconst PASSOS := [\n'); [f.write('\t{"nome": "%s", "tipo": "%s", "x": %d.0, "y": %d.0},\n' % tuple(p)) for p in passos]
    f.write(']\n\n## Campos de cultivo: x, y, raio x, raio y.\nconst LAVOURAS: Array[Vector4] = [\n'); [f.write('\tVector4(%d, %d, %d, %d),\n' % tuple(o)) for o in LAV]
    f.write(']\n\n## Ruínas e marcos: "p" é a peça (pecas.gd). As que têm nome podem ser exploradas.\nconst MARCOS := [\n'); [f.write('\t{"p": %d, "x": %d.0, "y": %d.0%s},\n' % (*m[:3], ', "nome": "%s"' % m[3] if m[3] else '')) for m in MARCO]
    f.write(']\n\n## Zonas de comércio: "liga" diz para que zonas escorre a riqueza.\nconst ZONAS := [\n'); [f.write('\t{"nome": "%s", "x": %d.0, "y": %d.0, "raio": %d.0, "valor": %d.0, "mar": %s, "liga": %s},\n' % (z[0], *M(z[1], z[2]), z[3] * ESC, z[4], 'true' if z[5] else 'false', z[6])) for z in ZON]
    f.write(']\n\nconst RIOS := [\n'); [f.write('\t{"nome": "%s", "x": %d.0, "y": %d.0},\n' % (r[0], *M(*r[2][len(r[2]) // 2]))) for r in RIOS]; f.write(']\n')

with open(os.path.join(aqui, '..', 'scripts', 'regras', 'urbes.gd'), 'w') as f:                # a planta de cada cidade, em bytes (ver planta.gd)
    b64 = lambda b: base64.b64encode(b).decode(); f.write('class_name Urbes\nextends RefCounted\n## A planta de cada povoação, pela ordem de Geografia.POVOACOES. Gerado por ferramentas/urbes.py: não mexer à mão. Lê-se com planta.gd.\n\nconst U := [\n')
    for p, u in zip(pov, URB):
        pc = b''.join(struct.pack('<hhHBB', round(x), round(y), k, o, 0) for k, x, y, o in u['pecas']); ru = b''.join(struct.pack('<hhh', len(r), l, o) + b''.join(struct.pack('<hh', round(x), round(y)) for x, y in r) for r, l, o in u['ruas'])
        f.write('\t{"p": "%s", "r": "%s", "c": "%s", "a": "%s", "d": {%s}, "raio": %d.0},\n' % (b64(pc), b64(ru), b64(b''.join(struct.pack('<hh', *map(int, q)) for q in u['chao'])), b64(b''.join(struct.pack('<hh', *map(int, q)) for q in u['arv'])), ', '.join('"%s": %s' % (k, V(*v)) for k, v in u['lotes'].items()), u['zona'][1]))
    f.write(']\n')

# ================= relevo: serras esculpidas pela chuva, ribeiros, crateras =================
import subprocess, tempfile
R = 5; RW, RH = L // R, A // R
def gr(m, inter=cv2.INTER_CUBIC): return cv2.resize(m.astype(np.float32), (RW, RH), interpolation=inter)
ry_, rx_ = np.mgrid[0:RH, 0:RW].astype(np.float32); RX, RY = rx_ * R, ry_ * R
def ruidor(escala, oit, sem, g=.5, crista=False):
    q = np.random.default_rng(sem); out = np.zeros((RH, RW), np.float32); amp = 1; tot = 0; peso = 1
    for _ in range(oit):
        n = mais(q, int(A / escala) + 5, int(L0 / escala) + 5, int(L / escala) + 5, sem); v = cv2.remap(n, RX / escala + 1, RY / escala + 1, cv2.INTER_CUBIC)
        if crista: v = (1 - np.abs(2 * v - 1)) ** 2 * peso; peso = np.clip(v * 1.6, 0, 1)
        out += v * amp; tot += amp; amp *= g; escala /= 2.03
    return out / tot
dr = gr(dist); rr_ = gr(rio); rgr = cv2.resize(reg, (RW, RH), interpolation=cv2.INTER_NEAREST)
cad = np.zeros((RH, RW), np.float32)                           # as cordilheiras: uma lomba larga ao longo da linha, aberta nos passos
tx, ty = (ruidor(700, 3, 5) - .5) * 420, (ruidor(700, 3, 6) - .5) * 420
for nome, pts, ps, tipo in SERRAS:
    m = np.ones((RH // 2, RW // 2), np.uint8); cv2.polylines(m, [np.round(np.array([M(*p) for p in pts]) / R / 2 * 16).astype(np.int32)], False, 0, 1, cv2.LINE_8, 4)
    d = cv2.resize(cv2.distanceTransform(m, cv2.DIST_L2, 5), (RW, RH), interpolation=cv2.INTER_LINEAR) * R * 2
    d = cv2.remap(d, rx_ + tx / R, ry_ + ty / R, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); k = np.exp(-(d / 330) ** 2)
    for px, py, _ in ps: cx, cy = M(px, py); k *= 1 - .9 * np.exp(-(((RX - cx) / 210) ** 2 + ((RY - cy) / 330) ** 2))
    cad = np.maximum(cad, k)
asp = np.array([.42, 1.0, .75, .55, .62, .85, .25, .5], np.float32); aspr = cv2.GaussianBlur(asp[rgr], (0, 0), 40)
crista = ruidor(1500, 7, 11, .52, True); macio = ruidor(2200, 4, 12)
alto = np.clip(dr / 900, 0, 1) ** .6 * 14 + cad * (45 + 90 * crista) + aspr * (np.clip(crista - .15, 0, 1) * 125 + macio * 22)
for cx, cy, r in [(a * E, b * E, c * 1.1) for a, b, c in [(5450,3300,330),(6400,4250,260),(4800,4350,210),(6000,4500,190),(6750,3500,230),(4350,3950,180),(5150,4500,150),(4750,3700,170),(5850,5050,170),(6900,4350,170),(4000,3500,140),(20400,6350,330),(19700,5500,190),(20900,5700,170),(20050,6950,180)]]:      # crateras na terra queimada
    q = np.hypot(RX - cx, (RY - cy)) / r + (ruidor(160, 3, int(cx)) - .5) * .35; alto = np.maximum(alto, 0) + np.where(q < 1, 62 * np.exp(-((q - .42) / .16) ** 2) - 20 * (q < .3), 62 * np.exp(-((q - .42) / .45) ** 2))
j4 = (rgr == 4) & (RY > 2900 * E) & (RX > 10900 * E) & (RX < 13300 * E) | (rgr == 4) & (RX > L0); bol = ruidor(230, 2, 31); alto += cv2.GaussianBlur(j4.astype(np.float32), (0, 0), 25) * np.clip(bol - .5, 0, 1) * 95   # montes redondos do jardim
liso = np.zeros((RH, RW), np.float32)                          # as cidades, as estradas e os rios assentam em chão manso
liso = np.maximum(liso, np.exp(-cv2.resize(d_urb.astype(np.float32), (RW, RH)) / 70))
de_r = cv2.resize(de_estr.astype(np.float32), (RW, RH)); liso = np.maximum(liso, .8 * np.exp(-(de_r / 60) ** 2)); vale = np.exp(-(np.maximum(0, -rr_) / 150) ** 2)
base = np.clip(dr / 900, 0, 1) ** .6 * 14 + macio * 6
alto = alto.astype(np.float32); alto = alto * (1 - .88 * liso) + base * .88 * liso; alto = alto * (1 - .8 * vale) + (np.clip(dr / 900, 0, 1) * 8) * .8 * vale
alto = np.where(dr > 0, np.maximum(alto * np.clip(dr / 60, .15, 1), .3), -4).astype(np.float32)
with tempfile.TemporaryDirectory() as t_:
    exe = os.path.join(t_, 'erosao.exe'); subprocess.run(['gcc', '-O3', '-march=native', '-ffast-math', '-w', '-o', exe, os.path.join(aqui, 'erosao.c'), '-lm'], check=True)
    alto.tofile(t_ + '/a'); subprocess.run([exe, str(RW), str(RH), '9600000', t_ + '/a', t_ + '/b', t_ + '/c'], check=True)
    hh = np.fromfile(t_ + '/b', np.float32).reshape(RH, RW); caudal = np.fromfile(t_ + '/c', np.float32).reshape(RH, RW)
hs = cv2.GaussianBlur(hh, (0, 0), .7); sx = cv2.Sobel(hs, cv2.CV_32F, 1, 0, scale=1 / 8); sy = cv2.Sobel(hs, cv2.CV_32F, 0, 1, scale=1 / 8)
luz = (sx * .82 + sy * .45) / np.sqrt(1 + .10 * (sx * sx + sy * sy)); cav = hs - cv2.GaussianBlur(hs, (0, 0), 9)
g_ = cv2.cvtColor(planta, cv2.COLOR_BGR2GRAY).astype(np.float32); alta = g_ - cv2.GaussianBlur(g_, (0, 0), 7); alta[mar] = 0; alta = np.concatenate([alta, np.zeros((ph, round(pw * (L - L0) / L0)), np.float32)], 1)      # o relevo que já vinha desenhado na planta
alta = cv2.resize(alta, (RW, RH), interpolation=cv2.INTER_CUBIC) * np.clip(dr / 60, 0, 1)
sombra = 128 + np.tanh(luz * .42) * 92 + np.clip(cav, -9, 9) * 3.4 + np.clip(alta, -40, 40) * 1.0 * (1 - .6 * liso)
sombra = np.where(dr > -10, sombra, 128)
ca = cv2.GaussianBlur(np.log1p(caudal), (0, 0), .8); rib = np.clip((ca - np.where(rgr == 3, 5.6, np.where(rgr == 2, 5.2, 3.75))) * 95, 0, 255) * (dr > 25) * (de_r > 14) * (liso < .93)
decl = np.sqrt(sx * sx + sy * sy); rocha = np.clip((decl - 1.0) * 95 + np.clip(hs - 48, 0, 60) * 1.8, 0, 255) * (dr > 20) * np.clip(1.25 - 1.6 * liso, 0, 1)
cv2.imwrite(os.path.join(aqui, '..', 'imagens', 'relevo.png'), np.dstack([rocha, rib, np.clip(sombra, 0, 255)]).astype(np.uint8))       # vermelho = luz, verde = ribeiros, azul = rocha à vista

escarpa = (cv2.resize(rocha.astype(np.float32), (GX, GY), interpolation=cv2.INTER_AREA) > 60) & (cu > 20); cu[escarpa] += 14; band = band + escarpa * 32
cv2.imwrite(os.path.join(aqui, '..', 'imagens', 'caminhos.png'), np.dstack([band, np.minimum(lab, 255), cu]).astype(np.uint8))   # vermelho = custo x 20, verde = bocado de terra, azul = marcas

# ---------- a vista do mundo inteiro (4800 x 3600), nas cores do jogo ----------
TONS = np.array([[(58,92,58),(80,118,62),(108,140,72),(142,168,90)],[(120,146,182),(178,202,224),(222,236,246),(255,255,255)],[(44,38,42),(70,62,64),(94,82,78),(130,110,96)],[(160,112,72),(206,158,96),(230,190,122),(248,222,162)],[(52,98,62),(74,126,70),(102,150,80),(150,184,104)],[(108,110,58),(146,144,74),(180,170,96),(212,200,132)],[(48,112,62),(68,148,72),(104,178,84),(160,206,106)],[(120,112,58),(160,148,74),(192,176,96),(222,206,134)]], np.float32)
VW, VH = 6400, 3600
for n_ in 'alto crista macio hh hs caudal sx sy luz cav aspr cad RX RY rx_ ry_ tx ty dr rr_ base bol liso vale ca decl alta j4 k q nova wx wy campo de_r'.split(): globals().pop(n_, None)
import gc; gc.collect()
lv = cv2.resize(sombra.astype(np.float32), (VW, VH), interpolation=cv2.INTER_AREA); rv = cv2.resize(rocha.astype(np.float32), (VW, VH), interpolation=cv2.INTER_AREA); bv = cv2.resize(rib.astype(np.float32), (VW, VH), interpolation=cv2.INTER_AREA)
jx, jy = [(np.random.default_rng(q).random((VH // 4 + 1, VW // 4 + 1)) - .5) ** 3 * 8 * 70 for q in (3, 4)]; yv, xv = np.mgrid[0:VH, 0:VW]; gv = reg[np.clip((yv / 2 + np.kron(jy, np.ones((4, 4)))[:VH, :VW] / 2).astype(int), 0, H - 1), np.clip((xv / 2 + np.kron(jx, np.ones((4, 4)))[:VH, :VW] / 2).astype(int), 0, W - 1)]; gv0 = cv2.resize(reg, (VW, VH), interpolation=cv2.INTER_NEAREST); m = (gv == 2) != (gv0 == 2); gv[m] = gv0[m]; dv = cv2.resize(dist, (VW, VH), interpolation=cv2.INTER_LINEAR); wv = cv2.resize(rio, (VW, VH), interpolation=cv2.INTER_LINEAR)
bay = np.tile(np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]]) / 16 - .5, (VH // 4, VW // 4)); niv = np.clip(np.floor((lv - 62) / 36 + bay * .9), 0, 3).astype(int)
ALEM = xv * 4 > L0 + 100                                       # a Outra Margem tem as suas cores
TONS2 = TONS.copy(); TONS2[0] = [(38,74,78),(56,100,98),(76,124,116),(104,154,136)]; TONS2[4] = [(72,54,96),(100,78,126),(128,102,154),(164,140,184)]; TONS2[2] = [(36,34,50),(54,50,70),(74,70,92),(108,104,126)]; TONS2[3] = [(136,136,146),(174,174,180),(202,202,202),(236,236,230)]; TONS2[5] = [(24,34,40),(36,50,54),(50,66,66),(72,88,82)]; TONS2[7] = [(188,132,128),(218,164,150),(240,196,176),(255,228,206)]; TONS2[6] = [(34,76,70),(48,102,88),(68,130,104),(110,168,126)]
tela = TONS[gv, niv]; tela[ALEM] = TONS2[gv[ALEM], niv[ALEM]]
ROC = np.array([(70,60,62),(108,94,88),(150,134,118),(196,182,160)], np.float32); m = (rv + bay * 90 > 128) & (gv != 1); t3 = np.array([[1, 1, 1], [1, 1, 1], [.62, .62, .62], [1.12, .92, .72], [1, 1, 1], [1, 1, 1], [1, 1, 1], [1, 1, 1]], np.float32); tela[m] = ROC[niv[m]] * t3[gv[m]]
matav = cv2.resize(floresta, (VW, VH), interpolation=cv2.INTER_NEAREST); cop = rg2.random((VH // 5 + 1, VW // 5 + 1)).astype(np.float32)
yy4, xx4 = np.mgrid[0:VH, 0:VW]; lin = yy4 // 4; xs4 = xx4 + (lin % 2) * 2; cx4, cy4 = xs4 % 5 - 2, yy4 % 4 - 2; folha = np.where(cx4 + cy4 < -1, 3, np.where(cx4 + cy4 < 1, 2, np.where(cx4 + cy4 < 3, 1, 0)))
ARV = np.array([[(26,58,44),(40,84,48),(66,118,56),(110,154,70)],[(24,56,58),(38,82,70),(96,136,130),(226,240,248)],[(26,20,28),(44,34,40),(66,52,54),(92,74,68)],[(54,70,34),(86,104,44),(122,140,58),(170,182,84)],[(120,58,90),(190,104,138),(236,160,186),(255,214,226)],[(26,62,44),(42,88,50),(70,116,58),(108,146,76)],[(24,70,48),(40,104,52),(76,142,60),(140,186,80)],[(40,70,40),(64,98,48),(96,128,60),(140,162,80)]], np.float32)
m = (matav == 1) & (np.kron(cop, np.ones((5, 5)))[:VH, :VW] > .05); rosa = (np.sin((xx4 * 4 / 410 + 1.3).astype(np.float32)) + np.sin((yy4 * 4 / 330 + .7).astype(np.float32)) + np.sin(((xx4 + yy4) * 4 / 270).astype(np.float32))) > .1; gb = np.where((gv == 4) & ~rosa, 0, gv); fo_ = np.clip(folha + (niv > 2) * 1 - (niv < 1) * 1, 0, 3); tela[m] = ARV[gb[m], fo_[m]]
ARV2 = ARV.copy(); ARV2[0] = [(24,68,76),(38,100,104),(56,138,132),(110,190,170)]; ARV2[4] = [(82,40,108),(124,68,160),(170,106,206),(220,176,238)]; ARV2[6] = [(20,64,66),(36,96,92),(58,132,112),(120,184,140)]; ARV2[2] = [(40,56,120),(70,100,190),(120,160,236),(200,226,255)]; ARV2[5] = [(14,24,32),(24,42,50),(36,60,64),(66,88,86)]; ARV2[7] = [(150,60,90),(216,96,116),(240,140,110),(255,206,190)]; ARV2[3] = [(60,120,130),(90,168,170),(140,212,206),(214,246,240)]
m &= ALEM; tela[m] = ARV2[gv[m], fo_[m]]; del fo_; m2 = np.roll(matav, (3, 3), (0, 1)).astype(bool) & (matav == 0) & (dv > 10); tela[m2] *= .72
tela[(bv + bay * 60 > 105) & (gv != 1)] = (84, 142, 168); tela[(bv + bay * 60 > 105) & (gv == 1)] = (150, 190, 218); tela[wv > -4] = (58, 98, 112); tela[wv > 0] = (62, 128, 168)
prof = -dv + (cv2.resize(ruido(260, 4, 71), (VW, VH)) * 26 + bay * 40); MAR = np.array([(132,204,196),(84,166,176),(52,124,150),(38,94,130),(30,74,110),(25,60,94)], np.float32); tela_m = MAR[np.digitize(prof, [22, 70, 150, 300, 560])]
a_ = dv <= 0; tela[a_] = tela_m[a_]; tela[(dv > 0) & (dv < 16)] = (226, 206, 150); tela[(dv <= 0) & (dv > -7)] = (236, 248, 244)
e4 = lambda q: np.round(np.array(q) / 4 * 16).astype(np.int32); tela = tela.astype(np.uint8).copy()
for e in estr: cv2.polylines(tela, [e4(alisar(e, 2))], False, (96, 70, 48), 3, cv2.LINE_8, 4)
for e in estr: cv2.polylines(tela, [e4(alisar(e, 2))], False, (206, 176, 122), 1, cv2.LINE_8, 4)
from PIL import Image
tela = Image.fromarray(tela)
PC_ = [[int(v) for v in l.strip(' \t[],\n').split(',')] for l in open(os.path.join(aqui, '..', 'scripts', 'regras', 'pecas.gd')) if l.startswith('\t[')]; ATL = Image.open(os.path.join(aqui, '..', 'imagens', 'pecas.png')); MOD_ = open(os.path.join(aqui, '..', 'scripts', 'regras', 'modelos.gd')).read()
from PIL import ImageDraw
def colar(im_, x, y, f_): q_ = im_.resize((max(1, round(im_.width * f_)), max(1, round(im_.height * f_))), Image.LANCZOS); tela.paste(q_, (round(x), round(y)), q_)
def pe_(m): k = re.search(r'"%s": \{"pe": Vector2\((\d+), (\d+)\)' % m, MOD_); return int(k[1]), int(k[2])
todas = [(s[2], 's', s) for s in serras] + [(p[4], 'p', i) for i, p in enumerate(pov)] + [(k[2], 'm', k) for k in MARCO]
for _, q, s_ in sorted(todas, key=lambda k: k[0]):
    if q == 's': im_ = Image.open(os.path.join(aqui, '..', 'imagens', s_[0] + '.png')).convert('RGBA'); a, b = pe_(s_[0]); f_ = .25 * (1.0 if s_[0].startswith('serra') or s_[0] == 'comporta' else 1.45); colar(im_, s_[1] / 4 - a * f_, s_[2] / 4 / 2 * 2 - b * f_, f_)
    elif q == 'm': c = PC_[s_[0]]; colar(ATL.crop((c[0], c[1], c[0] + c[2], c[1] + c[3])), s_[1] / 4 - c[4] * .3, s_[2] / 4 - c[5] * .3, .3)
    else:                                                    # a cidade desenha-se em grande e só depois encolhe
        p, u = pov[s_], URB[s_]; R_ = u['zona'][1] + 20; g = Image.new('RGBA', (2 * R_, 2 * R_ + 260)); oy = R_ + 260; dr_ = ImageDraw.Draw(g); im_ = Image.open(os.path.join(aqui, '..', 'imagens', p[5] + '.png')).convert('RGBA'); a, b = pe_(p[5])
        cor = [(150,128,96),(92,82,84),(170,150,122),(186,170,140),(206,176,124),(150,140,112),(150,132,100),(200,188,164),(176,140,92)][p[2]]
        if p[1] != 'aldeia': dr_.polygon([(x + R_, y + oy) for x, y in u['chao'].tolist()], fill=cor + (150,))
        for r_, l_, o_ in u['ruas']:
            if o_ <= 100: dr_.line([(x + R_, y + oy) for x, y in r_.tolist()], fill=tuple(int(v * .86) for v in cor) + (255,), width=int(l_))
        ps = [(y, 'c', x, k) for k, x, y, o_ in u['pecas'] if o_ <= 100] + [(y + 6, 'c', x, urbes.pid(p[2], q)) for q, (x, y) in u['lotes'].items()] + [(0, 'n', 0, 0)]
        for y, t_, x, k in sorted(ps):
            if t_ == 'n': g.alpha_composite(im_, (R_ - a, max(0, oy - b)))
            else: c = PC_[k]; g.alpha_composite(ATL.crop((c[0], c[1], c[0] + c[2], c[1] + c[3])), (max(0, round(R_ + x - c[4])), max(0, round(oy + y - c[5]))))
        colar(g, p[3] / 4 - R_ / 4, p[4] / 4 - oy / 4, .25)
tela.save(os.path.join(aqui, '..', 'imagens', 'vista.png'))
if len(sys.argv) > 1:
    v = cv2.imread(sys.argv[1]); e_ = lambda x, y: (int(x / P), int(y / P))
    v[floresta == 1] = (30, 80, 20)
    for s in serras: cv2.ellipse(v, e_(s[1], s[2]), (int(modelos[s[0]][2] / P), int(modelos[s[0]][3] / P)), 0, 0, 360, (90, 90, 110), -1)
    for e in estr: cv2.polylines(v, [np.round(np.array(e) / P).astype(np.int32)], False, (60, 100, 170), 2)
    for p in pov: cv2.ellipse(v, e_(p[3], p[4]), (int(modelos[p[5]][2] / P), int(modelos[p[5]][3] / P)), 0, 0, 360, (40, 40, 230), 2); cv2.putText(v, p[0], (int(p[3] / P) - 30, int(p[4] / P)), 0, .45, (255, 255, 255), 1); 
    for p in pov:
        if p[6]: cv2.circle(v, e_(*p[6]), 4, (0, 255, 255), -1)
    for p in passos: cv2.circle(v, e_(p[2], p[3]), 7, (255, 0, 255), 2)
    cv2.imwrite(sys.argv[1], v)

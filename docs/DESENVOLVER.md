# Echoes of Battle (Ecos de Batalha): para quem desenvolve

Quem só quer jogar encontra tudo no [README](../README.md).

Batalhas em tempo real com pausa, em pixel art e vista inclinada. Ganha quem quebra a moral do outro,
não quem mata mais: flancos, terreno, cansaço e o general contam mais do que os números.

Já há batalhas em terra e no mar, cercos e assaltos a muralhas, e uma campanha num mundo aberto com cidades por distritos.

## Lançar uma versão

O GitHub verifica as regras em cada mudança no `main`. Para lançar uma versão nova, muda-se o número em `project.godot` (`config/version`) e em `export_presets.cfg` (`file_version` e `product_version`). Se ainda não houver uma versão com esse número, o GitHub faz os ficheiros de Windows e Linux e publica-os em Releases.

## Abrir o projeto no Godot

1. Precisa do **Godot 4.4 ou mais recente** (versão normal, não a ".NET").
2. Abre o Godot → **Importar** → escolhe o ficheiro `project.godot` desta pasta → **Importar e editar**.
   Da primeira vez demora uns segundos a importar as fontes. Se perguntar por converter o projeto para uma versão mais nova, aceita.
3. Carrega em **F5** (ou no botão ▶ em cima à direita).

Não é preciso instalar mais nada.

## Como se joga

| | |
|---|---|
| Clique esquerdo | escolhe uma unidade · arrastar escolhe várias · duplo clique: todas do mesmo tipo |
| Clique direito no chão | marchar para lá · **arrastar**: põe-nas em linha, viradas para onde arrastas |
| Clique direito num inimigo | atacar · duplo clique com o direito: a correr |
| Shift | junta a ordem às anteriores |
| Z X C V | formação: linha, parede de escudos, quadrado, cunha |
| Q · E | postura defensiva · agressiva (outra vez para voltar à normal) |
| F · Shift F | atacar o inimigo mais perto (ou o que está debaixo do rato) · carregar a correr |
| B · N | dar a volta e atacar de flanco · recuar sem virar costas |
| T · R · Y | parar · correr · arqueiros: suster o fogo |
| F1 a F10 | os poderes dos companheiros |
| Espaço | começar / pausa (em Marechal não se dão ordens em pausa) |
| 1 a 9 · Tab | escolher a unidade com esse número · a seguinte |
| + · − | velocidade da batalha |
| Roda do rato | aproximar e afastar |
| W A S D, setas, botão do meio | mover a câmara |
| H · Esc | ajuda · largar a escolha / menu de pausa |
| F11 · M · F12 | ecrã inteiro · som ligado/desligado · mostrar imagens por segundo |
| K | ligar/desligar a cor da hoste aos pés de cada soldado |

Nas **Opções** (menu principal ou pausa) escolhe-se a língua (o jogo abre em inglês; também há português), o volume do som e se o rato nas bordas do ecrã move a câmara; também lá estão os controlos.

## Campanha (o mundo de Vharn)

No menu, **Nova campanha**. Começas com dez companheiros e uma bolsa pequena, à porta de uma aldeia. Dois continentes, ilhas, oito reinos (Aldermar, Korvath, Skjold, Helara, Rio Dourado, Harmonia Eterna, a República de Serenna e a República dos Corsários) e bandos de salteadores.

- **W A S D** levam a companhia, e o tempo só anda enquanto ela anda (`Mapa._sozinho`). Clique direito no chão para andar, numa povoação para lá ir, em alguém para ir atrás. Espaço pausa, 1/2/3 muda a velocidade. **M** (ou a roda do rato até ao fim) mostra o mundo inteiro com as rotas de comércio.
- Nas povoações alista-se gente, compra-se barato para vender caro noutro reino, arranjam-se trabalhos e, nos portos, navios. Paga-se soldo todos os dias.
- Com navios que cheguem para todos, embarca-se em qualquer praia. No mar as batalhas são entre navios: abalroar, abordar, atirar de longe, e navios de fogo. O vento conta.
- **Distritos:** cada cidade tem os seus (mercado, templo, quartel, forja, celeiro, porto, estaleiro, bairro nobre), de nível 0 a 3, todos à vista no mapa. As cidades crescem para fora das muralhas quando prosperam. Nas terras que forem tuas, és tu que constróis (duplo clique para governar de longe).
- **Cercos:** na janela de uma cidade, "Cerco": faz escadas, aríete e trabucos, espera pela fome ou assalta. No assalto só se entra pela porta, pelas escadas e pelas brechas. Se te cercarem uma terra, escolhes o que sacrificar.
- **Assaltos:** a muralha tem volume e é diferente em cada povo. O aríete anda até à porta e arromba-a, a torre e as escadas encostam e a tropa sobe, os trabucos atiram pedras e abrem mais uma brecha.
- **Vida na cidade** (duplo clique numa cidade tua, "Daily life"): a Grande Fogueira ao meio e três anéis de lotes. Constróis, distribuis gente, juntas comida e lenha para o inverno, decides casos, fazes promessas. Se a zanga chegar ao fim, perdes a cidade.
- **Trabalhos, cartas, poderes, crónica e passagens** (0.8): as regras estão em trabalhos.gd, cartas.gd, poderes.gd, cronica.gd e comercio.gd (`embarcar`). O que o jogador tem em mãos junta-se em objetivos.gd, e o tutorial está em guia.gd (mapa) e aulas.gd (primeira batalha). O ritmo da batalha é `Campo.RITMO`.
- **A estrada, o rival e a fogueira** (0.9): `estrada.gd` tem as cenas à beira do caminho (as que estão no mapa em `m.beira`, a que decorre em `m.cena`; enquanto há cena o tempo não passa), os duelos e quem persegue a companhia. `rival.gd` é o Valdemar Corvo e `acampamento.gd` as noites. Uma cena nova é uma entrada em `Estrada.C`, um ramo em `Estrada.cena()` e o desenho em `Gente.CENAS`. Quem mostra é `painel_cena.gd`. `direcoes.gd` explica como se chega aos sítios e `pessoas.gd` é quem fala em cada povoação.
- **Quem anda no mapa:** `gente.gd` (só se vê, não muda regras). Os campos longe das terras saem de `ferramentas/fazer_quintas.gd`, que se corre depois de `mundo.py`; a cor das leiras está em `lavoura.gdshaderinc`, usada no mapa e no campo de batalha.
- **Estandarte:** `brasao.gd` pinta-o, `painel_brasao.gd` é a oficina. A cor das túnicas troca-se no `nitido.gdshader` (batalha) e em `Brasao.vestir` (mapa): tudo o que for do azul da companhia muda.
- **Ritmo do mapa:** um dia inteiro são 15 minutos: dez de dia (5h às 21h) e cinco de noite (`Mapa.RITMO`). Os sistemas que contam horas (cercos, saques, feridas, tempo que faz) andam `Mundo.VIDA` vezes mais depressa do que o relógio, e `Mundo.MARCHA` mantém o passo da companhia no ecrã. Quem mexer num, tem de acertar os outros. O dragão só acorda com `Dragao.chamar`, depois de cumprir `Dragao.condicoes`.
- **Veteranos** (0.10): `veteranos.gd` tem os nomes, as feridas, as peças, as alcunhas e o luto; vivem em `Mundo.vets` e agarram-se a uma unidade pelo `uid`. Na batalha vão em `Unidade.vets`, quem decide se caem é `Batalha._perigo`, e o boneco de cada um faz-se em `Lutador.cel_vet`. O retrato monta-se em `rosto.gd` com as camadas de `ferramentas/moldes/veteranos.py`.
- **Noite e emboscadas** (0.10): `cen["noite"]`, `cen["emboscada"]` (o lado que ataca) e `cen["fogos"]`. `Batalha._ver_no_escuro` diz quem se vê (`Unidade.oculta`), `_acordar` e `_dar_alarme` tratam do acampamento a dormir. A IA não vê os escondidos. A luz das tochas é pintada em `olhar.gdshader`.
- **Lama** (0.10): `terreno.lamas` são elipses como as matas; `Mundo.encharcado` diz quanta há e `Cenarios._lamacal` põe-na no campo. `Batalha._atolar` prende os cavalos.
- **Torneios** (0.10): `torneio.gd` tem a lista, as três voltas e o prémio; a justa joga-se em `painel_cena.gd`. O teste de tudo isto é `noite_teste.gd`.
- **Relações entre reinos** (0.11): `relacoes.gd` guarda em `Mundo.entre` as razões de cada par, os tratados e o estado das guerras. As guerras só se abrem e fecham por `Relacoes.guerra` e `Relacoes.paz`; `Mundo.guerras` continua a ser a lista rápida. O teste é `relacoes_teste.gd`.
- **Música** (0.11): `musica.gd` escolhe a peça e faz as passagens. As peças estão em `musica/` e fazem-se com `ferramentas/musica/tocar.py`, que precisa das amostras VSCO 2 CE e VCSL (variável `AMOSTRAS`). As de batalha têm duas camadas do mesmo comprimento: a `_b` sobe com `Campo.luta`.
- **Monstros** (0.12): `colossos.gd` diz quem são, quanto custam e o golpe normal; `especiais.gd` tem o ataque especial de cada um (preparar, ir, acontecer, recompor-se). Pintam-se em `ferramentas/moldes/monstros.py`, a 104x80, e aumentam-se ao dobro. `bichos.py` junta a folha `imagens/colossos.png` (16 poses por linha) e pinta o canhão e os magos. Regras do desenho: sem contorno preto, sombra a puxar para azul ou roxo, uma só cor viva em cada um. O teste é `criaturas_teste.gd`.
- **Feitiços** (0.12): `magia.gd`. O que está a cair ou a arder anda em `Batalha.feiticos`.
- **Covis** (0.12): `covis.gd`. O que se fez em cada um fica em `m.gloria["covis"]`.
- **Domar ou matar** (0.13): as provas estão em `Covis.PROVAS`, os troféus em `trofeus.gd` (entram em `Saber.ef`) e o rasto em `m.gloria["rasto"]`. Uma besta sozinha leva `cacado` (`Covis.CACADO`): apanha mais e bate menos. Mede-se com `scripts/testes/bestas_medir.gd`: 150 homens com arqueiros devem ganhar pelo menos 5 em 6.
- **Protetores** (0.13): `protetores.gd`. O estado de cada um fica em `m.gloria["protetores"]`. O que lhe aconteceu na batalha lê-se em `ficou`; o que faz quando a cidade cai decide-se em `conquistada`.
- **Contas** (0.13): `contas.gd`. Quem mexe em `eu.ouro` chama antes `Contas.por("motivo")`; a mudança é apanhada no próprio `Hoste.ouro`. Os soldos (folga de três dias e escala com o tamanho) estão em `Comercio.soldos`. Para medir o ouro ao longo dos dias: `scripts/testes/equilibrio.gd` (`DIAS`, `VIDA`, `LENTO`). O teste é `ouro_teste.gd`.
- **Vidas** (0.12): `vidas.gd` tem as vidas, os capítulos, a idade e quem herda. `m.pessoa` é quem manda agora; `m.antes`, quem já mandou. Vazia quer dizer campanha livre.
- **Sons das cenas e vozes dos monstros** (0.12.1): `ferramentas/sons_cenas.py`. Cada plano ouve o sítio, o tempo e quem lá está; `som` junta outros.
- **Cenas curtas** (0.12): `conto.gd`. Cada plano é um lugar de `imagens/lugares` (feitos em `ferramentas/moldes/lugares.py`), um texto, o ar e quem lá está.
- **A Outra Margem** (0.12): tudo o que está a leste de `TerrenoMundo.ALEM`. Usa os mesmos números de região com outras cores (`tons.gdshaderinc`), outras árvores (`COPAS_ALEM` em `mapa.gd`) e outras coisas pelo chão. Na região 5 (Penumbra) nunca é dia.
- **Fronteiras:** `python3 ferramentas/fronteiras.py` dá cada quadrado do mapa à povoação mais perto a pé. Quem manda nela manda no quadrado, por isso as fronteiras mudam com as guerras.
- **Saber** (F4): três árvores (técnica, cultura, governo). **Leis** (F5): aguentar, e depois ordem ou fé. **Heróis** (F1): os dez companheiros têm nome, feitio e três habilidades, e podem governar cidades.
- **Eleições em Serenna:** compra votos nos cinco bairros e chega a doge. **Cartas de corso:** Porto Fortuna paga por cada navio do reino que escolheres.
- **Defesa:** quando cercam uma cidade tua, podes comandar a muralha do lado de dentro. Há caldeirões de óleo por cima das passagens (tecla G ou clique).
- **Histórias, família, espiões e glória:** missoes.gd, dinastia.gd, espias.gd e vitoria.gd. O dragão está em dragao.gd (no mapa) e fera.gd (na batalha). Os primeiros passos do jogador novo estão em guia.gd.
- **Maravilhas:** uma por cidade grande, depois de aprender "Architects". Vê-se no mapa.
- **Estações e desastres:** um ano tem 48 dias; no inverno a neve pega no chão. De longe a longe há terramotos, vagas de frio, cheias, e o Monte Brasa entra em erupção (só mexe na terra queimada).
- **Zonas de comércio** (tecla M): a riqueza escorre de zona para zona até ao Canal de Serenna. Contam os portos, os mercados, as feitorias que abrires e os navios parados na zona. O canal cobra portagem, e fecha-se a quem estiver em guerra com o dono.
- **Monumentos e ruínas:** parar junto de um monumento dá uma bênção por uns dias; as ruínas com nome podem ser revistadas uma vez.
- **Diplomacia:** ofertas, paz comprada, alianças, traições. Ou jura serviço a um reino: as guerras dele passam a ser tuas, paga-te por dia e pode dar-te uma aldeia. Os reinos têm hostes, fazem guerra e paz, e tomam cidades secundárias uns aos outros.
- Passos de montanha, pontes e estreitos são os sítios por onde tudo passa: é lá que esperam bandidos e piratas, e os campos de batalha são apertados a condizer.
- O tempo muda (chuva, trovoada, neve, nevão, areia, cinza, nevoeiro) e mexe no andar, na vista, nas flechas e nas cargas.

O mundo é feito por `python3 ferramentas/mundo.py` a partir de `ferramentas/planta.png` (o mapa escolhido pelo Miguel): costas, regiões, relevo escavado pela chuva (`erosao.c`), estradas, pontes, canal, ruínas e a grelha dos caminhos. As cidades crescem em `ferramentas/urbes.py`, presas às estradas, à costa e aos rios, com peças soltas (`pecas.c`) que ficam num atlas (`imagens/pecas.png`). Escreve `imagens/mundo.png`, `relevo.png`, `caminhos.png`, `vista.png`, `scripts/regras/geografia.gd` e `scripts/regras/urbes.gd`. Correr primeiro `gerar_imagens.py`, porque o mundo usa as medidas das peças.

A interface tem três estilos, e cada um quer dizer uma coisa: **crónica** (pergaminho) é o mapa e as pessoas, **vitral** é o que fica para sempre (saber, leis, glória, grandes notícias) e **salão** (couro e ferro) é a guerra. Quem constrói um painel chama primeiro `Tema.usar("cronica")`, `"vitral"` ou `"salao"`. As imagens estão em `imagens/ui` e saem de `python3 ferramentas/moldes/gerar_moldes.py` (precisa de numpy, scipy, Pillow e cairocffi); os retratos saem de `retratos.py` e as miniaturas das histórias de `cenas.py`. Para refazer só uma peça: `gerar_moldes.py fitas "fino('salao')"`.

As cidades, os monumentos, as serras e os navios são construídos em cubinhos por programas em C (`capital.c`, `cidades.c`, `monumentos.c`, `serras.c`, `navios.c`, com peças comuns em `obra.h`) e fotografados em pixel art com `python3 ferramentas/gerar_imagens.py`. O dragão é modelado à parte em `dragao.c` e sai de `python3 ferramentas/gerar_dragao.py`; as miniaturas da crónica saem de `ferramentas/moldes/cronica.py`. Os bonecos de cada reino saem de `scripts/testes/fazer_folhas.gd`.

## O que está onde

```
project.godot              configuração do projeto
cenas/principal.tscn       a única cena: Jogo > Campo + Interface
scripts/
  regras/                  AS REGRAS. Não sabem nada de ecrãs; podem correr sem janela.
    tipos.gd                 os números de cada tropa (homens, ataque, moral, velocidade...)  ← afinar aqui
    cenarios.gd              os três campos, as hostes e as dificuldades                       ← e aqui
    batalha.gd               a simulação: movimento, combate, moral, flechas, fugas
    ia.gd                    o general do computador
    terreno.gd, unidade.gd, ordem.gd, contacto.gd, tipo_unidade.gd
  jogo/                    O QUE SE VÊ.
    principal.gd             menu → instruções → batalha → resultado; guarda a crónica
    campo.gd                 a câmara, o desenho do campo e o rato → ordens
    tropa.gd                 cada soldado como boneco: escolhe um par, golpeia, apara, cai, foge
    lutador.gd               os bonecos da batalha: 36 poses em três vistas (imagens/luta, feitas por scripts/testes/fazer_lutadores.gd)
    figuras.gd               os bonecos do mapa e as peças de roupa, em mapas de texto   ← mudar o aspeto aqui
    chao.gd + chao.gdshader  o chão: erva, colinas, mata, rio
    interface.gd             menu, painéis, ajuda, resultado
    som.gd                   ambiente, barulho da luta, trompas
    tema.gd, icones.gd       os três estilos (cores, fontes, molduras) e os ícones
    moldura.gd, quadro.gd    a janela em livro ou em vitral, e as áreas pintadas à mão
    pecas_ui.gd              lacres, medalhas, retratos, iniciais, barras, botões
  testes/                  ferramentas para quem desenvolve (não fazem parte do jogo)
sons/                      os sons. O ambiente é síntese (ferramentas/gerar_sons.py); o corpo a corpo é montado de gravações CC0 (ferramentas/montar_sons.py, correr depois). Troca um .wav pelo teu com o mesmo nome.
fontes/                    Uncial Antiqua, Almendra, Alegreya, Texturina, Grenze Gotisch e Alegreya Sans, todas OFL
                           os ícones da interface são de game-icons.net (CC BY 3.0): autores em fontes/CREDITOS-ICONES.txt
docs/design.md             o documento de design do jogo inteiro
```

## Experimentar mudanças sem jogar

Com o Godot na linha de comandos (em Windows, o caminho completo para o `.exe` do Godot em vez de `godot`):

```
godot --headless --path . -s res://scripts/testes/simular.gd -- 10
```
corre pequenas experiências com as regras e depois 10 batalhas por campo e dificuldade com o computador nos dois lados.
Serve para ver se uma mudança nos números desequilibrou alguma coisa. `-- 0` corre só as experiências pequenas.

```
godot --headless --path . -s res://scripts/testes/ingenuo.gd
```
mostra o que acontece a um jogador que só escolhe tudo e manda atacar.

```
godot --headless --path . -s res://scripts/testes/ver_figuras.gd -- C:\uma\pasta
```
guarda uma folha com todos os bonecos ampliados.

```
godot --path . -- --fotos C:\uma\pasta --roteiro tudo
```
joga sozinho e guarda uma imagem de cada ecrã (roteiros: `tudo`, `chao`, `batalha`, `rato`, `medir`).

## Onde fica guardada a crónica

As últimas batalhas (e o eco que cada uma deixou no campo) ficam em `cronica.json` na pasta de dados do jogo:
em Windows, `%APPDATA%\Godot\app_userdata\Ecos de Batalha\`. Apagar esse ficheiro limpa a crónica.

## O que ainda não tem

Fim da campanha, a vida dentro da cidade ao estilo Frostpunk (leis, frio, gente a trabalhar) e as fações Ordem Sagrada e Conselho dos Artífices.

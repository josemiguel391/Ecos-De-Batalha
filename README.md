# Ecos de Batalha — protótipo 1 (a batalha)

Batalhas em tempo real com pausa, em pixel art e vista inclinada. Ganha quem quebra a moral do outro,
não quem mata mais: flancos, terreno, cansaço e o general contam mais do que os números.

Isto é a primeira iteração do jogo: **só a batalha**. Mapa, batedores, cerco e fações vêm depois.

## Jogar a versão mais recente (sem Godot)

Em cada mudança, o GitHub faz sozinho a versão de Windows.
Vai a **Releases** (coluna da direita da página do repositório) → **Última versão** → descarrega
`Ecos-de-Batalha-Windows.zip`, descomprime e abre `Ecos de Batalha.exe`.
Se o Windows avisar que não conhece o programa: "Mais informações" → "Executar assim mesmo".

## Abrir o projeto no Godot

1. Precisa do **Godot 4.4 ou mais recente** (versão normal, não a ".NET").
2. Abre o Godot → **Importar** → escolhe o ficheiro `project.godot` desta pasta → **Importar e editar**.
   Da primeira vez demora uns segundos a importar as fontes. Se perguntar por converter o projeto para uma versão mais nova, aceita.
3. Carrega em **F5** (ou no botão ▶ em cima à direita).

Não é preciso instalar mais nada: os bonecos, as árvores e o chão são desenhados por código, não há ficheiros de imagem.

## Como se joga

| | |
|---|---|
| Clique esquerdo | escolhe uma unidade · arrastar escolhe várias · duplo clique: todas do mesmo tipo |
| Clique direito no chão | marchar para lá · **arrastar**: põe-nas em linha, viradas para onde arrastas |
| Clique direito num inimigo | atacar · duplo clique com o direito: a correr |
| Shift | junta a ordem às anteriores |
| Z X C V | formação: linha, parede de escudos, quadrado, cunha |
| Q · E | postura defensiva · agressiva (outra vez para voltar à normal) |
| T · R · F | parar · correr · arqueiros: suster o fogo |
| Espaço | começar / pausa (em Marechal não se dão ordens em pausa) |
| 1 2 3 4 | velocidade: metade, normal, dobro, quatro vezes |
| Roda do rato | aproximar e afastar |
| W A S D, setas, botão do meio | mover a câmara |
| H · Esc | ajuda · largar a escolha / menu de pausa |
| F11 · M · F3 | ecrã inteiro · som ligado/desligado · mostrar imagens por segundo |
| K | ligar/desligar a cor da hoste aos pés de cada soldado |

Nas **Opções** (menu principal ou pausa) escolhe-se a língua (português ou inglês), o volume do som e se o rato nas bordas do ecrã move a câmara; também lá estão os controlos.

## Campanha (mapa do mundo)

No menu, **Nova campanha** abre o mapa do mundo, com seis reinos: Aldermar (o teu), Korvath (o inimigo), Skjold, Helara, Rio Dourado e Harmonia Eterna. Os últimos quatro estão em paz contigo: podes descansar nas cidades deles. Clique direito no chão para marchar, numa hoste inimiga para a atacar, numa povoação tua para descansar e recrutar. Espaço pausa, 1/2/3 mudam a velocidade do tempo, C centra a câmara na tua hoste. Quando duas hostes se encontram escolhes: dar batalha, deixar os capitães decidir ou recuar. As perdas da batalha ficam na hoste.

Só se vê o que está perto da tua hoste, das tuas povoações e dos batedores (B e depois clique no mapa, ou o botão em baixo à direita). O mapa pequeno mostra tudo e leva-te lá com um clique. A campanha guarda-se sozinha; no menu, **Continuar** retoma-a. Em Marechal, sair a meio de uma batalha conta como retirada.

As cidades, os monumentos e as serras são construídas em cubinhos por programas em C (`ferramentas/capital.c`, `cidades.c`, `monumentos.c`, `serras.c`, com peças comuns em `obra.h`) e fotografadas em pixel art com `python3 ferramentas/gerar_imagens.py`.

O essencial: **prende de frente, bate de lado**. Uma unidade apanhada pelo flanco ou pela retaguarda quebra em segundos.
Lanças paradas travam cavalaria de frente. Quem está no alto bate mais forte (a linha castanha das colinas marca onde o terreno já conta como alto).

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
    tropa.gd                 cada soldado como boneco: anda, bate-se, cai, foge
    figuras.gd               os bonecos em pixel art, feitos de mapas de texto          ← mudar o aspeto aqui
    chao.gd + chao.gdshader  o chão: erva, colinas, mata, rio
    interface.gd             menu, painéis, ajuda, resultado
    som.gd                   ambiente, barulho da luta, trompas
    tema.gd, icones.gd       cores, fontes e ícones
  testes/                  ferramentas para quem desenvolve (não fazem parte do jogo)
sons/                      os sons, feitos por síntese (ferramentas/gerar_sons.py). Troca um .wav pelo teu com o mesmo nome.
fontes/                    Ecos Gotica (Gotfridus da GGBotNet com acentos, ferramentas/acentos_fonte.py), Grenze Gotisch e Alegreya Sans — todas OFL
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

Guardar a meio, mais do que três campos, e tudo o que está fora da batalha (mapa, batedores, cerco, fações diferentes).

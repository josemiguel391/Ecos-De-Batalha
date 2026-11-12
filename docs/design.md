# Documento de Design — Jogo de Estratégia/Batalhas Medieval-Fantástico

## Visão geral

Jogo de estratégia e batalhas em 2D, visto de cima, inspirado em **Mount & Blade: Bannerlord** (batalhas táticas), **Europa Universalis IV** (camada estratégica e do mundo), **Civilization V** (facções e diplomacia) e **Frostpunk** (decisões de governo), com estética visual ao estilo **Kingdom Two Crows** (silhuetas/cartoon pintado — só a nível gráfico, não de jogabilidade). Núcleo militar realista, com uma camada de mitologia/fantasia por cima — mais presente no mundo do que na simulação de exércitos.

## Pilares centrais

- Batalhas táticas como coração do jogo
- Comandantes **opcionais** (solo vs. delegado)
- Facções culturalmente distintas, mitologicamente vivas
- Fortaleza/império com escolhas de governo (estilo Frostpunk)
- Tempo real e fluido, sem turnos, save/pause livres

## Sistema de batalha

- **Moral** — vontade de continuar a lutar; contagia unidades vizinhas quando uma foge
- **Disciplina** — separada da moral: capacidade de executar ordens complexas sob pressão (formação desfaz-se sem disciplina, mesmo com moral alta)
- **Terreno** — vantagens/desvantagens por tipo; **clima dinâmico** (chuva reduz precisão de arqueiros, lama atrasa cavalaria)
- **Formações** — parede de escudos, falange, cunha de cavalaria, cada uma forte contra algo e fraca contra outra coisa
- Flancos, artilharia, cavalaria, equipamento de comandantes e soldados
- **Desgaste/atrito** — exércitos longe de casa ou em terreno hostil perdem força com o tempo
- **Reforços a meio da batalha** — exército atrasado que chega e muda a maré
- **Cercos como modo tático distinto** — muralhas, torres, pontos de brecha; força e moral da guarnição separadas do exército de campo
- **Logística de suprimentos** — leve, mais algo a monitorizar do que a gerir ativamente em detalhe
- **Identidade dos soldados** — tropas comuns sem identidade individual (dado o foco em batalhas grandes), mas com customização visual (uniformes) à escolha do jogador

## Comandantes

- **Opcionais**: solo (sem comandantes, mais simples, exércitos menores) vs. delegado (exércitos maiores, mais risco)
- Traços de personalidade: lealdade, competência, ambição
- Comandante com moral/disciplina baixas pode fugir com a tropa, expondo o jogador
- Comandante competente e ambicioso pode, a longo prazo, desafiar o trono do jogador
- Scouts de destaque podem evoluir para comandantes (progressão de personagem orgânica)

## Facções

| Facção | Inspiração | Identidade mecânica | Trade-off |
|---|---|---|---|
| Reino Feudal | Europa medieval | Exércitos grandes, mobilização lenta | Vassalos com lealdade instável |
| República Mercante | Cidades-Estado (Veneza, Liga Hanseática) | Mercenários caros, economia forte | Pode subornar/financiar rebeliões inimigas |
| Confederação Nórdica | Vikings / mitologia nórdica | Raids rápidos, berserkers, bandos leais ao chefe | Sem fortalezas fixas; fracos em cercos longos; feuds de sangue |
| Liga Helénica | Pólis gregas / mitologia grega | Falange, decisões por assembleia (voto = atraso, mais moral depois) | Cidades independentes podem quebrar a aliança |
| Ordem Sagrada | Ordens militares/cruzadas | Moral altíssima, quase imune a pânico | Expansão lenta, diplomacia rígida |
| Dinastia do Rio Dourado | Egito (leve), comércio | Rotas de caravana fortes, monumentos com bónus económico, reservas quase eternas | Fraca mobilidade militar fora do território fértil |
| Corte da Harmonia Eterna | China/Japão (leve), monumental/cultural | Burocracia reduz instabilidade, retentores com código de honra rígido, monumentos dão legitimidade | Forte em soft power, lenta a mudar de estratégia militar |
| Conselho dos Artífices | Tecnologia/desenvolvimento | Máquinas de cerco e fortificações avançadas, construção mais rápida | Fraca em combate aberto, forte em defesa/cerco |

## Mitologia viva e terrenos históricos

- Cada facção tem relação distinta com o sobrenatural, com efeito mecânico real: fúria de batalha nórdica, oráculos gregos (informação sobre o inimigo a troco de tempo/recursos), milagres da Ordem Sagrada (só funcionam com moral alta)
- **Terrenos históricos** guardam "ecos" das batalhas ocorridas ali: bónus de moral, maldições, ou recursos raros — não o terreno físico repetido, mas a afinidade/efeito
- **Relíquias e itens lendários** ligados a esses locais — um comandante pode reivindicá-los, mas atraem heróis rivais e atenção interna
- A fantasia pesa mais no mundo do que no exército — o núcleo militar mantém-se realista para que o sobrenatural tenha impacto quando aparece (questão ainda em aberto: até que ponto se estende ao exército)

## Governo e fortaleza

- **Capital** = identidade do império — monumentos ligados ao tipo de governo e à mitologia da facção
- Governo "**máquina de guerra**": produção automática de tropas, mas acumula instabilidade sem guerra ativa
- **Cidades especializadas** em vez de clones: guarnição, mercado, templo, porto
- Nível de controlo depende do governo: vassalo autónomo (feudal), voto (república), automatismo (máquina de guerra)
- Instabilidade pós-conquista em cidades recém-tomadas
- Eventos de cidade: revoltas, escassez, festivais

## Scouts e fog of war

- Scouts são **personagens visíveis e nomeados** — pessoas com afinidade para a função, não esquadrões para microgerir
- Traços próprios (terreno, infiltração, estimativa de forças); ganham experiência; podem ser capturados ou mortos
- Raio de deteção passivo, melhorável por políticas de governo, edifícios (torres de vigia) e especializações
- **Três camadas de fog of war**: nunca visto (preto) → visitado mas desatualizado (última informação conhecida) → visível agora (informação fresca)
- Fidelidade da informação escala com investimento: de "há um exército na região" até estimativa de tamanho/composição
- **Rotas mercantis** como scouting passivo grátis — caravanas trazem boatos sobre guerras e eventos no mundo, mesmo sem ação direta do jogador
- Boatos degradam-se com o tempo ("visto há 3 semanas perto de X")
- Scouts podem detetar fraquezas: brechas em muralhas, pontos fracos de guarnição, exploits de terreno para emboscadas
- Scout apanhado em território neutro pode gerar incidente diplomático

## Economia e itens

- Bens de comércio regionais (vinho, hidromel, trigo, ferro, etc.) alimentam cadeias de produção (ferro → armas, trigo → comida do exército, vinho/hidromel → moral/diplomacia)
- Equipamento em camadas: padrão (produção em massa) vs. relíquia (única, com história)
- Regiões especializadas incentivam expansão e comércio — e scouting sobre elas

## Marinha

- Transporte de exércitos por mar, bloqueios navais, batalhas navais simples (embate, abordagem, navios de fogo)
- Escoltas de comércio vs. pirataria
- Bónus natural para a facção nórdica (raids costeiros)

## Estrutura temporal

- Tempo real e fluido, sem turnos
- Batalhas contra exércitos e cercos contra cidades/guarnições dentro delas
- Save e pausa livres em qualquer momento — controlado por nível de dificuldade (ver secção "Dificuldade")

## Início de jogo

- Criação do personagem e da sua descendência
- Começa com o personagem, cerca de 10 companheiros e algum capital inicial
- As várias mecânicas (governo, facções, mitologia, scouts, etc.) vão sendo reveladas progressivamente à medida que o jogo avança — sem sobrecarregar o jogador logo no início
- Sem conselheiro/IA de gestão automática — o jogador mantém controlo total sobre todas as decisões, mesmo em jogo avançado

## Dinastia e sucessão

- Se o jogador morre ou envelhece, um herdeiro assume — ou, dependendo do contexto, um comandante ambicioso
- Depende do tipo de governo: numa república, por exemplo, o próximo personagem pode ser outra pessoa, que precisa de ganhar o favor público em vez de herdar diretamente

## Mundo vivo e eventos

- Sistema de crónica/legado: batalhas importantes do próprio jogador entram automaticamente na lista de terrenos históricos com eco — o conteúdo do mundo é gerado pelo jogo enquanto se joga
- Eventos e presságios aleatórios ligados à mitologia (cometas, eclipses, profetas) com escolhas de risco/recompensa
- Batalhas decisivas podem mudar fronteiras de forma permanente e dramática, não só reduzir tropas

## Dificuldade

- Três versões/níveis de dificuldade do jogo
- No nível mais difícil, não é permitido guardar e carregar à vontade (evita save-scumming)

## Questões ainda em aberto

- Até que ponto a fantasia se estende ao exército, ou fica confinada ao mundo
- Profundidade final do sistema naval
- Ciclo de jogo exato entre mapa / batalha / cidade

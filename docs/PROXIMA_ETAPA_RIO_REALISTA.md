# Próxima etapa — Rio natural e cinematográfico

> Atualização de 21/10/2026: a revisão abaixo foi iniciada e recebeu uma passagem pelas seis etapas. Para o estado mais recente, ler [PLANO_RIO_ETAPAS.md](PLANO_RIO_ETAPAS.md) e [REVISAO_RIO_SEIS_ETAPAS.md](REVISAO_RIO_SEIS_ETAPAS.md). O registro original abaixo fica como histórico da direção aprovada.


Registro de continuidade de 21/10/2026, para iniciar outro chat. Neste momento o pedido é anotar as melhorias, não implementar outra revisão visual.

## Pedido e direção aprovados

O usuário aprovou o Cristo importado: “o cristo redentor tá bem legal”. Preservar esse modelo e seu posicionamento como referência atual. O entorno ainda parece artificial; a próxima revisão deve melhorar ambiente, cores, iluminação, plantas, paisagem e praia. Buscar a qualidade visual da nova referência enviada, com sugestões adicionais para aproximar o jogo desse nível.

Direção já escolhida: **Rio natural cinematográfico**, com realismo na paisagem e LEGO nos carros e estruturas Technic. Praia visível lá embaixo durante a pilotagem; não foi solicitado levar o traçado até a praia. O Cristo era a prioridade anterior e está aprovado. Não voltar à modelagem procedural rejeitada.

Referências locais preservadas, independentes dos arquivos temporários do chat:

- [Nova referência de acabamento e iluminação na chuva](references/rio_realismo_chuva.png).
- [Foto anterior: Cristo, mata, cidade, praia e baía](references/rio_cristo_paisagem_referencia.png).
- [Captura do jogo aprovada pelo usuário](references/rio_cristo_aprovado.png).

A referência de chuva indica a qualidade desejada de luz, vegetação, reflexos, sombras e integração dos materiais. Não é um pedido para copiar Monza, adicionar marcas comerciais, público, adversários ou remodelar o P16. O mapa continua inspirado no Rio, com Sol e Chuva.

## Prioridades pedidas pelo usuário

1. **Ambiente, cores e iluminação mais reais:** tirar o aspecto lavado, chapado e artificial. Equilibrar exposição, contraste e saturação; fazer sol, céu, sombras e reflexos parecerem parte da mesma cena. Manter leitura do carro e da pista nos dois climas.
2. **Plantas e mata:** copas densas e sobrepostas, espécies e portes variados, verdes naturais e vegetação próxima com volume. Corrigir repetição, árvores isoladas demais, recortes e contato fraco com o solo. Usar recursos existentes de boa qualidade ou buscar bibliotecas/modelos/texturas com licença adequada, seguindo o ganho obtido ao importar o Cristo.
3. **Paisagem e encostas:** relevo, rocha e mata coerentes; transições naturais entre terreno, cidade e panorama. Corrigir horizonte, costuras, escala e iluminação incompatíveis. Usar profundidade atmosférica sem esconder o cenário sob névoa excessiva.
4. **Praia e baía:** praia curva claramente visível a partir de trechos elevados; areia, faixa úmida, água rasa e mar profundo integrados. Manter volume no que fica próximo das câmeras e reservar panoramas para o fundo distante. Evitar placas de imagem aparentes.

## Sugestões adicionais para avaliar e desenvolver

Estas são propostas do assistente; ainda não foram implementadas nem aprovadas individualmente:

- Calibrar primeiro uma composição principal com o Cristo aprovado, mata, cidade, praia e baía; conferir de dentro do carro e em perseguição antes de espalhar alterações pelo mapa inteiro.
- Melhorar materiais por superfície: asfalto com variação e escala plausível, borracha fosca, plástico ABS com reflexos controlados, aço e concreto com respostas próprias. Evitar brilho uniforme que faz tudo parecer plástico.
- Na chuva, separar água acumulada, asfalto apenas úmido e áreas mais secas; reflexos com rugosidade variável, spray e luz traseira legíveis. Evitar transformar toda a pista em um espelho.
- Refinar contato: sombras sob a vegetação e estruturas, transições de solo e pedra, detalhes próximos à pista. Evitar que detalhes decorativos invadam o piso aprovado.
- Variação visual de mata, rocha e costa para reduzir padrões repetidos; seleção de pontos de vista que mostrem a escala vertical do circuito sem alterar suas curvas.
- Rever cores das pontes, guarda-corpos e sinalização para integrar as estruturas Technic ao ambiente natural, mantendo sua identidade e legibilidade.
- Considerar iluminação de apoio e sinalização discreta para a chuva somente onde melhora a composição; não preencher o Rio com arquibancadas ou postes apenas porque aparecem na referência.
- Planejar níveis de detalhe, instanciamento e distâncias de desenho junto com os novos recursos. Comparar a mesma volta e resolução em uma e duas telas para avaliar o custo visual.

## Estado atual e limites a preservar

- Projeto Godot 4.6.3. Cena atual: `res://scenes/cristo_technic.tscn`; iniciar pelo `Cristo Technic.cmd` na raiz. Argumento `--rio-p16-play` abre diretamente P16, Sol e treino solo.
- Cristo de Parlin Sitorus / MWP, CC BY 4.0, já importado e aprovado. Fonte, atribuição e adaptações em [CRISTO_IMPORT.md](CRISTO_IMPORT.md); arquivo em `assets/models/cristo/parlin_sitorus/christ_the_redeemer.glb`. Manter créditos e licença.
- Traçado aprovado: 763 pontos, 1.845,2521 m; referência em `tests/fixtures/cristo_stage3_route.bin`. Preservar piso, curvas, inclinações, dificuldade, física e recuperação R/Y. Não mudar o circuito para facilitar o cenário.
- Seleção dos quatro carros preservada: P16.4 vermelho/preto, C19.4 azul/amarelo, B22 e L13 guardados e disponíveis no menu. Foco atual no P16; não remodelar os carros nesta etapa sem novo pedido.
- Sol e Chuva, solo e duas telas, três câmeras, retrovisores funcionais. Halo elevado e movimento Intenso/Suave/Desligado já implementados. Preservar efeitos independentes por jogador e centro/HUD/retrovisores nítidos.
- Áudio clássico usa a gravação V12 existente com mistura refinada; F7 compara com o perfil anterior. Nenhum novo banco V10/V12 foi importado.
- Arquivos de trabalho principais do ambiente: `scripts/cristo_scenery.gd`, `scripts/cristo_weather.gd` e shaders de terreno, folhagem, panorama e água em `assets/shaders/`. Examinar antes de escolher recursos ou mexer na iluminação.
- Parte da documentação antiga descreve etapas superadas (vegetação em blocos, P16.3, ausência de chuva ou tela dividida). Priorizar este registro, [CRISTO_IMPORT.md](CRISTO_IMPORT.md) e a implementação atual.
- Existem experimentos procedurais rejeitados, inclusive uma malha de túnica e gerador. Não usá-los como monumento aprovado nem mostrar suas capturas como versão atual.

## Sequência sugerida e entrega

1. Inspecionar a versão atual e as três referências salvas; identificar as maiores diferenças de luz, escala, vegetação e materiais. Buscar recursos existentes quando isso oferecer mais fidelidade que formas procedurais simples.
2. Desenvolver a composição principal em Sol e Chuva, preservando o Cristo aprovado. Entregar prints reais do renderer para avaliar a direção visual antes de expandir.
3. Estender mata, encostas, praia e materiais ao restante do circuito. Conferir cockpit, perseguição, câmera distante e duas telas.
4. Verificar igualdade do traçado, recuperação, contato da vegetação, transparências, sombras, panorama e desempenho. Registrar comparações antes/depois na mesma resolução e enquadramento.

Após cada etapa visual, incluir ao menos uma captura real atual diretamente na resposta, com caminho absoluto em Markdown, conforme AGENTS.md. Identificar limitações restantes. Não apresentar imagens da referência ou de repositórios como se fossem prints do jogo. Ao concluir a implementação futura, abrir o Rio com o P16 para teste.

Mensagem curta para começar o próximo chat: **“Leia docs/PROXIMA_ETAPA_RIO_REALISTA.md e as referências salvas. Vamos continuar a revisão do ambiente do Rio, preservando o Cristo aprovado e o traçado.”**


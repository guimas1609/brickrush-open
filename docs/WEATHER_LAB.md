# Laboratório Sol e Chuva — antes da carroceria .3

## Entrada e escopo

Abra **Laboratorio Sol e Chuva.cmd**. Escolha Chuva (padrão) ou Sol, depois
um ou dois jogadores e o carro de J1. O outro carro mantém a identidade
oposta. O laboratório reutiliza o mapa, montagem .2, física e áudio atuais;
não substitui as entradas anteriores nem cria P16.3/C19.3.

J1: WASD, C câmera, R restauração. J2: setas, End câmera, Home restauração.
GameSir continua em J1: RT/LT, analógico esquerdo, A câmera, Y restauração.
Analógico direito ou segurar o botão direito do mouse: olhar ao redor.
Esc pausa. As três câmeras e as asas destacáveis continuam disponíveis.

O clima altera somente imagem e ambiência. A aderência, freios, pneus,
configuração física compartilhada, motor e impactos aprovados não mudam.
Sem troca de clima durante a corrida nesta rodada.

## Implementação compartilhada

- `WeatherProfile`: panorama, região solar medida, direção, intensidades,
  exposição, neblina, umidade e postes, em dois recursos `.tres`.
- `weather_lab.gd`: uma entrada derivada do jogo .2, com seleção de clima.
- `weather_controller.gd`: composição central de clima, qualidade e B/L/F6;
  reaplica as restrições após G/K/T, sem duplicar circuitos ou carros.
- Sol desliga e limpa partículas de chuva, spray e lentes de ambos os
  jogadores; também para a única voz de ambiência de chuva. Motor/pneus/
  colisões continuam. Postes ficam invisíveis como luz e sem emissão.
- B compara pisos dentro do clima; L compara o equilíbrio do próprio clima;
  F6 conserva a correção quente suave existente. Nenhuma dessas comparações
  pode restaurar água no Sol. G e K ficam visualmente inoperantes no seco.
- Os recursos dos postes e os materiais são independentes de outras cenas.
  P16.2 mantém dourado metálico; C19.2 mantém laranja não metálico.

## Etapas visuais

1. Céus HDR 4K CC0, posição solar alinhada ao panorama, exposição separada,
   contraste frio/quente na chuva, Sol claro e neblina somente de distância.
   Sem volumetria geral. O panorama chuvoso é uma interpretação fria e
   dessaturada de céu parcialmente nublado, não a mesma tempestade da IA.
2. Shader de asfalto aplicado a todo o circuito, com textura-base e normal
   compartilhadas. Seco preserva agregado e borracha; molhado combina filme,
   regiões de poças e ondas pequenas. Hash inteiro evita costuras da antiga
   função de ruído. Sem o recorte experimental restrito à largada.
3. Normal e rugosidade de gotículas mipadas na pintura, projeção triplanar
   **local ao carro**, sem milhares de gotas geométricas. Seco remove a
   textura de água. Halo permanece escuro. Cerca com borda antisserrilhada,
   árvores com ajuste de leitura e LOD; concreto com poros filtrados, juntas
   e escorrimento discreto. Sem adicionar mais vegetação.

Correção das faixas diagonais de auto-sombra das asas: ajuste do offset
normal da sombra direcional, sem mudar o desenho .2 e sem apagar a sombra
do carro. Postes usam contribuição especular reduzida para limitar estouros.

### Capturas reais

Em `build/weather/`, ponto/câmera iguais para cada etapa e para o baseline.
Todos os PNGs vêm do renderer do jogo, sem refinamento por IA.

- Antes: `baseline_single_stage0_point130_view0.png` (e pontos 12/48).
- Etapa 1: `rain_single_stage1_point130_view0.png` / `sun_single_stage1_point130_view0.png`.
- Etapa 2: `rain_single_stage2_point12_view1.png` / `sun_single_stage2_point12_view1.png`.
- Etapa 3: `rain_single_stage3_point130_view0.png` / `sun_single_stage3_point130_view0.png`.
- Todas as três câmeras nos pontos 130, 12 e 48; capturas divididas nos
  arquivos `rain_split_*` e `sun_split_*`; menu em `menu.png`.

Antes — entrada .2 anterior, Chuva, ponto 130 / externa próxima:

![Antes — Chuva .2](../build/weather/baseline_single_stage0_point130_view1.png)

Depois — laboratório, Chuva, mesmo ponto e câmera:

![Depois — Chuva](../build/weather/rain_single_stage3_point130_view1.png)

Sol — mesmo ponto e câmera. Comparação entre climas, não antes/depois de Sol
(não existia um modo Sol anterior):

![Sol — etapa 3](../build/weather/sun_single_stage3_point130_view1.png)

## Orçamento e estabilidade

| Recurso | Individual | Dividido |
|---|---:|---:|
| SSR | meia resolução, 32 passos (teto 48) | meia resolução, 16 passos (teto 24) |
| Capturas de reflexão | 6 × 256 px | mesmas 6 compartilhadas |
| Sombras de postes | máximo global 3 | mesmo máximo global 3 |
| Chuva | 1200 partículas | 600 partículas |
| Spray | 75% do teto anterior | metade do individual |
| Chunks de árvores próximas | até 3 | até 2 |
| Distância de LOD | 80% do padrão anterior | 55% do padrão anterior |
| MSAA | 2× | 2× |

No Sol: zero postes acesos e zero partículas de água. Reflexos estáticos
usam somente a camada de cenário, sem os carros e sem capturar o asfalto
em si mesmo. UPDATE_ONCE, recaptura ao aplicar o ambiente; nunca por quadro.
Não há reflexão planar por câmera ou luz presa ao jogador. Névoa por distância.

O laboratório cria um World3D explícito antes do mapa, após configurar
atlas 256 px com seis slots. Ajustar só ProjectSettings depois de o mundo
existir não muda o atlas já criado. As duas telas usam esse mesmo mundo.

O perfil inicial de 48/24 passos, 1600/800 gotas e LOD 100/72% passou das
metas no Sol, mas ficou em cerca de 58/39 FPS na Chuva. Foi preservado nos
arquivos `initial_*_benchmark.json`, antes da revisão de orçamento acima.

## Verificação e desempenho

`tests/weather_lab.gd`: oito combinações (dois carros × dois climas × dois
modos), perfil reaplicado, comparações, limites, materiais independentes,
câmeras, restauração, pausa e asas. A execução gráfica também confere a voz
real de chuva e o emissor GPU, além dos testes de estado sem renderização.
Resultado: **252 verificações sem renderização e 284 gráficas, zero falhas**.
A versão gráfica inclui oito prints dos dois carros/climas/modos e confirma
que a voz de chuva pode iniciar/parar após reaplicar os perfis. No Sol, ela
nem é criada durante a montagem inicial, evitando um ruído antes do treino.
Resumos: `build/weather/headless_tests.json` e `gpu_tests.json`.

Regressões adicionais passaram: 62 verificações de câmera/olhar/cor, entradas
simuladas de controle e teclado, separação de voltas/restauração/colisão dos
dois carros, cockpit/asas e sete verificações do mixer de motor refinado.
Nenhum controle físico estava conectado à execução de teste de entradas;
isso não substitui o teste de pilotagem com seu GameSir. Integridade dos
recursos e configuração: três testes estáticos aprovados.

`tests/weather_benchmark.gd`: captura/replay visual sempre renderizado em
1080p, três pontos/três câmeras, 3 × (15 s aquecimento + 60 s medição) por
condição. Baseline da entrada .2 anterior e quatro condições do laboratório.
Corpos físicos ficam congelados e seguem trajetória determinística para
comparabilidade; **não confundir com voltas de IA ou teste físico completo**.

Resultados brutos e resumo: `build/weather/*_benchmark.json` e
[PERFORMANCE.md](../build/weather/PERFORMANCE.md). O P95 agregado é a média
dos percentis por tomada; P99 mostrado é o pior entre elas. Memória reportada
pelo renderer não representa toda a VRAM do computador. Médias não garantem
ausência de quedas; metas 60/45 FPS são critérios de avaliação, não promessa.
As condições são sequenciais no mesmo processo; o pico de memória inclui
recursos do renderer e a retenção de um cenário anterior vazio durante a
troca de mundo do teste. Não usar estes valores como VRAM exclusiva do carro.

### Resultado medido — RTX 3050 Laptop 6 GB, 1080p

| Condição | Individual FPS | Dividido FPS |
|---|---:|---:|
| Entrada .2 anterior (Chuva) | 57,4 | 37,3 |
| Laboratório Chuva, perfil revisado | 58,7 | 40,2 |
| Laboratório Sol, perfil revisado | 78,4 | 53,2 |

Três tomadas completas por condição. **Chuva não atingiu 60/45 FPS**,
mesmo após reduzir partículas, LOD e passos de SSR. O ganho sobre o baseline
foi pequeno no individual e maior no dividido; não há regressão média no
percurso medido, mas P99 individual aumentou de 23,77 para 24,69 ms.
Sol atingiu as metas médias no replay gráfico. Não interpretar isto como
garantia durante uma corrida física completa ou em outras máquinas.

A entrada principal não foi substituída. O laboratório permanece separado
para avaliação visual; a integração definitiva da Chuva depende de nova
otimização e aceite. Investigar custo de desenho/sombras do cenário e dos
carros, sem mudar o desenho .2 ou apagar o contato dos pneus. Não iniciar
a carroceria .3 para mascarar essa limitação.

## Limitações para avaliação

- Ainda não reproduz o acabamento fotorrealista das imagens refinadas por IA.
  Vegetação distante/billboards, mãos e detalhes geométricos continuam .2.
- O céu chuvoso é parcialmente nublado com tratamento frio. A abertura
  quente depende da direção de visão; não há nuvens volumétricas dinâmicas.
- SSR só reflete informação disponível na imagem; o céu completa áreas fora
  dela. A resposta das poças varia com o enquadramento e não é ray tracing.
- Realces fortes ainda podem aparecer sob postes/contra o sol. Cercas e
  folhas finas podem cintilar com MSAA 2×. Avaliar em movimento antes de
  aumentar brilho ou prometer equivalência à referência.
- O Godot no ambiente restrito avisa sobre cache de shaders em `user://`
  e texturas não liberadas ao encerrar (7 por mundo nas ferramentas; 56 no
  teste que cria oito mundos). O aviso já existia em um mundo, mas agora
  aparece multiplicado nos testes multicéna; não foi resolvido. A sessão
  jogável cria um único mundo, sem recriá-lo ao reaplicar o perfil.
- Novas pistas e protótipos .3 continuam fora desta rodada.

## Origem dos céus

Fontes, autores, licença CC0, hashes e modificações estão em
[CREDITS.md](../assets/textures/weather/CREDITS.md). Panoramas extras avaliados
ficam arquivados em `build/research/weather_candidates/`, não carregados no jogo.

Referências técnicas primárias: [efeitos e limites de SSR](https://docs.godotengine.org/en/4.6/tutorials/3d/environment_and_post_processing.html),
[ReflectionProbe](https://docs.godotengine.org/en/4.6/classes/class_reflectionprobe.html)
e [criação do atlas por cenário no Godot 4.6](https://github.com/godotengine/godot/blob/4.6/servers/rendering/renderer_rd/storage_rd/light_storage.cpp).

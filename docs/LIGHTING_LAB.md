# Laboratório — etapa 2: luz, sombras e reflexos

Abra **Laboratorio Iluminacao.cmd**. A entrada é separada da etapa 1 e da
sessão normal. Inclui os mesmos P16.1/C19.1, IA ou dois jogadores locais,
colisões e três câmeras por jogador.

- **L** alterna iluminação/materiais da etapa 2 versus etapa 1.
- **B** continua alternando o piso da etapa 1 versus o piso original.
- J1: WASD / C / R; J2: setas / End / Home; Esc pausa ambos.

Para comparar luz mantendo o mesmo piso, deixe B em NOVO e use apenas L.
A recaptura estática das probes após L pode levar alguns quadros. Aguardar
cerca de dois segundos antes de julgar o resultado. A cena anterior não
recebe as novas configurações automaticamente.

## Diagnóstico dos blocos

As capturas em `build/lighting_isolation/` foram obtidas isolando SSR,
probes, sombras, reflexo direto, normais e rugosidade. A textura de asfalto
também foi inspecionada. Desligar SSR ou sombras não eliminou os retângulos;
usar rugosidade constante os removeu. O mapa de rugosidade sem iluminação
(`roughness_map.png`) revelou descontinuidades entre células do padrão.

O hash antigo `fract(sin(dot(...)) * ...)` é sensível a arredondamentos
amplificados pela multiplicação. Na etapa 2 ele é substituído por hash
inteiro determinístico, mantendo os mesmos valores nos cantos compartilhados
das células. A causa exata no compilador/GPU não foi instrumentada; o
diagnóstico comprovado é a descontinuidade do mapa, e a confirmação visual
é a comparação renderizada após a troca. Não era correto atribuir tudo a
shadow bias ou esconder o problema desligando todas as sombras.

O shader `wet_asphalt_lab.gdshader` usa a opção `stable_reflections`,
desligada por padrão: a etapa 1 e o modo L anterior preservam a fórmula
antiga para comparação. Com a etapa 2 ativa, a rugosidade fica entre
0,22 e 0,60, evitando respostas quase especulares que amplificam limitações
de reflexos aproximados. As poças e o relevo continuam variando.

## Implementação

`lighting_refinement.gd` guarda e restaura as propriedades da sessão, sem
duplicar o código de montagem do carro ou alterar as identidades originais.

- HDRI existente preservado; exposição 0,94, céu 0,40, ambiente 1,65.
- Sol frio mais fraco, postes quentes menos estourados, SSAO mais localizado.
- Sombras direcionais continuam em quatro cascatas; bias/normal bias,
  penumbra e divisões foram ajustados. Permanece o orçamento global de
  três postes com sombra, com histerese/transição do sistema existente.
- Seis probes de cenário, estáticas e sem carros capturados, preservadas.
  Sem projeção de sala retangular para o circuito aberto, com faixa de
  mistura de 9 m; o céu passa a ser a fonte ambiente comum, evitando
  variação de iluminação difusa entre caixas.
- Asfalto recebe uma camada visual própria (11): usa céu + SSR, não as
  caixas locais de reflexão dos carros, e deixa de ser capturado por elas.
  Não existe água transparente sobreposta nem alteração de colisão.
- SSR permanece ativo, 48 passos, tolerância de profundidade 0,15 e fade
  ajustado. Ainda é um efeito de tela, não ray tracing ou espelho perfeito.
- Texturas de cor e normais do piso recebem mipmaps na instância do
  laboratório, sem modificar/importar de novo os arquivos originais.
- Pintura com rugosidade 0,29 e verniz discreto; dourado continua metal,
  laranja continua pintura acetinada; borracha e tecido não viram metal.
- Dois módulos traseiros de nove LEDs emissivos, sem OmniLight extra,
  substituem a lente antiga apenas nesta sessão. Reflexos dos LEDs dependem
  do enquadramento/SSR: não são prometidos quando fora da tela.

Não foi adicionada luz na câmera. Sprays e gotas na lente continuam
desligados. Áudio, física, geometria principal e controles não mudaram.

## Validação

`tests/lighting_lab.gd` verifica escolha dos carros, materiais independentes,
L reversível, pausa, mipmaps, LEDs, separação do piso, probes estáticas,
orçamento de sombras e ausência de acúmulo ao alternar várias vezes.

Com `-- --visual`, captura antes/depois em três câmeras, reta, poste, curva,
visão dos dois carros e tela dividida; inclui movimento físico e restauração.
O reposicionamento aguarda a integração física e o apoio dos pneus antes
de congelar o carro. Não basta chamar `reset_to()` num corpo congelado:
o pedido é consumido em `_integrate_forces()`.

Relatório e prints: `build/lighting_lab/`. Amostras de desempenho: 180 quadros
em 1920x1080, após aquecimento, com dois carros físicos em ambos os modos.
São amostras estáticas, não garantia de FPS em volta completa. Comparar
antes/depois da mesma rodada; não comparar diretamente com uma execução
antiga em outro estado térmico/carga da máquina.

Resultado final de 20/10/2026, Godot 4.6.3 / RTX 3050 Laptop 6 GB:

| Modo (dois carros físicos) | Etapa 1 nesta rodada | Etapa 2 |
| --- | ---: | ---: |
| Uma câmera | 37,6 FPS | 41,0 FPS |
| Tela dividida | 35,2 FPS | 37,0 FPS |

P95: 28,8 → 27,5 ms com uma câmera; 31,0 → 29,9 ms em tela dividida.
Não atingiu a meta de 60 FPS. Até a referência anterior ficou abaixo dos
valores da rodada antiga; essa diferença entre execuções não foi isolada,
portanto não atribuir a diferença histórica exclusivamente às alterações.
A cena segue experimental, sem substituir a sessão normal.

Passaram 38 verificações funcionais, 72 verificações na rodada gráfica
(incluindo 28 capturas), 41 da regressão dos dois carros e os três testes
estáticos. Também passaram as 19 verificações da etapa 1 e a inspeção de
16.596 normais da carroceria, sem normais inválidas/tampas invertidas.
Sem erros de script ou compilação do shader nas execuções dos testes.
Houve aviso de cache indisponível e de sete texturas não liberadas na saída,
como na rodada anterior; teste prolongado de memória permanece pendente.

Comando gráfico:

```powershell
.\tools\godot\Godot_v4.6.3-stable_win64_console.exe --path . --log-file 'C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/lighting_lab_visual.log' --script res://tests/lighting_lab.gd -- --visual
```

Para teste funcional, acrescentar `--headless` e remover `-- --visual`.
O diagnóstico de camadas pode ser repetido com
`--script res://tests/lighting_isolation.gd`; `-- --maps` limita aos mapas.

## Fontes técnicas

- Godot 4.6, Environment: https://docs.godotengine.org/en/4.6/classes/class_environment.html
- ReflectionProbe, máscaras de captura/recepção, projeção e mistura:
  https://docs.godotengine.org/en/4.6/classes/class_reflectionprobe.html
- Sombras e custos/limites:
  https://docs.godotengine.org/en/4.6/tutorials/3d/lights_and_shadows.html

Não foi instalado outro renderer, Sky3D ou Godot SSR Water. É um refinamento
do sistema nativo e do material estudado na etapa anterior.

## Pendências

- Reflexos de tela ainda podem falhar nas bordas e em objetos fora da vista.
- Não há volumetria/spray novo nem acabamento completo da vegetação.
- Avaliar contraste e leitura dos dois carros em movimento antes de ampliar
  para a sessão normal. Etapa 3 é água em movimento, não nova física.
- O ambiente restrito emite aviso de cache de shaders indisponível; a
  inicialização é excluída das medições. Avisos de liberação de texturas ao
  sair precisam ser distinguidos de crescimento contínuo de memória em jogo;
  ainda não foi realizado teste prolongado de memória nesta etapa.

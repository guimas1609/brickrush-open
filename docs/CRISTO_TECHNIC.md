# Cristo Technic — etapa 4: identidade LEGO e cenário do Rio

Abra `Cristo Technic.cmd`. Treino solo com P16.3, tempo claro.
WASD ou controle GameSir/Xbox; C/A câmera, R/Y recuperação no trecho seguro,
Esc/Start pausa e F11 tela cheia. Analógico direito ou botão direito mais
arrastar permitem olhar ao redor.

## Mudanças visuais

- Cristo com cabeça em camadas, relevo discreto de olhos, sobrancelhas, nariz
  e boca, cabelo na mesma paleta de pedra, dedos e polegares separados,
  punhos ligados às mangas e pregas na frente e nas costas da túnica.
- Morros feitos de colunas menores de peças, com contornos irregulares,
  rocha exposta e vegetação em blocos apoiada nas superfícies. O relevo
  respeita a altura da pista para não invadir o espaço de pilotagem.
- Orla organizada em praia escalonada, calçadão de padrão ondulado, avenida,
  palmeiras, guarda-sóis e barcos. Cidade em quarteirões com ruas, fachadas,
  telhados e casas menores em uma encosta.
- Bases modulares das torres, chapas de encaixe e buchas com pinos;
  acabamento plástico nas vigas, buchas levemente metálicas e oclusão
  ambiente suave para destacar juntas e relevos.
- Geometria repetida agrupada em 75 lotes MultiMesh, com paleta compartilhada.
  São aproximadamente 29.883 instâncias de peças; isso não é uma medida de FPS.

## Traçado preservado

A comparação com o registro da etapa 3 confirmou igualdade exata dos 763
pontos, inclinações, comprimento e posição de largada. São **1.845,25 m**,
16 m de largura, inclinação lateral máxima de 5° e rampas de até 20,72%.
Física, recuperação, cronômetro, câmera e dificuldade da pilotagem preservados.
A única mudança na sessão é visual: título da etapa e oclusão ambiente.

## Verificações e capturas

- `tests/cristo_scenery.gd`: sete verificações aprovadas de igualdade do traçado,
  física, transformações das peças, lotes e espaço livre nas três faixas.
  Referência da etapa 3 preservada em `tests/fixtures/cristo_stage3_route.bin`.
- `tests/cristo_recovery.gd`: dezoito verificações aprovadas, incluindo R,
  Y sintético, pausa, queda e recuperação nos níveis sobrepostos.
- `tests/cristo_review.gd`: nove verificações no renderer Vulkan/RTX 3050,
  sem falhas; oito capturas reais, incluindo uma nova vista próxima do Cristo.

Logs e relatório em `build/cristo/stage4/`. Comparações no mesmo enquadramento:
`before_spiral.png` / `spiral.png`, `before_bay.png` / `bay.png`,
`before_approach.png` / `approach.png` e `before_overview.png` / `overview.png`.
`monument.png` mostra o rosto, mãos e túnica; `technic_detail.png` mostra as vigas.
Os tempos de 87 s da etapa 3 pertencem ao piloto automático daquela etapa;
não foram apresentados como nova medição de desempenho ou pilotagem da etapa 4.

## Limites atuais

Cenário estilizado inspirado no Rio, sem reprodução geográfica ou escala real.
A construção continua aparente em blocos, inclusive encostas e vegetação.
A ponte ainda encobre parte inferior do monumento em alguns ângulos. Sem
adversários, tela dividida ou chuva nesta entrada. Ainda falta medir desempenho
em uma sessão longa; os controles físicos dependem da avaliação do jogador.

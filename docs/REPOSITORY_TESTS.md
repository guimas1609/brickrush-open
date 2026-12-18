# Testes das implementações — 20/10/2026

Testes executados na Godot 4.6.3, Windows, RTX 3050 Laptop 6 GB. As cópias externas estão isoladas em `build/research`; nenhum sistema de física, áudio ou ambiente do jogo foi substituído nesta avaliação.

## Repositórios executados

- [Godot Easy Vehicle Physics](https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics), revisão `c392257f54f6ca537dc10bc5badad0c060f18982`, licença MIT. Importação concluída. Modelos simcade e arcade executados em piso plano a 120 Hz.
- [Godot Advanced Vehicle](https://github.com/Dechode/Godot-Advanced-Vehicle), revisão `e055cc37f374add4bcec4d8395888fa2f8ecc5a4`, licença MIT. Importação e execução concluídas; avisos de malhas antigas e recursos não liberados na saída. Ensaios a 120 e 240 Hz.
- VDrift e Stunt Rally não foram compilados ou testados nesta rodada.

Os modelos externos são carros de outra categoria, com parâmetros, assistências e motor de física diferentes. Os números não classificam a qualidade da sensação de pilotagem nem constituem um comparativo de desempenho gráfico.

### GEVP simcade

No ensaio original: 60 segundos simulados parado, deslocamento total de 2,4 cm após dois segundos de acomodação; velocidade residual de 0,0036 km/h. Direção espelhada de 25% a aproximadamente 72 km/h produziu giros de −48,7768° e +48,7768°, indicando boa simetria nesse cenário. Em desaceleração livre a partir de 200 km/h, deslocamento lateral de aproximadamente 3,9 cm em cinco segundos.

O modelo arcade também executou sem erro de script, mas não atingiu a velocidade de entrada solicitada no teste de curva original. Seus resultados de curva não devem ser comparados como se a entrada fosse igual.

Ensaio adicional com desalinhamento inicial de ±0,573° e velocidade inicial de 90 km/h: simcade terminou com aproximadamente ±0,068° e 6,4 cm de deslocamento lateral. Entretanto, sua velocidade caiu para 26,8 km/h mesmo com acelerador solicitado; o estado inicial da transmissão não foi ajustado à velocidade imposta. Portanto, este resultado NÃO demonstra superioridade em alta velocidade sobre o nosso carro.

### Advanced Vehicle: limitação do ensaio

O primeiro teste manteve a transmissão em neutro; os dados de aceleração e curva desse ensaio são inválidos. Uma segunda execução engatou primeira e confirmou aceleração, frenagem e curvas a 240 Hz. Porém, o câmbio automático usa tempo real e a simulação sem janela avança mais rápido que esse relógio. O ensaio também deixou a primeira engatada no repouso e na desaceleração, fazendo o torque de marcha lenta interferir. Os resultados brutos foram preservados, mas não serão usados para escolher uma física ou alegar instabilidade do repositório. É necessário um teste em tempo real com transmissão corretamente controlada antes dessa decisão.

## Jogo atual

| Verificação | Resultado desta execução |
|---|---|
| Cockpit, braços, volante, restauração, pausa e material da pista | Integração passou, zero falhas |
| Proteção do POV, máscaras, folga e limpeza após reset | Oito verificações passaram |
| Spray, poeira, superfícies, pausa, reset, limitador e silenciamento | Passaram com renderização |
| Três voltas físicas automatizadas | Passou em 120,67 segundos simulados, controlador de baixa velocidade |
| Reta, entrada a 90 km/h | 200,10 km/h após 3,35 s e 137,26 m; não é um teste de 0–200 |
| Frenagem em área aberta, entrada a 200 km/h | 1,67 km/h após 2,75 s e 64,63 m |
| Efeito visual a 200 km/h | Intensidade 1,0 e FOV 52,36°; capturas nas duas câmeras |

O teste de partículas foi inicialmente iniciado sem janela: falhou por ausência dos emissores, que são intencionalmente desativados nesse modo. Foi interrompido e reexecutado com renderização, passando. Isso não representa falha das partículas no jogo com janela.

### Desvio e estabilidade

O carro atual não apresentou tendência fixa à direita no piso plano nem na reta da cena atual quando perfeitamente alinhado. Na reta, com entrada a 90 km/h e acelerador total por três segundos:

| Ângulo inicial | Ângulo final | Deslocamento lateral | Velocidade final |
|---|---|---|---|
| 0° | aproximadamente 0° | 0 m | 192,44 km/h |
| +0,573° | +2,085° | −3,910 m | 192,24 km/h |
| −0,573° | −2,085° | +3,910 m | 192,24 km/h |

Existe amplificação simétrica de um pequeno desalinhamento nas condições ensaiadas. Isso é compatível com dificuldade para recuperar o carro após uma perturbação; não identifica sozinho a causa da queixa de puxar à direita. O ensaio parado em piso plano também registrou aproximadamente 1,01 m de deslocamento total em 60 segundos, com velocidade residual de 0,061 km/h. Esse movimento precisa ser investigado, mesmo sem explosão da suspensão.

### Áudio e aparência

Os testes confirmam reprodução, mistura, limitador e mute, mas não aprovam fidelidade sonora. Não houve avaliação auditiva humana nesta rodada. As três gravações têm apenas 0,94 s; a diferença entre os percentis 90 e 10 do RMS em janelas de 20 ms foi 4,20–6,94 dB. Há descontinuidade entre primeira e última amostra dos arquivos, cuja relevância depende da frequência e do ponto efetivo de repetição. São indícios para investigar pulsação e cliques, não comprovação de falha do dispositivo de áudio.

O código calcula rotações e marchas diretamente pela velocidade; há quedas de rotação a cada intervalo de 12 m/s e uma redução adicional de volume na troca. Deve-se separar rotação do motor, carga e transmissão e produzir loops contínuos com pontos de repetição verificados. O áudio de demonstração do GEVP não é uma gravação fiel de F1 pronta para uso.

A captura externa a 200 km/h continua com ambiente acinzentado, reflexos de limites visíveis e vegetação próxima rala. As linhas de velocidade têm alfa máximo de apenas 0,07 e o FOV aumenta cerca de 3,36°: a execução está correta, mas o efeito é discreto. Isso sustenta o feedback do jogador, não uma aprovação visual.

Nas execuções gráficas houve aviso de sete texturas não liberadas na saída. Não foi feita nova medição isolada de FPS/P95 nesta rodada; os testes simultâneos não servem para esse fim.

## Encaminhamento

GEVP simcade é a referência mais promissora desta rodada para estudar estabilização, aderência, assistência e transmissão. A escolha se baseia em simetria e estrutura acessível, não em um teste subjetivo ou comparação justa em alta velocidade. Antes de integrar, repetir perturbações com velocidade e transmissão equivalentes e adaptar ao monoposto atual.

Prioridade sugerida: estabilidade e repouso; reconstrução do áudio; sensação de velocidade; iluminação e materiais. Manter carroceria, câmeras e controles existentes durante esses ajustes.

## Evidências locais

- `build/research/results/comparison_lego_120.json`
- `build/research/gevp/comparison_simcade_120.json`
- `build/research/gevp/comparison_arcade_120.json`
- `build/research/gevp/perturbation_simcade.json`
- `build/research/advanced/comparison_advanced_120.json` (neutro; limitações acima)
- `build/research/advanced/comparison_advanced_240.json` (limitações acima)
- `build/research/track_straight.json`
- `build/research/results/audio_analysis.json`
- `build/speed_200_chase.png` e `build/speed_200_cockpit.png`

Os ensaios de comparação estão em `build/research/current_comparison.gd`, nos arquivos `comparison_test.gd` dos projetos externos e em `build/research/track_straight.gd`. A versão atual do comparador usa entrada de curva de 50 km/h; os primeiros JSON a 120 Hz usaram 72 km/h e foram preservados. `build/` é ignorado pelo controle de versão e pelo importador do projeto principal.

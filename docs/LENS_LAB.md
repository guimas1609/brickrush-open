# Laboratório — etapa 5: gotas na lente

Abra **Laboratorio Lente.cmd** e escolha um carro e o modo de jogo. Esta
entrada reúne as cinco etapas; os laboratórios anteriores, o estúdio e as
entradas de treino não foram substituídos.

- **K:** liga/desliga e limpa o efeito dos dois jogadores para comparação.
- **J:** limpa somente a lente de J1; **Delete:** limpa somente a de J2.
- **R / Home:** restauram o carro e limpam a lente daquele jogador.
- **C / End:** continuam alternando as três câmeras independentemente.
- **T / G / L / B:** cenário, spray dos pneus, iluminação e piso.
- **Esc:** pausa, inclusive o movimento e a geração das gotas.

## Direção visual

Gotas pequenas, transparentes e esparsas, com refração localizada e contorno
suave. Não há véu branco, desfoque global, escurecimento da tela ou explosão
de água na câmera. A zona central entre 28–72% da largura e 17–77% da
altura não recebe centros de gotas; a margem até os centros sorteados
acomoda seu tamanho. A parte superior esquerda também é evitada na geração.
O HUD é desenhado depois do efeito.

O raio varia entre 0,5% e 1,1% da altura de cada viewport (cerca de 5–12 px
em tela cheia 1080p e metade disso em cada metade da tela dividida).
Há no máximo 16 gotas por jogador, 32 no total; normalmente aparecem menos.
A vida é de 2–4,5 s, com entrada e saída suaves. Não existe textura de água
opaca sobre o centro da pista.

Parado, a chuva gera poucas gotas; a velocidade aumenta a frequência e faz
a água escorrer para cima/para fora. Nas câmeras externas a geração cai
para 65% da taxa do cockpit. O movimento acompanha o carro daquele jogador,
sem usar a velocidade do outro para animar sua lente.

Seguir um carro a 3–24 m, com diferença lateral inferior a 3,5 m, acrescenta
água quando ele está apoiado e em movimento. **É uma aproximação visual**,
não colisão de partículas com a lente, leitura exata de poças nem simulação
de líquido. G desliga essa contribuição de spray, mas a chuva ambiente na
lente permanece; K desliga toda a água na lente. `wetness = 0` interrompe
novas gotas; as existentes completam sua vida. A física aprovada não muda.

## Implementação e orçamento

`lens_water.gd` cria um pool fixo de 16 retângulos com materiais independentes.
Na tela dividida, cada CanvasLayer está dentro do SubViewport do respectivo
jogador; não há efeito aplicado sobre a composição das duas telas. Nenhuma
lente é criada para a IA. Não são adicionadas luzes, probes, partículas 3D,
colisões ou texturas externas. Ao sair, a lente individual que pertence ao
viewport principal também é removida.

O shader `lens_drop.gdshader` usa uma leitura filtrada da imagem já
renderizada, deslocada poucos pixels apenas dentro da gota, sem mipmaps ou
cadeia de blur. A primeira gota visível provoca uma cópia da tela por
viewport; as demais compartilham essa cópia. Sobreposições não refratam
gotas anteriores de novo: é uma limitação intencional para evitar cópias
extras, considerando a baixa densidade.

A técnica usa os recursos nativos conferidos na documentação oficial:

- [Leitura da tela e compartilhamento do back buffer](https://docs.godotengine.org/en/4.6/tutorials/shaders/screen-reading_shaders.html)
- [CanvasLayer independente por viewport](https://docs.godotengine.org/en/4.6/classes/class_canvaslayer.html)

## Verificação e limites

`tests/lens_lab.gd` testa os dois modos: limite de objetos, centro protegido,
pausa real, chuva parada, velocidade, contribuição do carro à frente,
desligamento de spray, deslocamento, expiração, limpeza/restauração,
materiais e viewports independentes e remoção ao sair. O teste sem janela
tem 38 verificações. O modo gráfico acrescenta 12 prints, nas três câmeras.
As 38 verificações sem janela e as 50 do ensaio gráfico passaram. As
regressões de cenário (39), spray (42), dois carros/controles (41) e os três
testes de integridade também foram executados nesta entrega.

Para tornar a comparação visível e repetível, os prints e a medição gráfica
fixam **12 gotas por lente**, dentro do limite do efeito; não representam o
instante exato de uma chuva natural. As gotas nesses ensaios ficam paradas
para comparar as câmeras; sua animação é verificada separadamente.

`build/lens_lab/report.json` registra amostras estáticas anterior/novo/anterior
em 1920×1080, 180 quadros por amostra, sem VSync. Não certifica desempenho
em corrida completa, 60 FPS ou estabilidade de memória prolongada.

Medição em 20/10/2026, RTX 3050 Laptop 6 GB, câmera externa distante:

| Modo | Sem gotas A | Com gotas | Sem gotas repetido | p95 com gotas |
|---|---:|---:|---:|---:|
| Individual | 41,08 FPS | 43,04 FPS | 43,04 FPS | 26,13 ms |
| Tela dividida | 34,92 FPS | 35,43 FPS | 32,88 FPS | 32,03 ms |

A variação da própria referência impede concluir ganho de desempenho ou
atribuir com precisão um custo percentual tão pequeno. Neste ensaio não
apareceu regressão clara; a cópia de tela por viewport continua tendo custo
real e precisa ser acompanhada em corridas prolongadas.

Este é um primeiro ajuste conservador para avaliação. Não simula viscosidade,
fusão de gotas, limpeza com mãos animadas ou lâminas de viseira. A limpeza
é instantânea, sem nova animação do piloto. A chuva 3D e o áudio existentes
não foram redesenhados. O aviso de sete texturas no encerramento, já presente
nas etapas anteriores, permanece para investigação separada.

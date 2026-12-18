# Laboratório — etapa 3: água em movimento

Abra **Laboratorio Agua.cmd**. Escolha P16.1 ou C19.1, contra IA ou dois
jogadores. Esta entrada herda as melhorias de pista/luz das etapas 1 e 2;
as entradas anteriores continuam disponíveis e não foram substituídas.

- **G:** compara spray ligado/desligado nos dois carros.
- **L/B:** comparações de iluminação e piso continuam disponíveis.
- J1: WASD, C câmera, R restaurar; J2: setas, End câmera, Home restaurar.
- Esc pausa os dois. Gotas na lente continuam desligadas.

Parado, o carro não produz água. Para avaliar, acelerar na pista molhada ou
seguir o segundo carro; contra IA ele continua seguindo o circuito.

## Efeito

`tire_water_spray.gd` mantém seis emissores GPU por carro: quatro de gotas
pequenas junto aos pneus e dois de névoa baixa nos traseiros. Máximo fixo
de 480 partículas por carro, 960 no total. A razão de emissão varia sem criar
novos emissores. Não há simulação de fluido, malha de oceano ou colisão de
partículas com o cenário.

Em tela dividida, a razão de emissão é multiplicada por 0,75 para reduzir
transparências sobrepostas. A iluminação dos cartões é calculada por vértice,
mantendo resposta às luzes sem repetir iluminação cara por pixel em cada
camada semitransparente. A capacidade alocada permanece limitada a 960.

A emissão depende de velocidade, umidade visual e contato do pneu. Piso
seco, solto, veículo parado ou sem contato interrompem novas partículas;
as já emitidas terminam sua vida curta (gotas: até 0,40 s; névoa: até 0,72 s).
O rastro fica no mundo e a direção de lançamento acompanha o deslocamento,
inclusive na ré. R/Home apagam apenas as partículas do carro restaurado.
G desliga e limpa ambos imediatamente para comparação.

A estimativa de película de água varia em coordenadas do mundo, com ruído
fixo, e é multiplicada por `wetness` (0–1, editável no componente). Ela
representa umidade visual, **não é leitura exata da máscara de poças do
shader nem alteração de aderência**. A física dos pneus permanece aprovada.

## Visibilidade e custo

`tire_spray.gdshader` desenha cartões suaves voltados à câmera que está
renderizando. Não usa uma câmera global nem overlay: cada SubViewport da
tela dividida calcula orientação e atenuação por conta própria.

- Gotas pequenas, névoa de baixa opacidade, bordas suaves e ruído de quebra.
- Atenuação entre 1 e 3 m da câmera e entre 55 e 80 m ao longe.
- Partículas abaixo do chão se apagam suavemente, sem física adicional.
- Sem sombras lançadas, sem inclusão nas probes estáticas, sem luz nova.
- Simulação GPU a 30 Hz com interpolação; caixas de visibilidade limitadas.
- Efeito antigo de água/poeira fica suspenso apenas nesta cena, evitando
  duplicação. Não foi implementado outro efeito de terra nesta etapa.

Não se aumenta a quantidade de partículas a cada volta. Alternar G reutiliza
os mesmos doze emissores. Não foi instalado addon externo; a implementação
usa GPUParticles3D/ParticleProcessMaterial nativos, conforme documentação:

- https://docs.godotengine.org/en/4.6/classes/class_gpuparticles3d.html
- https://docs.godotengine.org/en/4.6/classes/class_particleprocessmaterial.html
- https://docs.godotengine.org/en/4.6/tutorials/shaders/shader_reference/spatial_shader.html

## Verificação

`tests/water_lab.gd` cobre dois protótipos, modos individual/local, carro
parado, velocidade, umidade, seco, piso solto, perda de contato, ré, pausa,
restauração independente, G, repetição de tecla e orçamento fixo.

Com `-- --visual`, roda passagens físicas, captura três câmeras antes/depois
e tela dividida. Os prints congelam um instante após o movimento, inclusive
as partículas, para inspecionar o mesmo rastro em diferentes câmeras. São
capturas do jogo, não imagens geradas nem água desenhada sobre a foto.

Os testes headless validam lógica/estado, não a aparência ou a simulação
real da GPU. As capturas exigem renderização com janela.

```powershell
.\tools\godot\Godot_v4.6.3-stable_win64_console.exe --path . --log-file 'C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/water_lab_visual.log' --script res://tests/water_lab.gd -- --visual
```

Para teste funcional, acrescentar `--headless` e remover `-- --visual`.
Prints e `report.json` ficam em `build/water_lab/`. As medições de renderização
usam 180 quadros após aquecimento em 1920x1080, com dois carros físicos.
Durante a amostra os carros ficam congelados no instante de velocidade,
mas a emissão/simulação das partículas prossegue e seu estado é conferido.
Isso mede custo gráfico aproximado, **não FPS em uma volta completa**.

### Resultado de 20/10/2026

Godot 4.6.3 / Forward+ / RTX 3050 Laptop 6 GB: 42 verificações funcionais,
79 verificações na rodada gráfica (15 capturas), 38 da etapa 2, 41 da sessão
dos dois carros e os três testes estáticos passaram. Sem erros de script ou
compilação de shader nos testes. O aviso de cache indisponível e o aviso de
sete texturas não liberadas ao sair também apareceram nesta rodada.

| Amostra estática em 1080p | Spray desligado | Spray ligado |
| --- | ---: | ---: |
| Uma câmera de jogador | 56,2 FPS | 55,7 FPS |
| Tela dividida | 40,9 FPS | 57,8 FPS |

A discrepância entre as duas amostras de tela dividida é grande demais para
concluir que o spray melhorou desempenho. As rodadas anteriores também
oscilaram; não foi isolada a causa da variação externa/entre execuções.
Os números são registros brutos, não promessa de aceleração ou de 60 FPS.
Há verificação de emissão ativa na amostra ligada e ausente na desligada.
Para medir custo com precisão ainda é necessário perfil prolongado e
repetições alternadas/controladas em uma máquina com carga estabilizada.

## Limitações e próxima etapa

- A meta de 60 FPS ainda depende do refinamento geral de desempenho. Não
  atribuir diferenças entre rodadas apenas ao spray sem comparação controlada.
- Sem gotas na lente, refração individual de gotas, colisão volumétrica de
  água com carros/muros ou acúmulo dinâmico de poças.
- Efeito conservador de visibilidade: não replica uma cortina opaca de chuva
  forte. A intensidade precisa da avaliação humana em pista.
- O aviso de cache de shaders indisponível no ambiente restrito é conhecido.
  Avisos de texturas ao sair são registrados separadamente; não há ensaio
  prolongado de crescimento de memória nesta etapa.
- Próxima etapa visual planejada: ambientação/vegetação do circuito. Lente
  permanece para a etapa 5, com efeito opcional e discreto.

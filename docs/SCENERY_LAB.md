# Laboratório — etapa 4: ambientação

Abra **Laboratorio Ambientacao.cmd**. Escolha P16.1 ou C19.1, contra IA ou
dois jogadores. A cena é separada: estúdio, treino individual, dois carros e
os laboratórios anteriores permanecem disponíveis sem esta alteração.

- **T:** cenário novo/anterior, inclusive durante a pausa.
- **G / L / B:** comparações das etapas de água, iluminação e piso.
- J1: WASD, C câmera, R restaurar. J2: setas, End câmera, Home restaurar.
- Esc pausa. As três câmeras de cada jogador continuam disponíveis.

## Conteúdo desta etapa

207 árvores maiores, com altura entre 7,5 e 15 m, e 252 silhuetas de árvores
jovens distribuídas atrás das cercas. A distribuição tem semente fixa, com
variações de porte, proporção, orientação e cor. A distância ao traçado é
verificada por segmentos: mínimo de 17,5 m para árvores maiores e 14,2 m
para as pequenas. Boxes, arquibancadas e acessos têm área protegida.

São variações do **mesmo asset TreeSmall02, da Poly Haven (CC0)**, já
presente no projeto, não espécies novas. A imagem distante também deriva
desse asset. Não foi instalado addon nem baixado pacote nesta etapa.

O público existente ganha seis cores de roupa e variação de pele em dois
lotes, preservando posições. Há reforços e guarda-corpos nas coberturas,
painéis próprios P16.1/C19.1 e pequenos postos de apoio. Não são incluídas
novas colisões ou luzes. A névoa distante tem ajuste discreto, sem gotas na
lente; a etapa 5 continua pendente.

## Detalhe e limites

Os 89 lotes de árvores têm até quatro instâncias cada. Até quatro lotes
próximos usam a malha de 50.747 triângulos e lançam sombra; em tela dividida
há cota de dois por jogador, respeitando o teto global. A IA não consome
cota de detalhe quando não há segundo jogador humano.

As árvores intermediárias usam a malha de 26.187 triângulos, sem sombra
lançada; além de 57 m passam a cartões voltados a cada câmera. A permanência
vai até 65 m para reduzir trocas frequentes. O detalhe próximo entra a 25 m
e permanece até 30 m. A seleção é atualizada a cada 0,35 s. As silhuetas
menores terminam a 65 m e as distantes a 220 m. Não há transparência alfa
misturada na vegetação: usa recorte alfa e mipmaps.

Os cartões ficam fora das capturas de reflexão para não gravar sua
orientação. As árvores 3D e detalhes estáticos mantêm a camada estática.
T solicita novamente as seis capturas existentes, uma vez; não cria probes
nem captura reflexos continuamente. Nenhum componente cresce a cada volta.
O cenário anterior fica oculto e com atualização suspensa no modo novo;
T restaura sua visibilidade e processamento originais.

A técnica segue os recursos nativos estudados na documentação:

- [MultiMesh](https://docs.godotengine.org/en/4.6/tutorials/performance/using_multimesh.html)
- [Faixas de visibilidade e HLOD](https://docs.godotengine.org/en/4.6/tutorials/3d/visibility_ranges.html)

## Verificação

`tests/scenery_lab.gd` verifica distribuição, áreas protegidas, isolamento de
luzes/colisões, teto de detalhe, atendimento aos dois jogadores, alternância
T, pausa e ausência de acúmulo ao alternar. O modo gráfico captura as três
câmeras na reta e na curva, tela dividida, deslocamento e restauração.

As imagens estão em `build/scenery_lab/`. `report.json` contém amostras
curtas em 1920×1080, sem VSync, em ordem anterior/novo/anterior para expor
variação entre medições. Não representa três voltas completas nem garante
60 FPS. O ensaio também não certifica memória em sessões prolongadas.

Resultado em 20/10/2026, RTX 3050 Laptop 6 GB, câmera externa distante,
180 quadros medidos por amostra após aquecimento:

| Modo | Anterior A | Novo | Anterior A repetido | p95 do novo |
|---|---:|---:|---:|---:|
| Individual, dois carros | 39,75 FPS | 38,28 FPS | 38,53 FPS | 30,12 ms |
| Tela dividida | 36,91 FPS | 34,72 FPS | 38,00 FPS | 32,62 ms |

Frente à média das duas amostras anteriores, queda aproximada de 2,2% e
7,3%, respectivamente. O total de primitivas reportado pelo renderizador
(inclui passes adicionais) passou de 10,73 para 11,06 milhões no individual
e de 22,04 para 23,55 milhões na tela dividida. São comparações estáticas,
não medição de todas as câmeras em movimento ou de uma corrida completa.

A primeira versão foi revista antes da entrega: árvores de 11,5–20 m
deixavam troncos demais no enquadramento, e manter malhas 3D até 98–108 m
pesava mais. Os limites finais acima reduziram esse custo. O relatório e os
20 prints entregues são da versão ajustada, não dessa primeira tentativa.

Validação final: 39 verificações sem janela e 63 no ensaio gráfico, sem
falhas. Regressão de água: 42 verificações; dois carros/controles locais:
41 verificações; integridade estática: 3 testes. Todas passaram.

Limitações visíveis: uma espécie de árvore, público simplificado e trocas
de nível de detalhe ainda podem ser percebidas em movimento. A densidade
e a identidade do circuito evoluíram, mas os assets não equivalem às
referências de produção AAA. O aviso de sete texturas no encerramento da
Godot já ocorria antes desta etapa e permanece para investigação separada.

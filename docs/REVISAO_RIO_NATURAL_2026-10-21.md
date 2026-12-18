# Revisão do ambiente — 21/10/2026

Primeira passagem de continuidade de PROXIMA_ETAPA_RIO_REALISTA.md implementada.

## Alterações
- Costa antes calculada e descartada agora forma uma plataforma contínua com relevo suave, praia curva e encostas existentes preservadas.
- Água rasa e mar profundo seguem a mesma curva da costa; pequena faixa de espuma animada e areia com transição úmida/seca.
- Mata também ocupa o terreno entre os morros, com variação de largura e altura. Mantidos o modelo de árvore existente, o instanciamento e as distâncias de detalhe. Sombras ativadas nas árvores próximas.
- Menos névoa, contraste e saturação ajustados por clima e maior contato por oclusão ambiente.
- Cristo importado, carros, física e geometria do circuito preservados.

## Validação
- tests/cristo_scenery.gd: passou; 763 pontos, 1845,25210130215 m, inclinações e largada exatamente iguais à fixture; três faixas livres.
- tests/cristo_recovery.gd: passou; recuperação R/Y, espiral, queda e pausa.
- tests/cristo_duo_review.gd: passou; mundo compartilhado, comandos, câmeras, voltas e recuperação independentes.
- tests/rio_natural_review.gd: capturas reais Vulkan Forward+ na RTX 3050, 1280x720, Sol/Chuva, panorama/perseguição/cockpit. Antes e depois com a mesma câmera panorâmica em build/rio_natural/.

## Limites desta passagem
Ainda não alcança o acabamento da referência: árvores repetem a mesma espécie; terreno e costa precisam de materiais mais ricos; praia tem pouca leitura em alguns enquadramentos; panorama mantém névoa e diferenças de iluminação próprias da imagem. A câmera voltada para o sol ainda mostra céu muito claro. Não foram importados novos recursos nem feitas alterações nos carros. Não foi executado benchmark de volta completa para quantificar o custo da mata mais extensa e das sombras; testes de duas telas nesta passagem foram funcionais sem renderer.

Próximo foco: diversidade e agrupamento de vegetação, rocha com textura própria, integração do panorama e praia vista durante pilotagem. Calibrar esses pontos antes de expandir detalhes e comparar desempenho solo/duo na mesma volta.

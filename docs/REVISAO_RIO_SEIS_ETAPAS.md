# Revisão em seis etapas — 21/10/2026

Continuação de PROXIMA_ETAPA_RIO_REALISTA.md. Esta passagem cobre as seis áreas do plano; não equivale a atingir o acabamento integral da referência fotográfica.

## Implementação
1. **Relevo:** faces antes orientadas para baixo foram corrigidas. Bases dos morros e recortes sob a pista receberam transições suaves, com assimetria e ondulação no terreno. Malha visual final de 256 x 256 células, passo de 6,5 m. Não muda o piso de colisão da pista.
2. **Mata:** 8.785 instâncias entre árvores e sub-bosque, distribuídas em agrupamentos com variações de porte e cor. Folhas em volume próximas, galhos leves e copas planas distantes. Copa intermediária de 8.732 triângulos, derivada do recurso CC0 já existente. Afastamento horizontal mínimo de 20 m de todos os níveis do circuito, raízes ligeiramente enterradas no mesmo terreno renderizado. Não foram introduzidas espécies novas.
3. **Costa:** praia curva com perfil em profundidade, fundo submarino gradual e faixa úmida. A água usa a altura do próprio terreno para controlar cor e espuma, inclusive ao redor dos morros. Ondulação perde detalhe à distância para reduzir o padrão de faixas.
4. **Luz:** compressão das altas luzes do céu também no cache do renderer, ajustes de luz ambiente, névoa, contraste e cor do panorama em Sol/Chuva. Mantidos os climas e a direção solar.
5. **Materiais:** rocha deixa de usar a textura de asfalto; mapas 1K Rock 01 (CC0) aplicados em três eixos, com normal e rugosidade. Solo varia entre vegetação, terra e rocha; areia tem transição seca/úmida. Asfalto usa manchas não periódicas de umidade e poças, rugosidade variável e faixas de rodagem mais drenadas. Carros não foram remodelados.
6. **Validação:** testes e medição de replay descritos abaixo.

## Testes
- `tests/cristo_scenery.gd`: passou. Igualdade exata dos 763 pontos, inclinações, largada e comprimento de 1.845,25210130215 m; física e espaço livre nas três faixas preservados.
- `tests/cristo_recovery.gd`: passou. R/Y, espiral, queda, invalidação de volta e pausa.
- `tests/cristo_duo_review.gd`: passou. Mundo compartilhado, carros, comandos, câmeras, voltas e recuperação independentes.
- `tests/rio_environment.gd`: passou com Vulkan Forward+. Verifica orientação de todos os triângulos, amostragem dentro das duas metades da célula, contato da vegetação, afastamento de todos os pontos do traçado e igualdade entre mapa de profundidade e malha. Requer renderer porque o backend sem desenho não fornece as transformações MultiMesh completas.
- `tests/rio_immersion_review.gd -- --rain`: passou com renderer. Três câmeras em duas telas, efeitos independentes, pausa, recuperação, halo e contato das raízes. A checagem de solo aceita raízes enterradas até 25 cm, sem permitir flutuação acima de 3 cm; substitui a expectativa antiga de uma profundidade fixa de 8 cm.
- Capturas reais Sol/Chuva em panorama, costa, perseguição e cockpit, 1280x720. Teste de duas telas capturado em 1440x900. Retrovisores visíveis no cockpit.

## Capturas
Pastas `build/rio_etapas/01_relevo` a `05_materiais` contêm os mesmos quatro enquadramentos em dois climas. `06_validacao` contém três câmeras com duas telas na chuva. `inicial` preserva a revisão anterior para comparação no enquadramento panorâmico. As imagens de etapas anteriores são históricas; a etapa 05 e a validação 06 mostram a implementação final desta passagem.

## Limitações restantes
- Uma espécie de árvore, apesar da variação de porte; ainda há repetição nas vistas abertas.
- Copas distantes são representações planas; a transição dos níveis de detalhe ainda pode ser percebida em movimento.
- Panorama continua uma imagem e mantém parte da névoa original e sua costura com a cena 3D.
- Praia e relevo estão mais legíveis, mas ainda precisam de detalhes localizados para se aproximar da referência.
- Céu permanece claro ao olhar diretamente para o sol; os carros mantêm os materiais já aprovados.
- Medição de desempenho é um replay com física congelada, não uma garantia de FPS durante uma corrida com entrada e física reais. Não houve teste em dois monitores físicos.

Recursos, licenças e hashes: RIO_RECURSOS_REVISAO.md e assets/THIRD_PARTY.md.

## Desempenho medido

RTX 3050 Laptop 6 GB, Vulkan Forward+, 1280x720. Uma volta determinística de 763 posições em cada modo, viewport fora da tela sempre atualizado, física congelada, passo de simulação fixo em 60 FPS e sincronização vertical desligada. Valores de tempo de submissão de quadros por relógio; não são uma medição exclusiva de GPU nem promessa de FPS de corrida.

| Modo | Média inicial (ms) | Média final (ms) | Variação | P95 final (ms) |
|---|---:|---:|---:|---:|
| Sol / solo | 8,50 | 8,89 | +4,6% | 12,58 |
| Chuva / solo | 9,02 | 8,54 | -5,3% | 11,01 |
| Sol / duas telas | 13,12 | 14,92 | +13,7% | 21,39 |
| Chuva / duas telas | 12,27 | 15,29 | +24,6% | 21,55 |

Uma amostra por cenário: diferenças pequenas podem ser variação da máquina, não devem ser interpretadas como ganhos garantidos. A imagem mais rica tem custo perceptível em duas telas; reduzir o alcance das copas 3D nesse modo é o primeiro candidato para uma próxima otimização.

A tentativa final com todos os modos no mesmo processo travou ao trocar de mundo, após aviso interno `Jolt Physics job system exceeded the maximum number of jobs`. Foi encerrada apenas essa execução; os modos restantes foram medidos separadamente com `--case=1`, `--case=2` e `--case=3`. Sol/solo usa a primeira execução final concluída antes do travamento. A medição inicial completou os quatro modos em um processo. O método de replay, resolução, aquecimento e número de amostras por cenário foram os mesmos; a diferença de isolamento limita a comparação de variações pequenas. Os testes funcionais e de renderer em duas telas concluíram sem travamento. Nenhuma configuração da física foi alterada para contornar o aviso.

Resultados brutos: `build/rio_etapas/benchmark_baseline/`, `benchmark_final/` e `comparacao_desempenho.json`. Script: `tests/rio_environment_benchmark.gd`; casos 0=Sol solo, 1=Sol duas telas, 2=Chuva solo, 3=Chuva duas telas. Recomenda-se um processo por caso.


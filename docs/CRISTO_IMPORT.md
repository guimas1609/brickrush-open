# Cristo importado — Parlin Sitorus

Modelo baixado pelo download oficial do Sketchfab, com a conta já autenticada pelo usuário, e integrado ao Rio em 21/10/2026.

- Autor: Parlin Sitorus; os metadados do GLB também usam o nome MWP.
- [Página original](https://sketchfab.com/3d-models/christ-the-redeemer-cristo-redentor-157dbdb9d8654651a5e5c9af7b412398).
- [Licença CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- GLB original preservado: 1.647.060 bytes, 55.600 triângulos, sem imagens/texturas incorporadas.
- SHA-256: 739D6BE330CF36DCC7D6A442DCF2BA51E1369912B2B8779606A0638782BAE68A.

O modelo substitui a escultura procedural. Foi escalado uniformemente para 56,6 unidades incluindo seu pedestal, apoiado na fundação existente a Y=69,9 e orientado para a chegada pelo lado negativo de Z. O pedestal do arquivo substitui os antigos degraus decorativos. Material original substituído por pedra fosca com variação sutil e juntas discretas. A geometria original do GLB não foi alterada. Créditos disponíveis na pausa e no arquivo CREDITS.txt ao lado do modelo.

## Comparação no renderer

Mesma câmera frontal e iluminação. Antes: última escultura procedural experimental. Depois: modelo importado.

![Antes — experimental](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/cristo_external/before/front.png>)

![Depois — importado](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/cristo_external/after/front.png>)

Detalhe atual do rosto e das mangas:

![Detalhe atual](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/cristo_external/after/face.png>)

Chuva:

![Chuva atual](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/cristo_external/after_rain/three_quarter.png>)

## Validação

Importação sem erros; inspeção frontal, três quartos, rosto e cockpit em Sol e Chuva. Teste cristo_scenery passou: os 763 pontos, comprimento 1.845,2521 m, inclinações, largada e física permaneceram iguais à referência; piso e espaço livre preservados nas três faixas.

Teste cristo_duo_review passou: duas telas no mesmo mundo, controles/câmeras/voltas independentes, recuperação, pausa e acessórios de B22/L13 funcionando. Esses carros e o P16 não foram remodelados nesta integração. O importador gera níveis de detalhe e malha de sombras; não foi feita nova medição comparativa de FPS.

## Limitações

Esta é uma escultura artística de resolução moderada, não um escaneamento fotográfico do monumento. O arquivo não fornece texturas PBR de pedra; o material foi adaptado no jogo. A leitura LEGO fica nas juntas discretas. A paisagem e a praia não foram revisadas nesta etapa. Dependendo da posição e do olhar no cockpit, halo, guarda-corpo e pontes podem ocultar partes do monumento; nenhuma dessas estruturas foi deslocada para produzir as capturas.

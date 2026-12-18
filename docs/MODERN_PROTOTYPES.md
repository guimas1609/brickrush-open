# P16.2 e C19.2 — revisão do desenho

## Abrir

- **P16.2 e C19.2 Studio.cmd:** Tab troca o protótipo; V compara .1/.2;
  1–5 escolhem perspectiva dianteira, lateral, superior, traseira e cockpit.
  Arraste para orbitar e use a roda do mouse para aproximar.
- **P16.2 e C19.2 Pista.cmd:** escolha P16.2 ou C19.2 e contra IA ou dois
  jogadores. J1: WASD/C/R ou GameSir (analógico/RT/LT/A/Y); J2: setas/End/Home.
  Start/Esc pausa. X/J limpa lente J1; Delete limpa J2. L compara a revisão
  de luz/verniz; B/G/T/K preservam as comparações de piso/spray/cenário/lente.

As entradas .1, estúdio anterior e laboratórios anteriores não foram
substituídos. O áudio permanece o anterior: nenhuma amostra Suno reprovada
foi colocada no jogo.

## Direção visual

A referência é a foto superior enviada pelo usuário, não uma certificação
de regulamento ou réplica dimensional de uma equipe/temporada específica.
O desenho mantém identidade própria, sem copiar marcas/patrocinadores.

- Bico contínuo com ponta arredondada e transição mais suave ao monocoque.
- Sidepods com entrada frontal escura, lábio, recorte inferior, canal superior
  e afunilamento em direção ao câmbio, em vez de cinco blocos retangulares.
- Cobertura de motor afunilada, airbox, barbatana central e saídas superiores.
- Asa dianteira com quatro lâminas de seção perfilada, curvatura e suportes;
  traseira com dois elementos, bordas elevadas e suportes separados.
- Assoalho com bordas e pequenas guias, difusor com sete aletas.
- Halo e espelhos mais finos; encaixes Technic mantidos em locais selecionados,
  sem transformar a carroceria inteira em blocos ou acrescentar logos LEGO.
- Capacete/ombros simples nas vistas externas; ocultos na primeira pessoa.
  Mãos humanas com luvas, volante e cockpit fechado são reutilizados.

P16.2 mantém vermelho predominante/dourado metálico; C19.2 mantém azul
profundo/laranja não metálico. As mesmas rodas aprovadas são herdadas do
modelo .1: pneus circulares, faces pretas côncavas, porca central e faixas
vermelhas do composto, sem raios cromados. A cor da porca segue a identidade,
como antes. O acabamento/reflexos em pista usam [PAINT_REVIEW.md](PAINT_REVIEW.md).

## Organização e compatibilidade

`p162_model.gd` herda os utilitários, rodas e cockpit de `p161_model.gd`, mas
constrói diretamente a nova carroceria: não cria/oculta a carroceria antiga.
Os dois protótipos usam o mesmo script, selecionado por `model_script` em
suas identidades. Materiais e inscrições são independentes por instância.

`PrototypeAssembly` continua montando rodas nos mesmos pivôs, volante/mãos
animados e asas nas mesmas peças destacáveis. `prototype_duel.gd` recebe
um catálogo de identidades, mantendo .1 como padrão; `modern_duel.gd`
seleciona apenas o catálogo .2. A pista, IA, checkpoints, colisões, física,
entre-eixos e câmeras aprovadas são compartilhados, não duplicados.

Os novos painéis usam 24 pontos por seção, normais suaves na lateral e
tampas separadas. Tampas de perfis côncavos são trianguladas, sem leque
central que cruze o contorno. Foram conferidas 41 malhas de painéis novos,
14.860 triângulos, sem normais inválidas ou tampas invertidas no ensaio.

Contagem da malha completa do estúdio, incluindo rodas, cockpit e capacete:

| Geração | Malhas | Triângulos | Materiais |
|---|---:|---:|---:|
| .1 | 487 | 135.820 | 21 |
| .2 | 453 | 139.376 | 25 |

Os números são iguais entre as duas identidades. São cerca de 2,6% mais
triângulos, com menos objetos de malha. Isso não garante o mesmo FPS: não
é um benchmark completo da corrida nem validação prolongada de memória.

## Verificação e limites

`tests/modern_prototypes.gd` captura antes/depois de cinco vistas por cor,
as três câmeras em pista e tela dividida e restauração. Testa seleção de
modelos, normais, pneus circulares, materiais separados, cockpit fechado,
capacete invisível na primeira pessoa, rodas apoiadas e asas destacáveis.
Relatório e prints: `build/modern_prototypes/`.

Resultado final: 35 verificações sem interface e 63 verificações gráficas
aprovadas, com 28 capturas reais. Também passaram as regressões do duelo
(.1, 41 verificações), controle (24), lente (38), iluminação (38) e
geometria anterior (16.596 vértices, nenhuma normal invertida). O ensaio
do controle usa entradas simuladas; não certifica um GameSir físico.
Não foi executado um ensaio de três voltas completas com a geração .2.

A foto mostra um carro real; estas versões continuam uma interpretação
estilizada de peças moldadas. Interior, piloto e entradas de ar são
simplificados, não uma reconstrução escaneada. As colisões são as caixas
aproximadas anteriores, não malhas físicas das novas superfícies. Não há
simulação aerodinâmica nova: guias, lâminas e difusor adicionais são visuais.
O aviso de sete texturas no encerramento da Godot já existia nas etapas
anteriores e permanece para investigação separada.

# LEGO Racing

**Continuidade atual — 21/10/2026:** o Cristo importado foi aprovado. Próxima revisão: ambiente, cores, iluminação, mata, paisagem e praia com aparência natural e cinematográfica. Ler [próxima etapa e referências salvas](docs/PROXIMA_ETAPA_RIO_REALISTA.md). As seções abaixo registram etapas anteriores e podem conter descrições superadas.

## Cristo Technic — etapa 4: cenário e identidade LEGO

Abra **Cristo Technic.cmd** para treino solo com P16.3. Cristo com rosto,
mãos e túnica refinados; encostas em peças, vegetação, praia, calçadão,
palmeiras e cidade organizada em quarteirões. Pontes com bases e encaixes.
**Traçado e dificuldade da etapa 3 preservados**, confirmados por comparação
exata dos pontos e inclinações. WASD ou controle; C/A câmera e R/Y recuperação
no trecho seguro, invalidando a volta atual. Ainda sem adversários, tela dividida
ou chuva. Prints reais antes/depois em `build/cristo/stage4/`; detalhes em
[docs/CRISTO_TECHNIC.md](docs/CRISTO_TECHNIC.md).

## P16.3 — nova avaliação de carroceria e pneus

**P16.3 Studio.cmd**: V compara .2/.3, 1–5 vistas e 6 aproxima a roda.
**P16.3 Pista.cmd**: testa o P16.3 contra C19.2, com IA ou dois jogadores,
Sol/Chuva, mantendo física, áudio e controles. Pneu com sulcos visuais,
borracha, ombros e marcações detalhados; face côncava e porca preservadas.
Entradas .2 intactas; C19.3 ainda não criado. Prints reais em `build/p163/`.
Detalhes e limites: [docs/P163.md](docs/P163.md).

## Laboratório Sol e Chuva — gráficos antes da .3

Abra **Laboratorio Sol e Chuva.cmd**. Escolha Chuva ou Sol no menu,
independentemente do carro e de um/dois jogadores. Chuva usa pista molhada,
gotículas e postes; Sol usa piso seco, sem chuva, spray, lente molhada ou
som de chuva. A pilotagem, P16.2/C19.2 e controles permanecem iguais.
Qualidade reduzida automaticamente na tela dividida; entradas antigas preservadas.
Prints reais e medições em `build/weather/`; implementação e limitações em
[docs/WEATHER_LAB.md](docs/WEATHER_LAB.md).

## P16.2 e C19.2 — nova carroceria

Abra `P16.2 e C19.2 Studio.cmd` para ver o novo desenho. **Tab** alterna
vermelho/dourado e azul/laranja; **V** compara .1/.2 no mesmo enquadramento;
**1–5** mostram frente em perspectiva, lateral, superior, traseira e cockpit.

`P16.2 e C19.2 Pista.cmd` leva os dois à pista, contra IA ou com dois
jogadores. Mantém pneus/rodas aprovados, mãos humanas, física, GameSir para
J1 e setas para J2. Inclui as etapas visuais e a revisão de pintura, com
**L** para comparar. As versões .1 e entradas anteriores permanecem.
Prints em `build/modern_prototypes/`; detalhes em
[docs/MODERN_PROTOTYPES.md](docs/MODERN_PROTOTYPES.md).

Olhar ao redor (J1): **analógico direito** ou **segurar botão direito do
mouse e arrastar**, com retorno suave ao soltar. Clique no analógico direito
centraliza. Funciona no cockpit e nas duas externas. Na entrada .2, **F6**
compara a nova cor quente suave com a neutra, sem trocar a iluminação.
Detalhes: [docs/CAMERA_COLOR.md](docs/CAMERA_COLOR.md).
Os refinamentos reservados para P16.3/C19.3 estão anotados em
[docs/NEXT_PROTOTYPES.md](docs/NEXT_PROTOTYPES.md).

Motor experimental a partir do `AUDIO F1.m4a` autorizado: **F7** compara
referência / áudio anterior na entrada .2 em pista. O original e os sons
anteriores foram preservados. É uma primeira avaliação, não timbre aprovado.
Detalhes: [docs/REFERENCE_AUDIO.md](docs/REFERENCE_AUDIO.md).

Refinamento do timbre aprovado: com a referência ativa, **F8** compara
sequências longas/transições/pneus/impactos refinados com a base aprovada.
O refinado fica ativo por padrão; os arquivos anteriores foram preservados.
Detalhes e limites: [docs/AUDIO_REFINEMENT.md](docs/AUDIO_REFINEMENT.md).

`Revisao Pintura.cmd` permite avaliar a luz anterior e o verniz nos carros
.1, sem mudar suas geometrias nem o shader das poças. Detalhes em
[docs/PAINT_REVIEW.md](docs/PAINT_REVIEW.md).

## Controle GameSir / padrão Xbox — jogador 1

Controle conectado também pode pilotar J1, sem remover WASD. Analógico
esquerdo: direção; RT: acelerar; LT: freio/ré; A: câmera; Y: restaurar;
Start/Menu: pausar/continuar; X: limpar lente no laboratório da etapa 5.
J2 continua nas setas, End e Home. O primeiro controle conectado fica com
J1; um segundo controle não assume J2 nesta versão. Escolha carro/modo com
o mouse no menu. Detalhes e limitações: [docs/GAMEPAD.md](docs/GAMEPAD.md).

## Laboratório de lente — etapa 5

Abra `Laboratorio Lente.cmd`. **K** compara as gotas na lente; **J** limpa
somente a lente do jogador 1 e **Delete** a do jogador 2. Cada tela tem seu
efeito independente, com centro protegido e gotas pequenas nas bordas.
Inclui as etapas anteriores (T cenário, G spray, L luz, B piso), IA ou dois
jogadores e as três câmeras. As outras entradas continuam preservadas.
Prints e relatório em `build/lens_lab/`; detalhes em
[docs/LENS_LAB.md](docs/LENS_LAB.md).

## Laboratório de ambientação — etapa 4

Abra `Laboratorio Ambientacao.cmd`. **T** compara a vegetação, o público e
os detalhes de circuito novos com o cenário anterior. Inclui as três etapas
anteriores (G água, L iluminação, B piso), contra IA ou em tela dividida.
J1: WASD/C/R; J2: setas/End/Home. As entradas anteriores foram preservadas.
Prints e relatório em `build/scenery_lab/`; detalhes em
[docs/SCENERY_LAB.md](docs/SCENERY_LAB.md).

## Laboratório de água — etapa 3

Abra `Laboratorio Agua.cmd`. **G** compara respingos/névoa dos pneus nos dois
carros, sem gotas na lente. Inclui iluminação e pista das etapas anteriores,
contra IA ou tela dividida; C/End alternam as três câmeras de cada jogador.
As entradas anteriores foram preservadas. Print/relatório em `build/water_lab/`;
detalhes em [docs/WATER_LAB.md](docs/WATER_LAB.md).

## Laboratório de iluminação — etapa 2

Abra `Laboratorio Iluminacao.cmd`. **L** compara luz/sombras/materiais novos
com a etapa 1; **B** compara os pisos. Mantém P16.1/C19.1, IA ou tela dividida
e as três câmeras. A correção do padrão de rugosidade, as capturas de reflexão
e os LEDs traseiros são exclusivos desta entrada durante a avaliação.
Prints e relatório em `build/lighting_lab/`; detalhes em
[docs/LIGHTING_LAB.md](docs/LIGHTING_LAB.md).

## Laboratório de pista molhada — etapa 1

Abra `Laboratorio Pista Molhada.cmd` para comparar o asfalto novo e anterior
com **B**, na reta de largada e entrada da primeira curva. Inclui escolha de
P16.1/C19.1, contra IA ou tela dividida. J1: WASD/C/R; J2: setas/End/Home.
Spray e gotas na câmera continuam desligados; as entradas anteriores não
foram alteradas. Detalhes e verificação: [docs/WET_TRACK_LAB.md](docs/WET_TRACK_LAB.md).

## P16.1 e C19.1 — dois carros

Abra **`Dois Carros.cmd`**. Escolha o carro do jogador 1: P16.1 (vermelho/dourado) ou C19.1 (azul/laranja). No menu, escolha **Dois jogadores** para tela dividida horizontal, ou **Contra IA** para treino individual com o outro carro na pista. O modo de dois jogadores vem selecionado.

| Ação | Jogador 1 — parte superior | Jogador 2 — parte inferior |
|---|---|---|
| Acelerar / frear / ré | W / S | Seta para cima / para baixo |
| Direção | A / D | Setas esquerda / direita |
| Alternar três câmeras | C | End |
| Restaurar apenas seu carro | R | Home |

Esc pausa os dois; F11 alterna tela cheia; M silencia o áudio; V controla o movimento sutil das câmeras. As três vistas são cockpit, externa próxima e externa distante. Os carros podem colidir. Voltas e checkpoints são independentes no modo local. Contra IA, a condução automatizada é conservadora, sem ultrapassagens deliberadas.

O modelo, as rodas e as partes destacáveis são compartilhados; nomes e materiais vêm de configurações independentes. A física aprovada foi preservada. O áudio permanece apenas no jogador 1 nesta etapa, inclusive no modo local; uma ambiência atende à sessão. O spray dos pneus continua suspenso até a nova referência.

`P16.1 Studio.cmd` e `P16.1 Pista.cmd` continuam disponíveis. O teste novo é separado da cena principal anterior. Detalhes e validação estão em `docs/PROTOTYPE_DUEL_VALIDATION.md`.

Protótipo de treino livre em Godot **4.6.3 Standard**, GDScript tipado e Jolt. Monoposto de peças montadas, circuito de aproximadamente 600 m, suspensão por raycast, duas câmeras e asas destacáveis.

**Nova cena padrão:** cockpit reconstruído com halo, mãos, braços, painel integrado, peças com bordas arredondadas, céu HDRI, iluminação de pista, asfalto com reflexos e chuva visual. Usa **Forward+ / Vulkan**. A chuva é uma direção visual inicial: a aderência ainda mantém a calibração do treino seco; não existe sistema climático dinâmico completo.

## Abrir e jogar

**A Godot já está instalada localmente em `tools/godot`. Dê dois cliques em `Jogar.cmd` para abrir o jogo diretamente.** O roteiro centralizado de teste está em [`JOGAR.md`](JOGAR.md). As instruções abaixo também permitem abrir o projeto no editor.

`JogarLeve.cmd` abre o treino seco anterior em Compatibility. A nova cena inicia dentro do cockpit; C alterna para a câmera externa.

1. Obtenha a versão **Standard para Windows x86_64** em https://godotengine.org/download/archive/4.6.3-stable/ e extraia o arquivo. Não é necessária a edição .NET.
2. No gerenciador de projetos da Godot, escolha **Importar**, selecione `project.godot` nesta pasta e abra o projeto.
3. Aguarde a importação e pressione **F5** para abrir a nova cena principal, `scenes/reference_stage.tscn`. `scenes/main.tscn` preserva o treino seco anterior para comparação.

| Tecla | Ação |
|---|---|
| W | Acelerar |
| S | Frear; manter pressionado após parar para dar ré |
| A / D | Direção progressiva |
| C | Alternar câmera externa e cockpit |
| F11 | Alternar tela cheia |
| M | Silenciar / reativar todos os sons |
| V | Desligar / ligar movimento sutil do cockpit |
| R | Restaurar carro na reta de largada |
| Esc | Pausar / continuar |

Cruze a faixa quadriculada para iniciar o cronômetro. Passe pelos quatro setores na ordem e retorne à chegada. Contramão, checkpoint omitido, escape prolongado ou reposicionamento invalidam a volta. A transmissão é automática. Segure S até parar e mantenha por 0,35 segundo para engatar ré; o painel mostra RÉ. A velocidade de ré tem limite de 25,2 km/h, com aceleração progressiva. W freia o movimento de ré antes de retomar o avanço. W e S juntos apenas freiam. Use R para restaurar o carro.

Para um piso amplo de avaliação, abra `scenes/test_area.tscn` e pressione F6. Essa cena não contabiliza voltas.

## Linha de comando e VS Code

Os scripts aceitam o caminho completo do executável, sem exigir alteração do PATH:

```powershell
.\tools\run.ps1 -Godot 'C:\caminho\Godot_v4.6.3-stable_win64.exe'
.\tools\run.ps1 -Godot 'C:\caminho\Godot_v4.6.3-stable_win64.exe' -TestArea
.\tools\verify.ps1 -Godot 'C:\caminho\Godot_v4.6.3-stable_win64_console.exe'
```

Use preferencialmente o executável `_console.exe` para testes. As tarefas do VS Code usam `godot` no PATH. A extensão Godot Tools é sugerida; a edição de cenas continua na Godot. Para usar o VS Code como editor externo, configure **Editor Settings > Text Editor > External** com o caminho de `Code.exe` e os argumentos `{project} --goto {file}:{line}:{col}`.

## Estrutura e ajustes

O circuito recebeu uma primeira passagem de materiais mais naturais: asfalto com mapas de cor e relevo, faixa emborrachada de frenagem, linhas de bordo, concreto, brita, grama, cercas de segurança, árvores, boxes e sinalização. Recursos de origem e licenças estão em `assets/THIRD_PARTY.md`. As árvores usam imagens derivadas de um modelo 3D para preservar desempenho; a pista ainda está em desenvolvimento visual.

`scripts/circuit_art.gd` organiza o entorno e `assets/shaders` contém os materiais. O traçado, os checkpoints e a física de contato permanecem iguais. Para revisar visual e desempenho, execute a Godot com `--path . --script res://tests/circuit_visual.gd`; esse teste exige janela, mede uma amostra estática em 1080p e grava relatório e capturas em `build/`.

O áudio combina motor, vento, derrapagem, piso irregular e impactos. A cena principal usa três ciclos de uma gravação de V12, com rotação contínua e mistura pela carga, sem corte artificial de volume nas trocas. O perfil sintetizado continua disponível como alternativa nas cenas básicas. M controla todas as camadas. Origem e licença estão em `assets/audio/RECORDED_V12.md`.

O cockpit possui volante animado, painel de velocidade/marcha/RPM e nove luzes de rotação. O motor usa transmissão automática simplificada com relações de marcha, acoplamento progressivo em baixa velocidade e histerese nas trocas. A câmera reage de forma limitada à aceleração e à rugosidade; V desativa esses movimentos. As rodas possuem raios visíveis e rotação proporcional ao deslocamento, inclusive em ré. A câmera externa amplia suavemente o campo de visão de 49° até 52,5° com a velocidade; o cockpit mantém campo de visão fixo.

O piloto da cena detalhada usa luvas claras e mangas azul-escuras foscas. A câmera foi afastada da cobertura traseira, com folga limitada para movimentos da cabeça e visualização externa separada. A vibração de corrida continua ativa. Os freios receberam resposta mais rápida ao teclado e distribuição dianteira; os parâmetros ficam em `VehicleConfig` e a velocidade de aplicação do pedal em `DriverInput.brake_rise_rate`.

- `scenes`: sessão principal, circuito, carro e área de testes.
- `scripts`: física, entrada, peças, câmeras, geração de circuito e sessão.
- `resources/f1.tres`: parâmetros editáveis de massa, motor, freios, suspensão, pneus e aerodinâmica.
- `resources/asphalt.tres`, `curb.tres`, `runoff.tres`: aderência e resistência das superfícies. O multiplicador de umidade permanece em 1.
- `tests`: testes de física, ciclo de peças e validação de voltas.
- `docs`: arquitetura e roteiro de verificação manual.

Abra `scenes/test_track.tscn`, selecione a raiz e use **Gerar circuito editável** no Inspetor. Salve a cena para persistir a geometria; os nós gerados podem ser editados visualmente. Gerar novamente substitui o grupo `Generated`. As áreas de checkpoint devem acompanhar alterações manuais de traçado; o detector de saída de pista usa a linha central definida em `track.gd` e deve ser atualizado junto com ela.

## Estado da validação

Verificado em 19/10/2026 com a Godot 4.6.3 instalada localmente: importação e compilação concluídas, 19 verificações do teste básico aprovadas e três voltas físicas automatizadas completadas em 123,50 segundos simulados. Os três testes estáticos também passaram. O teste básico em execução acelerada emitiu um aviso do sistema de tarefas do Jolt, sem falhas nos resultados; o teste de três voltas terminou sem esse aviso. A revisão visual, a avaliação humana da pilotagem e a medição de desempenho em 1080p continuam pendentes.

Não há exportação Windows pré-gerada. Após validar no editor, instale os templates **4.6.3** em **Editor > Manage Export Templates**, adicione o preset Windows Desktop em **Project > Export** e exporte para `build/LEGO Racing.exe`.

Iluminação chuvosa: parâmetros em resources/rainy_environment.tres. Veja docs/ENVIRONMENT_LIGHTING.md para panorama, sombras, reflexos e medição em volta completa. O PNG gerado é usado apenas no horizonte; o HDRI continua fornecendo iluminação. Os testes gráficos e comparações estão em build/environment/.

O carro F1 está calibrado para alcançar 200 km/h na reta (teste com saída de curva a 90 km/h). Vento e traços periféricos crescem até essa velocidade. A versão principal usa trechos transformados de uma gravação publicada como V12 de F1, de monsteruno/Freesound: crédito e condições em assets/audio/RECORDED_V12.md; preservar esse arquivo ao distribuir o projeto.






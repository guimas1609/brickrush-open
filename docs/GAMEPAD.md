# Controle para jogador 1

Conecte o GameSir ao Windows e abra a entrada desejada, por exemplo
`Laboratorio Lente.cmd`. Selecione o carro e modo com o mouse. Os comandos
de pista usam o mapeamento padrão Xbox reconhecido pela Godot:

| Comando | Controle |
|---|---|
| Direção progressiva | Analógico esquerdo, horizontal |
| Aceleração proporcional | RT |
| Freio / ré após parar | LT |
| Alternar três câmeras J1 | A |
| Restaurar carro J1 | Y |
| Pausar / continuar | Start / Menu |
| Limpar lente J1 na etapa 5 | X |
| Olhar ao redor J1 | Analógico direito |
| Centralizar olhar J1 | Clique no analógico direito |

WASD/C/R continuam disponíveis para J1. J2 permanece nas setas/End/Home;
nesta versão não há atribuição de um segundo controle a J2. Não há vibração
nem um novo menu navegável por controle nesta entrega. As teclas dos
laboratórios continuam funcionando.

O controle conectado primeiro é escolhido automaticamente. Se outro for
conectado, não rouba o comando. Desconectar remove os eventos do dispositivo
anterior e solta os comandos para evitar aceleração presa; se houver outro
dispositivo conectado, ele passa a ser selecionado. Reconectar atualiza o
mapeamento sem reiniciar o jogo. Os eventos ficam associados ao ID real,
não ao número zero fixo.

Zona morta: 16% na direção e 6% nos gatilhos, com saída proporcional no
restante do curso. Mantém-se a suavização de comandos e toda a física
aprovada; não foi alterada a taxa de giro do volante na simulação.
O olhar tem zona morta radial de 20% e retorno suave ao centro ao soltar.
Também pode ser usado com botão direito do mouse segurado e arraste.
Veja [CAMERA_COLOR.md](CAMERA_COLOR.md) para limites e comportamento.

## Compatibilidade e teste

Não sabemos o modelo exato nem o modo de conexão do GameSir. Os nomes de
botões Xbox não garantem por si só que o aparelho esteja no mesmo modo de
entrada. Se o jogo não responder ou os eixos estiverem trocados, conferir
o reconhecimento no Windows e consultar o manual do modelo para seu modo
PC/XInput; não foi presumido um atalho de troca de modo nem aplicado driver.

A implementação usa ações e eventos padronizados da Godot, conforme a
[documentação oficial de controles e zonas mortas](https://docs.godotengine.org/en/4.6/tutorials/inputs/controllers_gamepads_joysticks.html).

`tests/gamepad_input.gd` injeta eventos sintéticos em um ID separado para
verificar direção/sinal, gatilhos, zona morta, botões, isolamento de J2,
ausência de duplicação, desconexão e preservação do teclado. Também testa
RT, A, X e pausa/retomada na cena completa com dois jogadores.
As 24 verificações passaram; também passaram as regressões de dois carros
(41), lente (38) e integridade estática (3).
Isso **não substitui testar o GameSir físico**: nenhum controle apareceu na
enumeração da execução de teste sem janela. Não foi certificada conexão
USB, Bluetooth ou receptor de um modelo específico.

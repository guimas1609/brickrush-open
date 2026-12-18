# Olhar ao redor e cor — P16.2 / C19.2

J1: segurar botão direito do mouse e movimentar o mouse, ou inclinar o
analógico direito do controle. Ao soltar, o olhar volta suavemente ao centro.
Clicar o analógico direito centraliza. O mouse só fica capturado durante o
arraste; pausa, perda de foco, restauração e troca de câmera o liberam.
Na tela dividida, mouse e primeiro controle comandam apenas J1. J2 mantém
suas três câmeras com End; não foi adicionado segundo mouse/controle.

Funciona nas três vistas: rotação da cabeça no cockpit e órbita nas externas,
mantendo consulta de obstáculos do sistema anterior e altura mínima.
Limites: 110 graus para cada lado, aproximadamente 37 graus na vertical.
Não é uma câmera livre que atravessa o circuito ou gira indefinidamente.

Na entrada P16.2 e C19.2 Pista, F6 compara cor quente suave / neutra.
Uma curva RGB de 256 amostras aquece meios-tons e aumenta discretamente
a saturação; não altera luzes, sombras, poças, materiais ou o HUD.
Ambos os jogadores compartilham a mesma correção de ambiente.
L continua comparando iluminação/verniz, independentemente de F6.

Referência da implementação:
https://docs.godotengine.org/en/4.6/classes/class_environment.html
(`adjustment_color_correction`, GradientTexture1D).

O refinamento de carroceria .3 está reservado em NEXT_PROTOTYPES.md.

Validação: tests/camera_color.gd verifica zona morta, controle selecionado,
centralização, mouse nas três vistas, pausa/foco/restauração, isolamento de
J2, obstáculo e independência entre F6 e L. São 62 verificações sem interface
e 80 com renderização, incluindo 18 capturas em build/camera_color/.
Também passaram as 24 verificações anteriores do controle e as 41 do duelo.
O controle foi exercitado com eventos simulados, não um GameSir físico.
O aviso anterior de sete texturas ao encerrar continua fora desta etapa.

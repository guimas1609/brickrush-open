# Revisão do checklist — 23/10/2026

- [x] Sombra do carro: cascata próxima dedicada aos pneus/assoalho, bias menor e transições entre cascatas. Conferido no P16.4 e P16LEGO no Egito.
- [x] Areia: 112 partículas por pneu, duração de 1,25 s, plumas maiores e mais densas; passagem pela duna reforçada. Continua dependente do contato com areia e termina ao retornar ao asfalto.
- [x] Quebra em obstáculos: troncos dos coqueiros, estrutura das arquibancadas, pilares e caixas laterais com colisão. Desmontagem conectada a todos os protótipos do Rio e à sessão do Egito; rodas e peças soltam em impacto forte, com remontagem automática. Toques leves não desmontam tudo.
- [x] Rio à noite: mais pontos de luz com alcance maior e pequeno aumento do preenchimento lunar.
- [x] Fumaça: billboards preservam a escala das partículas, sem projetar sombras; o brilho leve do asfalto noturno não ativa mais spray de água. Fumaça restrita aos pneus traseiros em derrapagem extrema no seco.
- [x] Torcida no Rio: quatro arquibancadas, 292 espectadores, plataformas apoiadas no terreno e projetores próprios à noite; disponível em sol, chuva e noite.

## Capturas reais

Executadas no Godot 4.6.3, Forward+, em 1280×720.

| Etapa | Antes | Implementado |
| --- | --- | --- |
| Sombra, P16.4, mesma câmera | [Antes](../build/egypt/gameplay_review/sun/before_revision_orbit.png) | [Depois](../build/egypt/gameplay_review/sun/after_revision_orbit.png) |
| Areia, mesmo percurso | [Antes](../build/egypt/gameplay_review/sun/before_revision_dust.png) | [Depois](../build/egypt/gameplay_review/sun/after_revision_dust.png) |
| Rio noturno, mesma câmera | [Antes](../build/checklist_review/before_rio_2_crowd.png) | [Depois](../build/checklist_review/after_rio_2_crowd.png) |
| Rio de dia | [Antes](../build/checklist_review/before_rio_0_crowd.png) | [Depois](../build/checklist_review/after_rio_0_crowd.png) |
| Rio com chuva | [Antes](../build/checklist_review/before_rio_1_crowd.png) | [Depois](../build/checklist_review/after_rio_1_crowd.png) |

Outras capturas: [P16LEGO e sombra](../build/egypt/gameplay_review/sun/car_9/final_orbit.png), [P16LEGO na areia](../build/egypt/gameplay_review/sun/car_9/final_dust.png), [batida real no coqueiro](../build/checklist_review/palm_collision.png), [batida real na arquibancada](../build/checklist_review/crowd_collision.png), [condução noturna](../build/checklist_review/after_rio_night_driving.png).

## Validação

- `checklist_integration.gd`: zero falhas. Batidas físicas em coqueiro/arquibancada, 80 peças e quatro rodas, recuperação do carro, quatro torcidas nos três climas, fumaça apenas no drift extremo e água apenas na chuva.
- `lego_crash_review.gd`: zero falhas. P16LEGO, impacto leve/forte, pausa, recuperação, cancelamento por R e batida física no guarda-corpo. Índice do carro atualizado para o roster atual.
- `crowd_kit_check.gd`: kit reutilizável, versões S/M/L, público em pé e 505 espectadores preservados no Egito. Folga mínima amostrada do asfalto: 8,30 m.
- `smoke_threshold_review.gd`: zero falhas, distinguindo condução normal, drift extremo e chuva.
- `egypt_gameplay_capture.gd`: contatos reais nos quatro pneus, areia termina no asfalto, poeira ativa na duna. Validado com P16.4 e P16LEGO.

As capturas são automatizadas; ainda falta avaliar sensação e desempenho em uma volta manual completa. A quebra é uma animação de peças com remontagem, não deformação física individual da carroceria. A torcida permanece protegida por suas estruturas; os espectadores não são arremessados. Nos prints ainda aparecem repetição de vegetação e detalhes do terreno preexistentes.

O ambiente restrito emite mensagens de certificado e cache de shaders do Godot. Elas não impediram a execução ou a gravação dos prints. As próximas execuções do agente usam `--audio-driver Dummy`, sem modificar o áudio normal do jogador.

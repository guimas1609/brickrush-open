# Pesquisa de áudio clássico — 21/10/2026

Foram consultadas as páginas originais dos candidatos abaixo. Não foi incorporado nenhum novo arquivo de terceiros nesta revisão: não foi validada uma biblioteca nova de ciclos sustentados que substituísse os três ciclos já disponíveis no jogo.

| Fonte | Autor e licença indicada | Adequação |
|---|---|---|
| [V12 Formula One Engine](https://freesound.org/people/monsteruno/sounds/67893/) | monsteruno; Sampling+ 1.0 | Fonte já usada e transformada no jogo; mono, 22,05 kHz, 56 kbps. Mantidos os arquivos e créditos existentes em `assets/audio/RECORDED_V12.md`. |
| [motor.wav](https://freesound.org/people/lmnmrn/sounds/197219/) | lmnmrn; CC0 | Autor descreve ignição de F1, 13,92 s, estéreo 48 kHz. Candidato para partida, não validado como banco de rotações sustentadas V10/V12. O original exige login; não foi acessado. |
| [racing car engine sound loops](https://opengameart.org/content/racing-car-engine-sound-loops) | domasx2; CC0 na página | Os arquivos diferem apenas na afinação e derivam de uma partida de carro genérico; não correspondem à direção F1 clássica aguda. |
| [Engines — Startup, Idle & Rev](https://opengameart.org/content/engines-startup-idle-rev) | dklon; CC BY-SA 3.0 | Coleção de motocicletas; descartada para motor principal de F1. |

## Integração entregue

O modo “Clássico ajustado” reutiliza os ciclos V12 já creditados, com uma trajetória comum de afinação, mistura de potência constante, resposta de carga e filtro por motor, redução e subida de marcha com envelope suave. O modo anterior permanece no menu; F7 alterna durante o treino. Nenhum arquivo-fonte anterior foi substituído.

Em duas telas, cada motor possui filtro e leve separação estéreo próprios, ambos com ganho reduzido. Vento e chuva são compartilhados: o vento acompanha a maior velocidade dos dois carros e cresce sem duplicar a camada. Há limiter no barramento final já existente.

Comparação reproduzível: `tests/rio_audio_capture.gd` grava o mesmo roteiro de rotação e carga, em `build/rio_immersion/audio_before.wav` e `audio_after.wav`. É uma bancada sonora; não é uma volta física nem autentica RPM do carro original gravado. A avaliação subjetiva de timbre permanece com o jogador.

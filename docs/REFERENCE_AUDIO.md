# Motor por referência — primeira versão de avaliação

Entrada: P16.2 e C19.2 Pista.cmd. F7 alterna o perfil da referência enviada
com o perfil anterior, preservado junto de sua licença e créditos.
M continua silenciando o jogo; pausa suspende as vozes e a transmissão.
Não há som próprio da IA nem duplicação da ambiência no modo local.

O motor mistura três trechos contínuos da referência, normalizados para
volume comparável, com correção da emenda e sem blocos silenciosos.
Afinação acompanha engine_revs; carga afeta volume e abertura de um filtro
exclusivo do motor. Vento/chuva/pneus/impactos não passam por esse filtro.
Trocas usam a queda de rotação da transmissão existente e um alívio curto
de 3 dB, não um áudio avulso de troca. Física e relações não foram alteradas.
F7 baixa o volume antes de substituir os ciclos e depois os reintroduz
suavemente; reutiliza as mesmas três vozes, sem criar novas em cada troca.

Preparação: tools/prepare_user_f1.py. Origem, autorização e limitações:
assets/audio/user_f1/README.md e manifest.json. A faixa alta selecionada tem
aproximadamente 1,85 s; baixa/média, cerca de 0,62 s cada. São faixas
relativas da gravação, não RPM medidos ou confirmação do tipo de motor.
Os loops curtos podem revelar repetição e a fonte AAC limita a qualidade.
Não houve aprovação subjetiva de timbre pelo agente: a comparação deve
ser ouvida por Paulo durante a pilotagem.

Esta etapa não conclui os sons de pneus, colisões ou som espacial de IA.
Também não confirma o upload anterior ao Suno e não consumiu créditos lá.

## Verificação

- tests/reference_audio.gd: 30 verificações na cena .2 em tela dividida,
  incluindo PCM importado sem compressão, F7, filtro exclusivo, ausência
  de sample de troca, contagem de vozes/buses, pausa, mute e restauração.
  Captura o mesmo roteiro temporal de RPM/carga antes/depois (9,5 s), em
  build/reference_audio/previous.wav e reference.wav. A bancada controla
  RPM/carga para comparação, não simula uma corrida completa.
- tests/audio_capture.gd -- --reference: ensaio separado com física real
  de aceleração progressiva, trocas, desaceleração, frenagem e ré.
  Gravação: build/reference_engine_driving_review.wav, cerca de 18 s.
- tools/verify_reference_audio.py: confere fonte intacta pelo SHA256,
  ausência de clipping e silêncio nos ciclos, continuidade das extremidades
  e métricas das duas capturas e do ensaio físico. Isso não comprova que
  a emenda seja imperceptível ou que a fonte esteja livre de todos os ruídos.
- Regressões: estabilidade/transmissão sem falhas, 62 verificações de
  câmera/cor sem interface e integridade estática do projeto aprovadas.

As execuções gráficas ainda apresentam o aviso anterior de sete texturas
no encerramento. Não foi feito benchmark de áudio ou ensaio prolongado.

Referências de implementação: filtro do motor e PCM/loop de WAV na Godot:
https://docs.godotengine.org/en/4.6/classes/class_audioeffectlowpassfilter.html
https://docs.godotengine.org/en/4.6/classes/class_audiostreamwav.html

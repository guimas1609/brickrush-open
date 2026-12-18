# Áudio do protótipo

`engine_loop.wav`: fonte sintetizada original, mono PCM 16-bit, 22050 Hz, um segundo. Mistura de harmônicos de 100 Hz com modulação periódica de 50 Hz; frequências inteiras para continuidade do loop. Não utiliza gravações ou amostras de terceiros.

`wind_loop.wav`, `tire_loop.wav` e `rumble_loop.wav` combinam ruído filtrado e componentes periódicos. `shift.wav` e `impact.wav` são transientes curtos sintetizados. Todos os arquivos são originais e possuem o mesmo formato mono PCM 16-bit/22050 Hz.

Loop, tom e volume são controlados por `scripts/engine_sound.gd`. É uma referência provisória, não uma reprodução acústica de um modelo real de Fórmula 1. M silencia todas as camadas. A reprodução acompanha a pausa do jogo e é interrompida ao encerrar a sessão.


## Perfil V12 inspirado nos anos 1990
`v12_load.wav` e `v12_coast.wav` são fontes originais sintetizadas, mono PCM 16-bit, 44100 Hz, dois segundos. O gerador reproduzível está em `tools/synthesize_v12.py`: pulsação de seis ignições por volta, referência de 9000 rpm, harmônicos e modulação periódica, pico normalizado a 0,84. Não são gravações de vídeos nem reprodução acústica fiel de um modelo específico. Carga e desaceleração são misturadas conforme o pedal, com pitch acompanhando as rotações aproximadas do jogo.

A cena de referência usa o V12 em volume maior; o modo leve mantém o áudio anterior. O vento cresce com a velocidade. Todas as vozes passam pelo barramento RacingMix, com AudioEffectHardLimiter em −1 dB para controlar picos e clipping, conforme a documentação oficial: https://docs.godotengine.org/en/stable/classes/class_audioeffecthardlimiter.html . M silencia ambas as camadas V12 e os demais efeitos. Esc pausa a reprodução. O volume final percebido depende do computador e dos alto-falantes.


Atualização: a cena principal usa agora três trechos transformados de uma gravação publicada como V12 de Fórmula 1, com mistura por rotação. Os WAVs sintetizados permanecem como alternativa via add_v12_profile(false); o modo leve conserva o motor antigo. Créditos, licença e limitações: RECORDED_V12.md.

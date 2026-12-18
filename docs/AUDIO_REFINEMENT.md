# Refinamento do áudio aprovado

O usuário aprovou o timbre do AUDIO F1 na rodada anterior. Os três arquivos
aprovados e seu manifesto continuam intactos em assets/audio/user_f1/.
O original AUDIO F1.m4a também é preservado e conferido por SHA256.

## Comparação no jogo

Abra P16.2 e C19.2 Pista.cmd. F7 continua alternando referência / V12 antigo.
Com referência ativa, F8 alterna refinado / base aprovada. O refinado é o
padrão novo; desligar F8 restaura os três ciclos e o comportamento de mistura,
pneus e impacto da base aprovada. A mudança é feita com fade. M silencia;
Esc pausa; restauração limpa envoltórias e impactos. Um único motor e uma
única ambiência são mantidos na tela dividida, sem áudio espacial da IA.

## O que mudou

- Sequências baixa/média/alta de 4,07 / 8,91 / 11,50 s, contra 0,62 / 0,62 /
  1,85 s. Combinam o trecho aprovado e outros trechos estáveis da mesma
  referência, com afinação fixa para a mesma âncora, emendas alinhadas por
  correlação e crossfade. Não há modulação aleatória de RPM em tempo real.
  Não são segundos inteiramente inéditos: a sequência reutiliza alguns
  trechos. Continua existindo repetição; a meta é torná-la menos evidente.
- Uma única trajetória suavizada em frequência comanda a afinação de todas
  as vozes e sua mistura, em vez de pesos imediatos com afinações atrasadas.
  Crossfade de potência constante, carga com ataque/soltura distintos e
  filtro exclusivo do motor. Sem duplicar uma faixa independente de coast.
- Subida de marcha: alívio de até 2 dB por 90 ms; redução: até 0,7 dB por
  65 ms. O tom segue a transmissão existente, sem sample avulso ou explosão
  adicionada. Sem mudança de física, relações ou RPM máximos.
- Atrito molhado de banda larga, sem tom fixo. Depende de slip/velocidade/
  contato com chão e tem envoltória suave. Não toca só por esterçar parado.
- Impactos procedurais leves/médios/fortes, sem nota metálica sustentada.
  Três players fixos, no máximo duas instâncias por tipo (seis no total),
  usando o sinal físico e o cooldown já existentes. Não aumenta o limite
  de fragmentos ou altera a colisão física. Pausa/mute/reset contemplam o pool.

Geradores reproduzíveis: tools/refine_racing_audio.py e os manifestos nos
dois diretórios novos. Novos ciclos/efeitos importados em PCM sem compressão.
As gravações de motor continuam sujeitas à autorização e proveniência do
arquivo fornecido; os efeitos de borracha/impacto são procedurais originais.

## Limites

Não houve aprovação subjetiva desta rodada pelo agente. Ciclos mais longos
e emendas com continuidade numérica não garantem ausência de repetição ou
artefatos perceptivos. A fonte é AAC e não fornece RPM/carga calibrados.
O áudio de pneus não é uma gravação de pneu real; impactos não distinguem
tipo de barreira/material atingido. Esses pontos dependem da escuta de Paulo.
Não foi usado Suno, nem consumidos créditos externos.

## Testes e evidências

tests/refined_mix.gd verifica a curva compartilhada, potência constante,
suavização, alívio de marcha e reset. tests/audio_refinement.gd exercita o
modo local, captura o mesmo roteiro temporal antes/depois (12 s), testa F8,
F7, mute, pausa, restauração, pneus parados/em voo e pool de colisões.
Gravações e print atual em build/audio_refinement/.
tools/verify_refined_audio.py mede clipping, silêncio, continuidade,
distribuição espectral e correlação no período do ciclo antigo. As métricas
de correlação/espectro são diagnósticas, não uma nota de realismo auditivo.
tests/audio_capture.gd -- --reference --refined captura também a sequência
com física real em build/refined_engine_driving_review.wav.

Os avisos anteriores de cache e sete texturas ao encerrar a Godot permanecem;
esta etapa não os corrige nem constitui benchmark prolongado de desempenho.

Resultado desta rodada: 7 verificações da mistura pura, 35 da integração
gráfica e 62 de regressão de câmera/cor sem falhas; ensaio físico de áudio
concluído, sem amostras saturadas nas capturas. Nas quatro bandas espectrais
medidas (250–10.000 Hz), a distribuição relativa dos ciclos novos ficou a
até cerca de 0,67 dB da base. Isso dá suporte à preservação da assinatura
espectral, mas não substitui a aprovação do timbre pelo jogador.

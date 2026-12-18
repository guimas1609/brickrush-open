# Estabilidade e áudio contínuo — 20/10/2026

## Implementação

Mantidos Jolt, física a 120 Hz, carroceria, câmeras, superfícies e interfaces de danos/reposicionamento. Não foi importado código dos repositórios pesquisados; GEVP serviu como referência conceitual.

As forças laterais agora reservam sua parcela do círculo de aderência antes de limitar a força motriz de cada pneu traseiro. A entrega de acelerador é progressiva. Uma assistência limitada por torque combina direção solicitada, velocidade angular e deslizamento lateral, apenas com pelo menos três rodas apoiadas e acima de 3 m/s. Não altera posição, velocidade ou orientação diretamente. Atrito longitudinal de baixa velocidade permite repouso sem congelar o corpo. Potência nominal recalibrada de 20500 para 24000 N para preservar a meta de 200 km/h com o novo limite de tração. O freio tem prioridade sobre potência residual da suavização.

Configuração editável em `VehicleConfig`: `traction_fraction`, `throttle_response`, `stability_yaw_gain`, `stability_slip_gain`, `stability_torque_limit`, `resting_speed`, `resting_response`. Valores menores de assistência reduzem a ajuda; torque limitado mantém a possibilidade de perda de controle.

A transmissão usa relações `[4, 3, 2.35, 1.9, 1.6, 1.38]`, diferencial 4, raio físico das rodas, marcha lenta de 3500 RPM e limite de 15500 RPM. Acoplamento progressivo até 6 m/s; troca acima de 14200 RPM, redução abaixo de 8500 RPM com proteção contra excesso e intervalo mínimo de 0,45 s de simulação. A rotação é suavizada, sem relógio de parede. Não é uma transmissão física completa com inércia e embreagem simuladas individualmente.

Interfaces adicionais do carro: `engine_rpm`, `engine_load`, `gear_changed(previous, current)` e `stability_torque` para diagnóstico. `gear`, `engine_revs()`, controles e sinais anteriores continuam disponíveis. Restauração limpa carga, acelerador entregue, RPM, marcha e temporizador.

## Áudio

Foi identificado um erro no cálculo dos pontos de repetição: o tamanho dos bytes de um WAV comprimido era dividido por dois como se fosse PCM. Agora a duração e a taxa de amostragem definem o número de quadros, inclusive para os demais sons comprimidos.

Os três trechos do motor passaram de 0,94 s para aproximadamente 2,85 s, importados em PCM de 16 bits. A emenda teve sua ordem corrigida; a preparação também reduz a variação lenta de volume e corrige a diferença entre as amostras das extremidades. O manifesto registra os novos trechos da mesma fonte e as transformações. Créditos e licença foram preservados em `assets/audio/RECORDED_V12.md`.

Mistura com pesos de potência constante e afinação contínua pela rotação. Carga controla volume; não existe corte de volume nem som de troca sintético no perfil gravado. Desaceleração usa as mesmas três vozes em menor carga, evitando uma cópia da faixa intermediária com fase independente. Vento, pneus, impactos, mute e pausa foram preservados. A fonte continua sendo uma prévia mono comprimida; este trabalho não a transforma em uma biblioteca profissional de cockpit.

## Resultados

| Ensaio | Antes | Depois |
|---|---|---|
| Desalinhamento inicial ±0,573°, entrada 90 km/h, 3 s acelerando na reta | ±3,910 m; ângulo final ±2,085° | ±0,901 m; ângulo final ±0,474° |
| Repouso após acomodação, 60 s, piso plano | aproximadamente 1,01 m de deslocamento | 0,0285 m |
| 200 km/h na reta, entrada 90 km/h | 3,35 s / 137,26 m | 3,53 s / 139,47 m |
| Frenagem de 200 km/h até menos de 0,5 m/s | 64,63 m / 2,75 s | 64,64 m / 2,75 s |
| Três voltas físicas automatizadas | 120,67 s simulados | 120,43 s simulados |
| Volta medida a 1080p após uma volta de aquecimento | 64,14 FPS; P95 20,817 ms | 66,10 FPS; P95 19,799 ms |

Redução de desvio de aproximadamente 77%; não houve crescimento do ângulo inicial ou preferência por um lado no ensaio. Velocidade final nesse teste de três segundos: 182,4 km/h; a chegada a 200 km/h é verificada separadamente na mesma reta. O desempenho variou aproximadamente +3,1% em FPS, sem regressão superior a 10%. São duas medições, sem inferência de ganho estatístico. A última revisão de prioridade de freio foi verificada funcionalmente após a medição gráfica.

Curvas espelhadas a 72 km/h com 25% de direção e aceleração produziram ângulos de aproximadamente ±45,51° após dois segundos. Direção retornou ao centro após liberação. Teste de curva excessiva a 200 km/h atingiu telemetria de derrapagem 1,0; assistência não elimina perda de aderência. Em voo, torque de assistência igual a zero. Motor teve variação máxima de aproximadamente 199 RPM por passo, sem alternância rápida de marchas. Esses números não substituem avaliação humana da pilotagem.

Nos ciclos preparados: diferença entre amostras das extremidades igual a zero e nenhum bloco silencioso de 20 ms. Variação RMS P90/P10: 2,98–3,74 dB, antes 4,20–6,94 dB. A gravação da mixagem tem 18,0 s, pico de 0,214 e nenhum bloco de silêncio de 20 ms. Continuidade de amostras não comprova ausência de todos os artefatos perceptivos. Não houve aprovação auditiva subjetiva pelo agente.

## Reproduzir a avaliação

`tools/verify.ps1` inclui os novos testes de estabilidade/transmissão e recuperação na reta. Testes gráficos separados: `tests/driving_effects.gd` e `tests/audio_capture.gd`, sem `--headless`. A captura inclui marcha lenta, aceleração progressiva, carga total/trocas, desaceleração, frenagem e ré; pausa e integridade dos pontos de repetição são conferidas também.

Evidências locais em `build/`: `stability_engine_report.json`, `stability_track_report.json`, `audio_continuity_report.json`, `engine_driving_review.wav` e `final_verification.log`. Medições antes/depois em `build/research/results/performance_before.json` e `performance_after.json`. O diretório de evidências é ignorado pelo controle de versão.

Permanecem para avaliação do jogador: timbre, sensação do acelerador, recuperação em curvas e equilíbrio da assistência. Ambiente e novos efeitos de velocidade não foram alterados. As execuções gráficas ainda emitem o aviso já existente de sete texturas não liberadas na saída.

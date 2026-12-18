# P16.4 e C19.4 — longos, baixos e preenchidos

Revisão das proporções: comprimento e entre-eixos aumentados em 12%, laterais afiladas (largura nominal reduzida em 12%) e mais baixas, entradas de ar com recorte inferior, cobertura do motor descendente e asas mais finas. Painéis chanfrados separados por juntas pequenas formam o corpo, com longarinas perfuradas e mecanismos expostos na parte inferior e traseira.

P16.4: vermelho e preto. C19.4: azul e amarelo. A identidade define `length_scale = 1.12`, aplicada antes da construção física. Os carros anteriores usam 1.0. Pneus, bitola, massa, motor, freios e parâmetros de aderência são preservados. As posições longitudinais dos contatos, colisão principal e partes acompanham o novo entre-eixos; a assistência de estabilidade usa a distância real entre os eixos.

Abrir `P16.4 e C19.4 Pista.cmd` para dirigir ou `P16.4 e C19.4 Studio.cmd` para inspecionar. No estúdio, Tab troca o carro, V compara com a geração anterior e 1–5 alternam as vistas.

Validação: `tests/technic4_review.gd` verifica modelos e captura cinco vistas; `tests/technic4_integration.gd` verifica montagem, entre-eixos, uma volta por carro no Cristo, frenagem, asas destacáveis e suspensão após recuperação. Os dois completaram a volta automatizada sem recuperações ou danos, com pico de aproximadamente 88 km/h. O teste de recuperação R/Y e níveis sobrepostos também passou. `tests/technic4_track_review.gd` confere os dois carros na pista original e registra carroceria e cockpit.

O teste `tests/technic4_curbs.gd` colocou duas rodas de cada carro sobre a zebra: ambos mantiveram pelo menos três contatos de suspensão durante os 240 quadros de deslocamento, sem danos ou inclinação excessiva.

Capturas reais atuais em `build/technic4/`; a revisão rejeitada está preservada em `build/technic4/long_before/`, com o mesmo enquadramento lateral para comparação. Painéis são estilizados e segmentados; não reproduzem exatamente as peças comerciais da referência. As verificações automatizadas não substituem a avaliação de pilotagem do jogador. Ao fechar a verificação gráfica que cria duas sessões sucessivas, o Godot reportou 14 recursos de textura não liberados; não ocorreu erro durante a montagem ou as capturas. Esse aviso de encerramento não foi investigado nesta revisão de carroceria.

# Rio — velocidade arcade e imersão

Revisão implementada em 21/10/2026. Traçado de 1.845,2521 m conferido contra a referência aprovada; física, dificuldade e seleção dos quatro carros preservadas. Arquivos de B22/L13 conferidos por SHA-256.

## Halo e velocidade

P16 com arco do halo elevado em 0,14 unidade e suportes ajustados, sem mover os olhos do piloto. Efeito periférico progressivo entre 40 e 140 km/h, centro preservado, HUD e retrovisores nítidos. Abertura adicional limitada a 8° na perseguição e 4° no cockpit. Cada jogador possui seu próprio efeito.

Menu: Movimento Intenso (padrão), Suave ou Desligado. V alterna o movimento durante a corrida. Pausa, recuperação e troca de câmera limpam a resposta acumulada.

Captura real atual — cockpit:

![Cockpit atual](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/rio_immersion/after/solo_sun_camera0.png>)

Comparação da mesma posição, câmera e resolução no replay de validação. O campo de visão responde à velocidade na versão nova:

![Antes](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/rio_immersion/before/lap_solo_sun_990.png>)

![Depois](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/rio_immersion/after/lap_solo_sun_990.png>)

## Ambientação e Cristo

Vegetação próxima ancorada na superfície triangulada das encostas; árvores distantes mantêm orientação vertical. Panorama, relevo visual, transições e névoa ajustados para abrir a cidade e a baía. Chuva recebeu mais luz ambiente para melhorar leitura. Cristo com cabeça, pescoço, ombros, mãos e junções da túnica refinados, mantendo painéis e juntas LEGO.

![Aproximação atual](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/rio_immersion/after/approach_sun.png>)

![Cristo atual](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/rio_immersion/after/monument_sun.png>)

![Chuva atual](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/rio_immersion/after/solo_rain_camera1.png>)

## Áudio e vídeo

Nenhum novo banco V10/V12 foi validado para importação. Foi preservada a gravação V12 existente, com mistura de RPM/carga, filtragem nas trocas, vento progressivo e equilíbrio entre dois motores. Perfil anterior disponível no menu e por F7 durante a corrida. Uma única ambiência/vento é compartilhada em duas telas; motores recebem separação estéreo discreta.

[Pesquisa, fontes, licenças e limitações](RIO_AUDIO_RESEARCH.md).

[Áudio anterior](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/rio_immersion/audio_before.wav>) · [Áudio ajustado](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/rio_immersion/audio_after.wav>)

Amostras com a mesma sequência de RPM, carga e marchas, cerca de 10,5 s; nenhuma apresentou clipping digital. RMS 0,0409 antes e 0,0404 depois.

[Vídeo curto do renderer](<C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/rio_immersion/rio_review.mp4>): duas telas, três câmeras, velocidades diferentes por jogador. É um replay visual controlado sobre o traçado aprovado, com poses determinísticas, não uma volta pilotada fisicamente.

## Verificação e desempenho

Passaram: Sol/Chuva em solo e duas telas; três câmeras; intensidade independente por jogador; limites de FOV; pausa; recuperação R/Y; movimento suave/desligado; retrovisores protegidos; áudio separado e alternância F7; ancoragem das árvores; igualdade do traçado, inclinações e configuração física. Testes: rio_immersion_review, rio_solo_climates, rio_audio_mix, cristo_recovery, cristo_scenery e cristo_duo_review.

Ensaio da mesma volta renderizada, 1280×720, Sol, perseguição, RTX 3050 Laptop. Replay com poses determinísticas, simulação a 60 Hz e renderização sem limite; capturas excluídas das amostras. Não representa garantia de FPS na pilotagem, chuva ou cockpit com retrovisores.

| Modo | FPS médio antes → depois | Tempo médio depois | P95 / P99 depois | Quadros acima de 33 ms antes → depois |
|---|---:|---:|---:|---:|
| Solo | 134,3 → 130,7 (−2,7%) | 7,65 ms | 9,85 / 13,04 ms | 0 → 0 |
| Duas telas | 93,9 → 87,2 (−7,2%) | 11,47 ms | 13,54 / 14,86 ms | 0 → 1 |

## Limitações visíveis

O desfoque é radial e periférico, dirigido pela velocidade; não calcula velocidade individual de objetos. Retrovisores mantêm sua atualização existente de 15 Hz. O Cristo continua estilizado e o fundo usa panorama e vegetação distante em planos; não é uma reprodução geográfica exata. Não há nova gravação clássica de motor nesta entrega. O custo de renderização aumentou, principalmente em duas telas.

Inicialização direta para teste: cena cristo_technic com argumento --rio-p16-play (P16, Sol, solo, movimento intenso e áudio clássico ajustado).

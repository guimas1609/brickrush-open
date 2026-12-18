# Arquitetura do protótipo

## Fluxo

`DriverInput` converte o Input Map em throttle/brake/steering. `RacingCar` recebe os valores normalizados e aplica forças em `_integrate_forces`, a 120 Hz. Não há escrita de posição para conduzir o carro. Apenas R solicita um teletransporte seguro no próximo passo de física.

Cada roda consulta o cenário por raycast, calcula compressão e amortecimento e aplica a força no contato. A velocidade local inclui a velocidade angular do chassi. Forças de pneu longitudinais e laterais compartilham um limite circular de aderência proporcional à carga. A transferência de peso emerge das forças aplicadas nos quatro contatos e do centro de massa; não há simulação térmica ou modelo profissional de pneu. A transmissão exibida deriva da velocidade; o motor utiliza uma curva simplificada contínua.

Aerodinâmica usa velocidade longitudinal ao quadrado. Cada asa conectada fornece força em seu ponto de montagem. Peças soltas tornam-se corpos rígidos independentes. Não há articulações em todas as peças, nem deformação. A massa do carro permanece fixa nesta versão; a alteração de comportamento por dano é aerodinâmica.

## Camadas

1. Cenário: pista, escape e barreiras.
2. Carro: um corpo principal, rodas visuais e quatro contatos calculados.
3. Detritos: colidem apenas com o cenário. Rays das rodas consultam apenas a camada 1.

As asas desprendem quando um contato na extremidade correspondente fornece impulso suficiente. O ponto de contato da API está em coordenadas globais e é convertido para o espaço do carro antes de identificar a extremidade. A criação dos detritos é adiada para fora do solver. Detritos herdam velocidades linear e angular, podem dormir e expiram em 30 segundos de jogo.

## Sessão e extensões

`session.gd` monta iluminação, circuito, carro, câmeras e HUD. Os sinais `part_detached`, `repositioned`, `checkpoint_crossed` e `lap_completed` permitem integrar outros consumidores. Pausa interrompe física, câmera, entrada e cronômetro; Esc continua disponível.

Não há singleton global nem framework de categorias. Novas categorias poderão fornecer outra cena e outro `VehicleConfig`. Outro provedor de entrada poderá fornecer os mesmos três comandos. Condições climáticas poderão atualizar `SurfaceConfig.moisture_multiplier`, sem implementar clima nesta versão.

O circuito gera malhas contínuas de asfalto e faixas de superfície, evitando colisores de caixas emendados na linha de pilotagem. As barreiras usam caixas estáticas sobrepostas. O editor pode persistir e modificar os nós gerados. Regras de corrida, física, visuais e câmera permanecem separadas.

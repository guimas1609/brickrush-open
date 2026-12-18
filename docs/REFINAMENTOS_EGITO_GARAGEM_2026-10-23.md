# Refinamentos — Egito e garagem

## Checklist

- [x] Substituir o arco de areia por uma ponte de pedras em arco, com 63 NPCs torcendo no topo. Inclui escadas laterais, parapeitos, colisão real e remoção da poeira artificial da passagem antiga.
- [x] Refinar cockpit e carroceria dos LEGO.
- [x] Retirar os outros carros da seleção e os atalhos dedicados; manter P16.3, P16.4, C19.4 e os LEGO.
- [x] Público no trecho em frente à terceira pirâmide: 220 novos espectadores distribuídos em oito grupos.
- [x] Guard rails nos dois lados desse trecho, acompanhando as curvas e com colisão real.
- [x] P16.3 LEGO com nariz baixo, sidepods com recorte, airbox alto, detalhes dourados e halo mais alto.
- [x] Simbologia egípcia na largada, no asfalto e ao longo do circuito: 59 motivos geométricos estilizados, incluindo ankh, olho, escaravelho alado, lótus e disco solar.

## Garagem

A seleção principal e o Rio usam a mesma ordem:

1. P16.3 original;
2. P16.4;
3. C19.4;
4. P16 LEGO;
5. C19 LEGO;
6. P16.3 LEGO.

P16.1, P16.2, C19.1, C19.2, B22 e L13 foram retirados da garagem. Foram apagados sete atalhos dedicados às versões antigas; `Dois Carros.cmd` agora abre a dupla LEGO no Rio. Os laboratórios e o atalho P16.3 usam carros mantidos. Os scripts-base herdados e recursos históricos de testes foram preservados: P16.3, P16.4 e os LEGO ainda compartilham partes dessa implementação.

O P16.3 original não recebeu mudanças na carroceria. A versão LEGO tem recurso e script próprios. Após a avaliação do usuário, o halo foi reduzido de 1,43 para 1,20 m nas coordenadas do modelo, contra 1,02 m no original e 1,23 m nos outros LEGO. A geometria visual não altera as forças de motor, suspensão ou pneus.

Capturas da correção: [modelo com halo rebaixado](../build/refinement/halo_lowered_p163lego_body.png) e [cockpit atual](../build/refinement/halo_lowered_p163lego_cockpit.png). As capturas anteriores abaixo registram a primeira revisão, com halo mais alto.

## Cockpit e montagem

Os LEGO agora misturam blocos 1×1 e 1×2 com emendas alternadas, pinos, entradas de refrigeração e detalhes de fixação. O painel separa marcha, velocidade e RPM; os 12 LEDs de troca de marcha ficam acima da moldura e visíveis. Console e cintos receberam botões e fechos. Retrovisores, braços animados, luzes e recuperação após colisões continuam funcionais.

## Capturas reais — mesma câmera antes/depois

Capturas do Godot 4.6.3 Forward+, em 1440×900, com áudio desativado nas execuções do agente.

| Etapa | Antes | Depois |
| --- | --- | --- |
| Largada | [Antes](../build/refinement/before_start.png) | [Depois](../build/refinement/after_start.png) |
| Público e proteção na pirâmide | [Antes](../build/refinement/before_pyramid.png) | [Depois](../build/refinement/after_pyramid.png) |
| P16 LEGO — carroceria | [Antes](../build/refinement/before_p16lego_body.png) | [Depois](../build/refinement/after_p16lego_body.png) |
| P16 LEGO — cockpit | [Antes](../build/refinement/before_p16lego_cockpit.png) | [Depois](../build/refinement/after_p16lego_cockpit.png) |
| C19 LEGO — carroceria | [Antes](../build/refinement/before_c19lego_body.png) | [Depois](../build/refinement/after_c19lego_body.png) |
| P16.3 original e versão LEGO | [Original](../build/refinement/before_p163_body.png) | [LEGO](../build/refinement/after_p163lego_body.png) |

Outras vistas: [cockpit do P16.3 LEGO](../build/refinement/after_p163lego_cockpit.png), [batida física na proteção nova](../build/refinement/after_guardrail_collision.png), [garagem atual](../build/refinement/after_garage.png).

## Validação

- `refinement_integration.gd`: zero falhas. Seis carros e miniaturas, quatro pneus apoiados no Egito, câmeras dos LEGO, altura dos halos, 59 símbolos, 220 novos espectadores e colisão física no guard rail com remontagem do P16.3 LEGO. Folga mínima amostrada do público à borda do asfalto: 4,49 m. Centro da largada livre de obstáculos. Novo carro funciona no Rio com dia, chuva e noite, incluindo dois jogadores.
- `lego_crash_review.gd`: zero falhas. Impactos leves/fortes, pausa, recuperação, cancelamento por R e colisão física no guarda-corpo preservados.
- `lego_crash_duo.gd`: recuperação independente; o outro jogador continua dirigindo.
- `crowd_kit_check.gd`: os 505 espectadores das arquibancadas anteriores foram preservados, assim como as versões S/M/L do kit.
- `menu_launch_smoke.gd`: menu abre C19 LEGO com chuva no Rio e P16 LEGO na tempestade do Egito, com quatro rodas apoiadas.

Ainda falta avaliar a sensação e o desempenho em uma volta manual completa. As imagens mantêm repetições nas poses e na vegetação, e alguns ângulos baixos ainda evidenciam padrões da areia. O pórtico projeta sombra sobre a largada.

O Godot continua emitindo mensagens do ambiente restrito sobre certificados/cache de shaders e avisos de recursos ao encerrar algumas capturas; não houve erro de script nas validações finais nem impedimento para salvar as imagens.

## Esfinge próxima da pista e voltada para os carros

A esfinge foi aproximada da curva e girada para que rosto e patas apontem para a rua. Posição, reserva do terreno e exclusão de palmeiras usam a mesma definição no layout. A colisão foi ajustada às dimensões reais do modelo: 25,8 × 21,6 × 47,5 m. Os elementos decorativos que invadiam o espaço à frente foram retirados.

`sphinx_track_review.gd` confirmou orientação, layout válido e distância mínima de 8,62 m entre a caixa de colisão da esfinge e a borda externa da zebra. Capturas reais sem áudio, na mesma câmera: [antes](../build/sphinx_review/before_roadside.png), [depois](../build/sphinx_review/after_roadside.png) e [vista superior atual](../build/sphinx_review/after_overview.png). O acabamento original da pedra continua com padrões visíveis.

## Ponte de pedra — substituição do arco de areia

A estrutura antiga foi substituída por alvenaria de pedra clara, aduelas radiais, paredes fechadas até o tabuleiro horizontal, duas escadarias e parapeitos. No topo, 63 NPCs torcem com braços e bandeiras animados, distribuídos nas duas bordas. A ponte tem 19,6 m de vão entre os arranques do arco e piso de pedestres a 9,65 m. A passagem livre mínima calculada sobre o asfalto e as zebras é de 5,52 m; os apoios ficam fora delas.

Os dois lotes de alvenaria usam colisões de malha correspondentes à estrutura visível. `stone_bridge_review.gd` verificou tabuleiro sólido, corredores livres em toda a largura útil e travessia física do carro sem quebra. A antiga poeira automática da duna foi removida; poeira de pneus em contato real com areia continua funcionando.

Capturas reais, na mesma câmera: [arco antigo](../build/stone_bridge/before_front.png), [ponte atual](../build/stone_bridge/after_front.png), [torcida no topo](../build/stone_bridge/after_top.png) e [câmera de corrida](../build/stone_bridge/after_gameplay.png). Os NPCs torcem no lugar; não há simulação de deslocamento pelo passeio ou pelas escadas. Ainda há repetição de poses e blocos de pedra.

# C19LEGO e corrida local — 21/10/2026

## Carro
C19LEGO é a sexta opção, mantendo as cinco anteriores. Carroceria LEGO azul-marinho, detalhes em laranja forte, painéis de adesivos C19 RACING, número 19 e faixas. Compartilha a base física e as proporções da variante LEGO; cockpit, retrovisores reduzidos e quebra cosmética também disponíveis.

## Menu e monitores
Abrir Corrida 2 Monitores.cmd. Escolher carro de J1, carro de J2, clima, mapa, nomes e monitor de cada jogador. Modo novo: Dois jogadores — um monitor por jogador. Cada janela usa sua própria câmera/viewport, com World3D compartilhado. Sol e Chuva e o mapa valem para a mesma partida. O modo anterior de tela dividida continua disponível; solo continua disponível.

Mapas: Rio — Cristo e espiral (traçado aprovado preservado) e Rio — circuito oval (traçado oval existente reaproveitado, elevado no ambiente do Rio). O oval é uma alternativa visual nova e não foi submetido a uma volta inteira com pilotagem humana nesta passagem.

## Corrida e ranking
Marcar Corrida: 3 voltas — contagem e ranking. Os carros ficam bloqueados em 3, 2, 1 e são liberados juntos no VAI. A primeira volta começa ali; checkpoints durante a contagem não iniciam o cronômetro. Vence quem completar três voltas válidas. Recuperar o carro invalida a volta em curso pelo sistema existente.

A vitória é gravada por nome do jogador em user://local_victories.cfg, incluindo ranking dos cinco nomes com mais vitórias no resultado. Eventos repetidos não duplicam o registro. Revanche reinicia a prova e preserva o ranking. Menu retorna à seleção. Usar nomes diferentes para os jogadores, pois o ranking agrupa pelo nome.

Controles: J1 WASD/controle, C, R/Y; J2 setas, End, Home. Para dois controles independentes ainda seria necessário ampliar o mapeamento; nesta entrega foi mantido o esquema de comandos existente.

## Verificação
O renderer detectou dois monitores e criou duas janelas nativas: viewport J1 1280x720 e J2 1920x1009 no teste. Ambos compartilham o mesmo mundo. A checagem de chegada exercita a sequência ordenada dos cinco checkpoints por três voltas; não equivale a uma corrida completa pilotada em ambos os monitores.

Testes em tests/local_race_review.gd: contagem, bloqueio/liberação conjunta, checkpoints, vencedor, persistência em arquivo de teste, proteção contra vitória duplicada e revanche. O ranking de teste é salvo no workspace, separado do ranking real do usuário. Capturas reais em build/local_race/ e build/c19lego/. O teste do oval usa --oval; dois monitores usa --windows.

Ainda falta medir uma corrida completa em dois monitores para avaliar desempenho e fazer teste humano prolongado de foco/teclado entre janelas. Nenhum benchmark de FPS foi inferido dos testes funcionais.

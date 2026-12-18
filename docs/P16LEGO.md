# P16LEGO e cockpit — estado de 21/10/2026

## Carros disponíveis
P16LEGO é a quinta opção do Rio para J1 ou J2. Os índices anteriores de P16.4, C19.4, B22 e L13 foram preservados. O atalho P16LEGO Rio.cmd abre diretamente a nova variante. Argumento: --rio-p16lego-play.

## Exterior
Carroceria construída em blocos, placas, pinos, halo segmentado e blocos de borracha nos pneus. Mantidas a configuração física, massa, bitola, entre-eixos, raio físico dos pneus, colisões e escala longitudinal 1,12 do P16.4. O envelope externo foi comparado com o P16 original e passa com tolerância de 1 cm; medições brutas em build/p16lego/after/validation.json.

Após a aprovação do exterior pelo usuário, a silhueta foi mantida. Os pinos da carroceria foram refinados de raio máximo 0,036 para 0,023 e altura máxima 0,018 para 0,010, em unidades locais do modelo.

## Interior e piloto
O P16.4 e o P16LEGO recebem volante detalhado, botões coloridos, LEDs de rotação, telemetria com marcha, velocidade e RPM reais, barras de acelerador/freio, banco, cintos e piloto de peças. Braços e mãos acompanham a direção. O capacete usa uma camada própria por jogador: a câmera do piloto oculta apenas a própria cabeça, preservando sua exibição para o outro jogador, em câmeras externas e retrovisores.

O usuário aprovou a primeira versão externa e pediu mãos mais distinguíveis, laterais menos grossas e pinos finos. O refinamento atual usa palmas escuras, dorso e dedos claros, polegar separado e punhos vermelhos; mangas mais estreitas e pinos baixos. As bordas internas são estreitas e vermelhas. A câmera de dentro usa uma representação específica das laterais; câmeras externas e retrovisores mantêm a carroceria completa. Essa representação tem camada exclusiva por jogador e não aparece na câmera do outro.

As imagens de referência foram salvas em docs/references/p16_cockpit_lego_referencia.png, p16_cockpit_refinamento.png e p16_exterior_refinamento.png. São referências; não são capturas do jogo. A implementação usa geometria própria, sem importar marcas ou imagens dessas referências para o carro.

## Capturas reais
- build/p16lego/before: P16 antes do novo cockpit.
- build/p16lego/after: primeira versão do P16LEGO e teste funcional em duas telas; histórico.
- build/p16lego/refine_before: estado anterior ao pedido de luvas claras e laterais finas.
- build/p16lego/refine_after: revisão atual, quatro vistas em Sol e Chuva, 1440x900, com os mesmos enquadramentos do histórico.

## Validação
- tests/p16lego_integration.gd: passou com Vulkan Forward+. Compara física, rodas, colisão e envelope; verifica que a união de pinos e blocos preserva faces; painel real, barras de entrada, articulação, cabeças por câmera, laterais internas por jogador, retrovisores e recuperação J2. Resultado em build/p16lego/after/validation.json.
- tests/p164_rio_review.gd: passou após a inclusão do cockpit; P16 original, proporções, acabamento seco/molhado e retrovisores. A seleção agora aceita cinco carros.
- tests/b22_l13_integration.gd: passou; os carros anteriores continuam disponíveis e funcionais.
- tests/cristo_scenery.gd: passou; traçado, largada, inclinações, piso e física preservados.

Não foi feito benchmark de volta completa para o novo carro. O número de pinos/blocos não corresponde ao número de chamadas de desenho: as peças estáticas são combinadas por material. A montagem é uma interpretação visual em peças; a precisão de encaixe para fabricação física não foi validada. O restante do ambiente do Rio desta revisão foi preservado.

## Retrovisores e quebra — 21/10/2026

Pedido posterior do usuário: retrovisores menores e mais quebra nas colisões, com retorno à pista/câmera depois do efeito.

- P16LEGO: carcaças e vidros dos retrovisores reduzidos a 70% do tamanho anterior. Reflexão e posição lateral preservadas; suporte continua Technic.
- Colisões fortes disparam um efeito visual de 80 fragmentos vermelhos/pretos, com dispersão, rotação, gravidade e ricochete contra a geometria da pista. A carenagem desaparece temporariamente para revelar a estrutura. O piloto permanece protegido no carro.
- A câmera do jogador envolvido passa à perseguição por 1,8 segundo. Depois o carro se recompõe no trecho seguro, a volta é invalidada e a câmera anterior volta. Não há câmera lenta global; J2/J1 continuam independentes.
- Toques leves não disparam o efeito. Pausa congela a animação; recuperação manual R/Y pode interrompê-la e limpar os fragmentos.
- O efeito é cosmético e limitado ao P16LEGO. Não é uma simulação de cada uma das 1.500 peças originais nem altera os parâmetros da suspensão, motor ou aderência. O sistema anterior de desprendimento das asas continua funcionando.

Validação: tests/lego_crash_review.gd passou com renderer, incluindo impacto físico real contra o guarda-corpo, término, limpeza, pausa e interrupção manual. tests/lego_crash_duo.gd passou: recuperação e câmera de J2 independentes enquanto J1 continua se movendo. Capturas atuais em build/p16lego/crash/mirrors.png, real_collision.png e restored.png; breakup.png mostra o acionamento controlado do mesmo efeito no teste.

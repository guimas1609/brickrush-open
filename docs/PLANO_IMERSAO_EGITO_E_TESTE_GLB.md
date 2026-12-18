# Imersão do Egito e teste separado do GLB

Atualizado em 23/10/2026. Imersão implementada e validada no Godot Forward+, com testes sem áudio. O Egito agora oferece somente **Pôr do sol** e **Noite**. O teste do carro GLB continua separado.

A revisão posterior de qualidade visual está em [Sombras, solo e horizonte](EGITO_REVISAO_VISUAL_SOMBRAS_SOLO.md). Ela troca o fundo procedural simplificado por composição em PNG e revisa materiais/sombras; as medições abaixo pertencem à primeira etapa.

## Checklist de imersão

- [x] 1. Céu panorâmico procedural com nuvens finas e sol alinhado à luz; na noite, lua e estrelas. Usa shader nativo e textura de ruído, sem HDRI externo.
- [x] 2. Horizonte de 360° com planícies, dunas, serras e uma segunda camada de relevo distante, até 6,5 km do centro.
- [x] 3. Dunas próximas mais baixas e corredores abertos para o fundo, preservando o terreno plano junto ao circuito.
- [x] 4. Separação entre areia próxima, monumentos/dunas intermediários e serras distantes.
- [x] 5. Perspectiva atmosférica por distância, com carro e pista legíveis.
- [x] 6. Luz quente e sombras longas no pôr do sol; preenchimento frio e iluminação artificial na noite.
- [x] 7. Rochas próximas da esfinge, restos de colunas no interior do circuito, pequeno oásis com palmeiras e paisagem aberta na ponte.
- [x] 8. Variação de relevo/material e redução das ondulações visuais repetidas na areia. Corrigidas faixas de autosombra do terreno sob luz rasante; o terreno continua recebendo sombras de carros, palmeiras e monumentos.
- [x] 9. Vento suave nas palmeiras, bandeiras animadas existentes e dois emissores discretos de areia ambiental afastados da pista, somente no pôr do sol.
- [ ] 10. Distorção experimental de calor distante: não implementada. Fica como refinamento opcional; perdeu prioridade com a substituição do sol diurno por pôr do sol/noite.
- [x] 11. Substituir Sol/Bruma/Tempestade por Pôr do sol/Noite no menu e na atmosfera. As opções do Rio permanecem Sol/Chuva/Noite. Abertura direta e identificadores antigos do Egito usam pôr do sol como padrão.
- [x] 12. Capturas antes/depois no mesmo enquadramento da esfinge, pirâmides, ponte e horizonte aberto; capturas atuais adicionais de largada, cockpit e oásis. O antes corresponde ao antigo Sol do Deserto.
- [x] 13. Conferência das câmeras de corrida e cockpit durante deslocamento; trecho com física real e varredura visual do circuito completo em ambos os climas.
- [x] 14. Medição de renderização em percurso repetível, margens do cenário, contatos dos pneus, areia e travessia física da ponte.

## Validação e limites

- `tests/egypt_terrain_clearance.gd`: 3.860 amostras junto à pista, desvio máximo de 2,03 mm e 64 amostras nas bases dos monumentos.
- `tests/egypt_immersion_check.gd`: menu com dois climas; quatro pneus apoiados; deslocamento físico real com cockpit; rochas a pelo menos 39,74 m da faixa reservada; oásis com margem superior a 122 m do asfalto. Também verifica normais do horizonte e iluminação.
- Iluminação noturna: 91 fontes locais distribuídas entre pista, monumentos, largada e torcida. Postes/lâmpadas usam MultiMesh; fontes próximas da pista são ativadas por distância. Projetores dos monumentos e ponte continuam ativos para preservar sua leitura ao longe.
- Varredura gráfica em 1440 × 900, RTX 3050 Laptop, sem `--fixed-fps`: 289 quadros medidos por câmera/clima, após aquecimento. Médias: pôr do sol 5,37 ms na câmera de corrida e 4,43 ms no cockpit; noite 5,59 ms e 4,53 ms. Percentis 95 entre 6,24 e 7,38 ms. O carro fica congelado durante essa varredura; **não é benchmark de uma volta completa com física**, nem garantia de desempenho em outras máquinas.
- `tests/stone_bridge_review.gd`: 63 NPCs, vão mínimo sobre a borda de 5,52 m e travessia física aprovada.
- `tests/egypt_gameplay_capture.gd`: revisão da areia com contatos reais nos quatro pneus, desaparecimento do efeito ao retornar ao asfalto e ponte sem nuvem artificial.
- O relevo distante ainda tem geometria simplificada; o oásis é pequeno e decorativo, sem simulação de água. A distorção de calor permanece pendente.
- O ambiente mantém avisos locais de certificados/cache de shaders sem impedir as capturas. Não houve erro de script nos testes finais.

## Capturas reais

Arquivos em `build/egypt_immersion/`:

- Antes: `before_sun_sphinx.png`, `before_sun_pyramids.png`, `before_sun_bridge.png`, `before_sun_horizon.png`.
- Depois: `after_sunset_*` e `after_night_*` nos mesmos enquadramentos; `*_oasis.png` é uma vista adicional.
- Câmeras do jogo: `sunset_start.png`, `night_start.png`, `sunset_cockpit.png`, `night_cockpit.png`, `sunset_chase.png`, `night_chase.png`.
- Menu: `menu_sunset.png` e `menu_night.png`.

## Carro GLB para teste

- [x] Localizar `lego_f1_apxgp.glb` na raiz do projeto.
- [x] Ler a estrutura do arquivo sem importá-lo nem alterar a garagem: aproximadamente 14,31 MiB, 918 nós, 307 malhas, 35 materiais e 238.850 triângulos nas malhas.
- [x] Abrir prévia separada no Godot, conferir geometria e normalizar a escala de teste para 4,8 m de comprimento (aproximadamente 1,85 m de largura e 1,06 m de altura).
- [x] Localizar os grupos `WHEEL_LF`, `WHEEL_RF`, `WHEEL_LR` e `WHEEL_RR` na hierarquia; há quatro rodas identificadas separadamente. O arquivo não contém animações prontas.
- [ ] Revisar acabamento e cores dos materiais sob a iluminação dos mapas; a prévia inicial apresenta carroceria muito clara.
- [ ] Conferir centros e eixos das rodas e testar giro/esterço independentemente.
- [ ] Adaptar o modelo visual à física atual em um teste dirigível isolado, alinhando rodas, câmera e carroceria.
- [ ] Conferir cockpit e visibilidade do piloto, caso a geometria permita uma câmera interna adequada.
- [ ] Medir chamadas de desenho e desempenho; avaliar agrupamento das peças estáticas por material se necessário.
- [ ] Registrar prints e decidir a inclusão definitiva na garagem após avaliar o teste.

A quantidade de peças e materiais pede uma avaliação de desempenho. A prévia inicial falhou com a configuração de céu/reflexos; o teste final funcionou no Forward+ com cenário de luz simplificado, sem modificar os materiais do arquivo original. A integração ainda deve verificar a estabilidade com céu e efeitos completos dos mapas.

Prévia real: [vista de três quartos](../build/glb_f1_review/three_quarter_b.png) e [detalhe da cabine](../build/glb_f1_review/detail.png). Script de inspeção: `tests/glb_f1_review.gd`. As rodas estão identificadas, mas o teste atual é visual e estático; a adaptação dirigível e a medição de desempenho seguem pendentes.

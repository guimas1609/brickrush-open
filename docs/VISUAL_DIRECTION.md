# Direção visual — referência do jogador

Alvo principal: `reference_target.png`, fornecida pelo jogador. O objetivo é combinar um carro de peças montadas com um circuito de aparência natural e materiais fisicamente plausíveis. A captura não deve ser tratada como qualidade já atingida.

## Reconstrução atual

A cena padrão é `scenes/reference_stage.tscn`, em Forward+ / Vulkan. A cena `main.tscn` preserva o treino seco anterior. `Jogar.cmd` abre a nova cena; `JogarLeve.cmd`, o treino anterior em Compatibility.

- Câmera do piloto: posição local `(0, 0.30, 0.20)` e FOV vertical de 68°. O interior usa deslocamento longitudinal de -0,25 m para manter o enquadramento após afastar o piloto da carenagem traseira. O halo ocupa a parte superior, com suporte central estreito, rodas no enquadramento e braços nos cantos inferiores.
- Peças: quinas arredondadas, juntas, pinos, plástico com clearcoat e relevo de gotas. Rodas têm blocos de banda de rodagem; o volante inclui comandos, tela e barras de aceleração/freio.
- Ambiente: céu HDRI nublado, reflexos de tela e sonda local, oclusão ambiente, névoa volumétrica, luzes de pista, chuva visual e som ambiente.
- Entorno: árvores 3D com dois níveis de detalhe em grupos, copas complementares, arquibancadas e tendas. O público e vários elementos de cenário continuam simplificados.
- Controle: W/S/A/D, ré no S, C alterna câmeras, R restaura, M silencia, V desativa movimento de câmera, F11 alterna tela cheia, Esc pausa. O painel flutuante é ocultado na visão interna; as instruções desaparecem depois de dez segundos.

## Refinamento de freios, POV e piloto

O piloto agora usa mangas azul-escuras, luvas marfim com palma, quatro dedos, polegar e punhos contrastantes. Seus materiais são foscos e sem pinos aparentes, para distingui-los do plástico vermelho da carroceria. O interior inclui piso e apoios laterais.

A câmera estava próxima da frente da carenagem traseira. Os olhos foram avançados, a cabeça recebeu limites de deslocamento e o interior/câmera passaram a compartilhar a mesma pose interpolada, independentemente da transformação física do pai. Chassi externo e cobertura traseira usam a camada visual 9, excluída da câmera interna e mantida na externa. Isso evita atravessamentos sem esconder rodas, bico, halo ou painel. R limpa o deslocamento residual; a vibração de suspensão e piso é preservada.

Os freios usam 22 kN de força nominal total, distribuição de 60% para a frente, resposta de baixa velocidade de 2000 N/(m/s) por roda e subida do pedal de teclado em 0,125 s (antes, 0,25 s). A aderência dos pneus continua limitando a força. No teste controlado a 72 km/h, com a rampa de teclado de cada versão, a parada passou de 13,86 m para 12,83 m, cerca de 7,4% menos. Não representa todas as velocidades ou superfícies.

## Limites atuais e próximos alvos de qualidade

Ainda não corresponde à referência: densidade e variedade do cenário, anatomia/pose das mãos, riqueza do volante, detalhes das peças, comportamento visual da água, reflexos e acabamento do asfalto precisam evoluir. A chuva é uma camada visual/sonora; a aderência mantém a calibração seca e não há clima dinâmico, acúmulo de água ou aquaplanagem. Não há adversários ou sprays de outros carros.

A prioridade das próximas revisões é comparar capturas reais no mesmo enquadramento, corrigir proporções e qualidade dos materiais antes de adicionar novas funcionalidades. Nenhuma captura deve ser substituída por imagem gerada ao relatar o estado do jogo.

## Evidências desta etapa

- `smoke.gd -- --reference`: 19 verificações aprovadas.
- `reference_integration.gd`: nove verificações aprovadas, incluindo mão/braço, geometria das asas e restauração.
- `endurance.gd -- --reference`: três voltas físicas em 123,50 segundos simulados.
- Ré: dez verificações aprovadas. Imersão anterior: oito verificações aprovadas. Três testes estáticos aprovados.
- Amostra estática em alvo fixo 1920×1080, Forward+ / Vulkan, RTX 3050 6 GB: 113,6 FPS médios e 10,03 ms no percentil 95, durante cinco segundos após aquecimento. Não representa pior caso de uma volta completa.
- `tests/reference_visual.gd -- --benchmark` grava `build/reference_stage.png` e `build/reference_report.json`. O alvo fixo evita confundir escala de DPI do Windows com resolução de renderização.
- O teste visual emite um aviso de sete texturas GPU remanescentes no encerramento da Godot. Não causou falhas nos testes, mas a limpeza de recursos de renderização ainda precisa ser investigada.

## Refinamento da carroceria — 19/10/2026
Bico com perfil ascendente e largura progressiva; asas em três elementos com placas laterais; entradas e saídas de ar nas laterais; cobertura afunilada, airbox e aleta dorsal. Piso, suportes traseiros, braços de suspensão e aros com raios completam a montagem visual. Geometria física e calibração de pilotagem preservadas. As asas mantêm geometria própria ao desprender. Testes reference_integration (9) e pov_regression (8) aprovados. A fidelidade da imagem alvo ainda exige novas etapas de modelagem e acabamento. Teste visual oferece --exterior para inspeção; permanece aviso conhecido de sete texturas no encerramento do renderizador.

Referência traseira: reference_rear_target.png. Câmera externa próxima em (0,1.65,4.90), alvo local (0,0.35,-0.60), FOV 54–57 graus; conserva suavização e desvio do cenário. Traseira ganhou caixa de transmissão, difusor com sete aletas, suportes, escapamento e matriz de nove LEDs vermelhos. Física permanece igual. Captura de inspeção disponível em tests/reference_visual.gd -- --chase. Testes reference_integration e pov_regression: 17 verificações aprovadas.


## Correção de proporções e halo compartilhado

O arco antigo de 2,30 m foi removido do interior. `scripts/car_halo.gd` constrói um único halo no chassi: largura nominal 0,95 m, seção de 0,078 m, suporte dianteiro de 0,045 m e apoios traseiros ligados às bordas do cockpit. O suporte dianteiro fica à frente do volante para não encobrir o painel. A geometria acompanha a interpolação do carro nas duas câmeras; mãos e painel continuam no interior com sua atualização visual existente.

Ombros e painéis conectam cockpit, sidepods e motor, cuja cobertura ganhou largura. Pneus traseiros usam sete fileiras de blocos, com largura visual de aproximadamente 0,42 m, contra 0,32 m na frente; aros acompanham a largura. Raio, suspensão, colisores, massa, freios e forças não foram alterados.

Câmera externa: posição local (0, 1.65, 4.65), alvo (0, -0.02, -0.60), FOV 49–51 graus. As propriedades editáveis chase_offset, chase_target e chase_base_fov permitem ajuste. O deslocamento do carro é acompanhado imediatamente, enquanto a mudança de direção permanece suavizada; isso evita afastamento crescente ao acelerar. A prevenção de atravessamento do cenário continua ativa e pode aproximar a câmera junto às barreiras.

Em 1600×900, parado na largada: carro ocupa 44,0% da largura, margem inferior 6,68%, medidos a partir das caixas visuais projetadas. Critérios aplicam-se à visão livre, com carro íntegro. Em colisões, curvas e obstáculos a composição pode variar.

Capturas: build/car_front.png, car_side.png, car_rear.png, car_chase.png e car_cockpit.png. Teste renderizado: tests/car_proportions.gd. Teste de movimento: tests/pov_motion.gd, incluindo distância externa em aceleração, curvas/frenagem, C, R e vibração.

Comparação de desempenho em 1600×900, carro parado, mesma posição/alvo/FOV anterior (opção --chase --baseline-framing): 135,62 FPS / P95 8,183 ms antes; 128,72 FPS / P95 8,694 ms depois. Queda média de 5,09%, abaixo do limiar de investigação de 10%. São amostras de cinco segundos, não garantia de FPS durante uma volta. Relatórios em build/car_before_report.json e build/car_after_report.json. O rótulo de câmera do relatório anterior era fixo e dizia cockpit, mas a medição foi executada com --chase.

Continua existindo aviso de sete texturas no encerramento do renderizador. A qualidade da referência ainda não foi atingida; esta etapa corrige proporções, integração e enquadramento.


## Nova direção escolhida: clássico + moderno, painéis grandes
Escolha do usuário: proporções modernas com bico baixo e pintura clássica; peças LEGO com painéis maiores e poucos pinos. A carroceria foi substituída por painéis afunilados, em vermelho e branco, com piso preto e halo compacto. As laterais têm entradas de ar e cobertura descendente; frente branca, bico baixo e cobertura central vermelha fazem a ligação com a referência clássica. A identidade usa número 12 e LEGO RACING, sem copiar patrocinadores das fotos. Pneus conservam a geometria de peças, agora com material mais fosco. Volante e luvas permanecem distintos. Painéis ficam sob seus respectivos VehiclePart para acompanhar danos e reposicionamento.

### Movimento, superfícies e cores
DrivingEffects reutiliza oito emissores CPU (quatro água, quatro areia), no máximo 472 partículas simultâneas. A física publica wheel_contacts com posição e identificação do escape solto, sem alterar forças. Spray é ativado apenas em contato, acima de 2 m/s, em superfície pavimentada molhada; areia apenas no escape. Intensidade cresce com velocidade. A umidade é visual, continua sem influenciar aderência. Reset reinicia emissores e apaga contatos; Esc congela partículas e animação do vento. V também desliga os discretos traços periféricos de ar; não há desfoque global da imagem.

Ajuste de imagem: saturação 0,88, contraste 1,08 e neblina 0,003. A intenção é reduzir cores excessivamente fortes e dar profundidade; isso ainda requer feedback visual. Perfil V12 é sintetizado, não gravação real. Limitação de picos documentada pela Godot: https://docs.godotengine.org/en/stable/classes/class_audioeffecthardlimiter.html .

### Recomendações de direção artística
1. Refinar a silhueta e os encaixes a partir destas cinco vistas, especialmente cockpit, entradas de ar e união do motor, antes de adicionar decoração.
2. Diferenciar materiais: borracha fosca, plástico pintado com reflexos controlados e metal nos componentes mecânicos. Evitar aplicar o mesmo brilho de plástico a todas as peças.
3. Na etapa de ambiente, priorizar irregularidade e poças localizadas no asfalto, bordas de pista, vegetação com melhor recorte e iluminação de volumes. Aumentar neblina isoladamente não resolve o aspecto simples da geometria.
4. Para som final próximo de um carro real, usar uma biblioteca autorizada com faixas de rotação e carga, ou gravação própria. O V12 atual serve como protótipo de comportamento e timbre; a fidelidade depende de revisão auditiva.

Validação dos efeitos: tests/driving_effects.gd, dez verificações em execução gráfica, incluindo piso seco/molhado, escape, parada, pausa, reset, V12 e mute. Desempenho dos efeitos parado no enquadramento anterior: 134,27 FPS / P95 8,268 ms em 1600×900; não mede custo máximo com todas as partículas em movimento. Permanece aviso conhecido de sete texturas no encerramento.

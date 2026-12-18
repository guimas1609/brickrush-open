# Jogar e validar

## Anéis de Saturno — primeira versão

No menu, escolha **Jogar contra IA**, as regras e depois **Anéis de Saturno**. A imagem na seleção é uma arte conceitual; Saturno, seus anéis e a pista são construídos em 3D. O circuito inclui um trecho próximo aos anéis e uma subida até a parte elevada. O modo local continua limitado ao Rio. A pista de Saturno tem superfície física, barreiras, pontos de controle, caixas desleais, painéis de proteção, estação e arcos iluminados. Uma volta manual completa ainda é necessária para conferir a subida, a ambientação, o desempenho e a inteligência dos adversários.

## Corrida Desleal

Escolha **Jogar contra IA** ou **Jogar Local** e, em seguida, **Corrida Desleal**. Passe pelas caixas azuis para receber um poder; as caixas douradas aparecem mais raramente. Use **F** ou o botão **B** do primeiro controle. No teclado do segundo jogador, o padrão é **0 do teclado numérico**. Os comandos podem ser alterados em **Opções → Controles**.

Óleo, peças e mola são deixados atrás; a peça grudenta e o controle maluco atacam à frente. O escudo protege contra ataques. Ao terminar, o resultado apresenta os destaques de rivalidade. Os tempos e a frequência dos itens ainda precisam de uma corrida manual para ajuste fino.


## Garagem e Egito — refinamento de 23/10

A garagem agora oferece P16.3, P16.4, C19.4, P16 LEGO, C19 LEGO e P16.3 LEGO.
O P16.3 original foi preservado; a versão LEGO tem halo mais alto.
A largada recebeu pórtico e pinturas com símbolos egípcios. O trecho da terceira
pirâmide ganhou 220 espectadores e guard rails com colisão nos dois lados.
O arco de areia foi substituído por uma ponte de pedra com 63 NPCs torcendo
no topo, escadas laterais e passagem livre para os carros.

Confira [o relatório com capturas antes/depois](docs/REFINAMENTOS_EGITO_GARAGEM_2026-10-23.md).

A revisão visual mais recente melhora sombras, areia, asfalto e horizonte em PNG. [Detalhes e validação](docs/EGITO_REVISAO_VISUAL_SOMBRAS_SOLO.md).

## Abrir o jogo

Execute [`Jogar.cmd`](Jogar.cmd). Ele abre o menu principal do LEGO Racing.

No menu, selecione **Circuito das Pirâmides** e passe pelos dois climas: **Pôr do sol** e **Noite**.

O mapa recebeu céu com nuvens, horizonte em camadas, dunas mais baixas, oásis e luzes noturnas na pista e nos monumentos. Veja o [checklist de imersão](docs/PLANO_IMERSAO_EGITO_E_TESTE_GLB.md).

## Roteiro único de teste do deserto

1. Faça uma volta externa observando se a areia lateral continua estável em movimento.
2. Passe pelas quatro arquibancadas: observe corredores, público sentado/em pé, braços e bandeiras em movimento, tendas e barreiras afastadas da pista.
3. Observe as três pirâmides nas curvas; elas devem ser marcos grandes, sem invadir a pista.
4. Saia brevemente sobre a areia e volte ao asfalto: a poeira e a camada nos pneus devem desaparecer gradualmente.
5. Atravesse a ponte de pedra do Setor 3 em velocidade: a passagem deve ficar livre, com torcida no topo e sem a antiga nuvem automática de areia.
6. Repita os pontos 1, 3 e 5 em Bruma e Tempestade.

## Critérios de aceite

- [ ] Carro com cor e brilho legíveis na traseira e ao girar a câmera; sem ficar preto à sombra.
- [ ] Poeira suave, sem quadrados laranja ou grandes manchas sólidas.
- [ ] Sem areia pixelada ou cintilante nas laterais em movimento.
- [ ] Sem duna, pirâmide, arquibancada ou pórtico bloqueando a pista.
- [ ] Pirâmides legíveis como marcos da volta.
- [ ] Público e detalhes laterais visíveis sem queda perceptível de fluidez.
- [ ] Poeira e sujeira nos pneus somente durante/depois de contato com areia.
- [x] Ponte de pedra do Setor 3 com torcida, colisão nos apoios e passagem livre.
- [x] Pôr do sol e Noite preservam a leitura de carro, pista e dunas nas capturas atuais.

## Estado técnico desta revisão

Os testes automatizados já confirmam quatro pneus com sobreposição de areia,
ponte sem emissor artificial e quatro áreas de torcida com 505 espectadores no total.
O teste manual acima é a última confirmação de sensação em corrida.

## Revisão dos prints de 22/10 — carro, pista e poeira

- [x] Reproduzir o carro escuro e a poeira quadrada usando a câmera real de gameplay.
- [x] Revisar exposição nos três climas e adicionar preenchimento suave do céu.
- [x] Ajustar o acabamento ABS do P16.4 para recuperar brilhos nas peças; o material compartilhado também aparece nos outros circuitos.
- [x] Ativar mipmaps do asfalto e suavizar seu contraste e relevo no Egito.
- [x] Suavizar ondulações da areia e recuperar seu tom dourado após clarear a iluminação.
- [x] Poeira com máscara radial, tamanho correto e desaparecimento gradual; sem sombras sólidas das partículas.
- [x] Confirmar contatos reais na areia, fim da emissão após voltar à pista e ativação na passagem pela duna.
- [x] Limitar poeira da passagem ao volume do túnel e distribuí-la atrás do carro.
- [ ] Aprovação em uma volta manual pelo `Jogar.cmd`.
- [ ] Medir desempenho durante uma volta completa. As capturas com tempo fixo não são um benchmark de FPS.

Capturas feitas com Godot Forward+ na cena atual, com HUD e câmeras do jogo.
A captura é automatizada e usa contatos físicos reais; não representa uma volta manual concluída.

| Etapa | Antes | Depois |
| --- | --- | --- |
| Carro e pista, mesmo enquadramento | [Antes](build/egypt/gameplay_review/sun/before_orbit.png) | [Depois](build/egypt/gameplay_review/sun/after_orbit.png) |
| Passagem pela areia, mesmo percurso | [Antes](build/egypt/gameplay_review/sun/before_dust.png) | [Depois](build/egypt/gameplay_review/sun/after_dust.png) |
| Climas | — | [Bruma](build/egypt/gameplay_review/haze/after_orbit.png) · [Tempestade](build/egypt/gameplay_review/storm/after_orbit.png) |
| Duna | — | [Poeira na saída](build/egypt/gameplay_review/sun/after_tunnel.png) |

### Torcida reutilizável e ambientação

- [ ] Concentrar detalhes em setores: largada/boxes, pirâmides, oásis e duna.
- [ ] Variar agrupamento, escala e silhueta de palmeiras, pedras e ruínas.
- [x] Criar `CrowdKit` independente do Egito, reutilizável em todos os mapas.
- [x] Arquibancadas S/M/L, público em pé e módulos com bandeiras.
- [x] Variar poses, roupas, ocupação das fileiras e pequenos movimentos.
- [x] Instâncias por geometria, cores por espectador e versão simplificada à distância; custo medido em chamadas de desenho.
- [x] Substituir as quatro arquibancadas: 505 espectadores, corredores, cobertura, bancos e sinalização própria.
- [x] Concentrar tendas de loja/bebidas, visitantes e barreiras junto às arquibancadas.
- [x] Verificar implantação: margem mínima amostrada de 8,30 m entre a área dos módulos e a borda do asfalto.
- [ ] Aprovar torcida em movimento e medir FPS/tempo de quadro durante uma volta manual.

| Torcida — mesma câmera | Antes | Depois |
| --- | --- | --- |
| Conjunto | [Antes](build/egypt/crowd_review/before_front.png) | [Depois](build/egypt/crowd_review/after_front.png) |
| Personagens de perto | [Antes](build/egypt/crowd_review/before_detail.png) | [Depois](build/egypt/crowd_review/after_detail.png) |
| Câmera de corrida | [Antes](build/egypt/crowd_review/before_gameplay.png) | [Depois](build/egypt/crowd_review/after_gameplay.png) |

O kit usa cinco lotes de geometria por módulo, com animação de braços/bandeiras
no shader. A versão simplificada entra a partir de 205 m, com transição até
230 m. No enquadramento de corrida revisado, mostrar as áreas de torcida
acrescentou 62 chamadas de desenho ao quadro (1.235 total contra 1.173 com elas
ocultas); a primeira implementação deste kit acrescentava 226. Essa comparação
mede custo de renderização nessa vista, não garante FPS na volta inteira.

Reuso: instanciar [`scenes/crowd_grandstand.tscn`](scenes/crowd_grandstand.tscn).
No Inspector, configurar `size_preset` (S/M/L), largura opcional, seed,
ocupação, duas cores, texto, cobertura, área de tendas e `standing_only`.
A frente do módulo aponta para -Z. O kit não tem colisores nem dependência de
Egito, carro ou seleção de mapa. Os modelos Kenney anteriores foram preservados.

Limitações ainda visíveis: áreas vazias, repetição dos elementos laterais,
rostos com expressão única e sombras próximas com pontilhado. Ainda faltam
variantes artísticas mais elaboradas e áudio de torcida por proximidade.
A poeira dos pneus está
deliberadamente discreta; sua intensidade final deve ser avaliada em movimento.

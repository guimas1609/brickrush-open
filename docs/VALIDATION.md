# Verificação e critérios de entrega

## Automação disponível

`tools/verify.ps1` importa o projeto e executa `tests/smoke.gd`. O teste inclui 60 segundos simulados de repouso, aceleração, frenagem, direção progressiva, desprendimento único, restauração, invalidação e contagem sequencial de voltas. Qualquer falha retorna código de saída 1.

Teste adicional com três voltas físicas, conduzidas por um controlador de teste de baixa velocidade:

```powershell
& 'C:\caminho\Godot_v4.6.3-stable_win64_console.exe' --headless --path . --script res://tests/endurance.gd
```

Esse controlador existe somente nos testes, não é um adversário ou funcionalidade de corrida. O teste de sequência de checkpoints em `smoke.gd` não comprova pilotagem de três voltas; isso é responsabilidade do teste de endurance e da avaliação manual.

## Avaliação manual necessária

1. Execute a área de testes. Observe o repouso e a suspensão; acelere e freie em linha reta. Confirme retorno de direção e perda gradual de aderência em curvas rápidas.
2. No circuito, complete três voltas com teclado e ambas as câmeras. Verifique que a externa não atravessa barreiras e que o cockpit permanece legível.
3. Bata de frente e depois de ré contra uma barreira, em velocidades progressivamente maiores. Confirme desprendimento da asa da extremidade atingida e ausência de atravessamento da barreira. Use R entre tentativas. A ré possui força e velocidade reduzidas: impactos leves podem não desprender a asa.
4. Compare curvas rápidas com asas intactas e danificadas; a perda de carga deve reduzir a capacidade de contornar curvas.
5. Valide R durante movimento, depois de danos e fora da pista. Não deve restar impulso anterior nem detritos. A volta em andamento deve ser descartada.
6. Cruze a chegada em contramão, ignore setores e corte o miolo. Nenhuma dessas tentativas pode produzir volta válida.
7. Pause durante uma volta: carro, tempo e detritos devem parar. Retome e verifique continuidade.
8. Após instalar templates, exporte Windows e repita uma volta no executável.

## Desempenho

Registre CPU, GPU, RAM, driver e resolução usando o sistema local. Em 1920×1080, meça no profiler da Godot após aquecimento por 30 segundos: FPS, tempo de física e tempo de renderização. Meta: 60 FPS; não é uma medição já obtida. Comece em Compatibility e ajuste sombras antes de considerar Forward+.

## Situação atual

**Freios e POV:** `brakes.gd` compara a resposta anterior e atual a 72 km/h em piso plano: 13,86 m contra 12,83 m, sem desvio em reta. `pov_regression.gd` passou em oito verificações de folga, camadas de renderização, sincronização do interior, material do piloto e reset. `pov_motion.gd` executa frenagem/curva, alternância C e reset R com renderização real e salva `build/pov_braking.png` e `build/pov_reset.png`. As luvas são marfim e as mangas azul-escuras, com acabamento fosco. Física geral, ré e três voltas foram verificadas novamente.

**Cena de referência reconstruída:** agora é a cena padrão, em Forward+ / Vulkan. A direção visual e as limitações estão em `VISUAL_DIRECTION.md`. Testes da nova cena: smoke (19) e integração de cockpit detalhado (9) aprovados; três voltas em 123,50 segundos. A amostra estática final em alvo fixo de 1920×1080 registrou 113,6 FPS médios e percentil 95 de 10,03 ms na RTX 3050 6 GB. Esse resultado substitui as amostras iniciais de janela sujeitas a DPI e não certifica toda a volta. O teste visual ainda registra um aviso de liberação de sete texturas GPU no encerramento.

Circuito, primeira passagem de materiais naturais: mapas 1K de asfalto e relevo, marcas de borracha, linhas de bordo, concreto, brita, grama, cercas, árvores derivadas de modelo CC0, boxes e placas. Capturas das câmeras externa e cockpit revisadas em 1920×1080. A amostra estática na largada, com VSync desligado, RTX 3050 6 GB e Compatibility, registrou aproximadamente 630 FPS médios e 2,3 ms no percentil 95, após dois segundos de aquecimento e cinco de coleta. Isso não representa o pior caso do circuito nem substitui perfil de uma volta inteira. Relatório completo em `build/circuit_report.json`; script reproduzível em `tests/circuit_visual.gd`.

Após a mudança do cenário: smoke (19 verificações), ré (10), imersão headless (8) e três testes estáticos aprovados; três voltas físicas completadas em 123,50 segundos. Traçado e parâmetros de pilotagem preservados. As árvores são imagens orientadas à câmera, e prédios/arquibancadas ainda são geometria simples: esta etapa não constitui acabamento fotorrealista final.

Cockpit e áudio: `immersion.gd` passou em oito verificações headless e onze com janela/renderização e áudio ativos, incluindo as seis camadas de som, reprodução dos loops e silêncio. Captura visual do cockpit revisada para legibilidade. Volante acompanha direção, painel exibe marcha/velocidade/RPM aproximado e nove LEDs indicam rotação. V desativa movimento da câmera. Testes de física e ré passaram novamente; endurance manteve três voltas em 123,50 segundos simulados. A qualidade percebida do som e o conforto dos movimentos ainda dependem do feedback do jogador.

Atualização audiovisual: importação do WAV e compilação aprovadas, testes de física e ré aprovados e três voltas em 123,50 segundos. As rodas giram proporcionalmente à velocidade com raios visíveis; a câmera externa varia suavemente seu campo de visão. O som é sintetizado e provisório, com M para silenciar. Nos testes headless o áudio fica desativado; timbre, volume percebido e qualidade visual exigem avaliação no jogo aberto.

Atualização da transmissão: `reverse.gd` passou em dez verificações físicas de frenagem, engate após parada, limite da ré, retorno ao avanço, comandos simultâneos e reset. `smoke.gd` e `endurance.gd` foram executados novamente após a mudança, ambos aprovados; três voltas em 123,50 segundos simulados. Os parâmetros da ré e a espera de engate ficam em `VehicleConfig`.

Em 19/10/2026, a Godot 4.6.3 foi obtida pelo endpoint oficial de downloads e instalada em `tools/godot`. Importação e compilação concluídas. `smoke.gd`: 19 verificações aprovadas, incluindo 60 segundos de repouso simulado. `endurance.gd`: três voltas físicas em 123,50 segundos simulados, código de saída 0. O smoke acelerado emitiu um aviso de capacidade do sistema de tarefas do Jolt; não houve falhas de teste. Os três testes estáticos passaram. Desempenho, colisão em velocidade máxima, avaliação humana de dirigibilidade e revisão visual permanecem pendentes.


### Correção de proporções — halo compacto
- reference_integration: 9 verificações aprovadas; pov_regression: 8 aprovadas.
- car_proportions (renderizado): 10 verificações aprovadas, incluindo halo único, largura, enquadramento e ambas as asas/restauração.
- pov_motion (renderizado): aprovado; câmera mantém distância em aceleração, ambas as visões operam em movimento, frenagem/curvas, alternância e reset mantêm alinhamento e vibração.
- Capturas frontal, lateral, traseira, externa e cockpit revisadas; suporte do halo reposicionado à frente do painel após revisão.
- Desempenho na mesma resolução/enquadramento anterior: 135,62 → 128,72 FPS (−5,09%).
- Aviso conhecido de sete texturas ao encerrar testes gráficos. Verificação headless também apresentou avisos intermitentes de limite de jobs do Jolt, sem falhas nas asserções.


### Ambiente chuvoso e panorama
Iluminação: 11 verificações aprovadas; física: 19; proteção do cockpit: 8; integração: 9. Seis capturas antes/depois em build/environment. Volta gráfica em 1080p: 66.33 FPS e P95 19.518 ms, após uma volta de aquecimento; meta aprovada. Configurações e limitações em docs/ENVIRONMENT_LIGHTING.md.

Testes gráficos finais aprovados: pov_motion (distância da câmera, curvas, frenagem, C, R e vibração); driving_effects (10 verificações de superfícies, V12, mute, pausa e reset). Continua aviso conhecido de sete texturas ao encerrar a Godot.


### 200 km/h e V12 gravado
- F1: força nominal 24000 N e queda quadrática por velocidade; limite nominal continua 80 m/s. A limitação por aderência permanece. Ré mantém sua curva e limite anteriores.
- high_speed: 200,101 km/h na reta principal após entrada a 90 km/h, em 137,26 m e 3,35 s. Não é um teste de 0–200. Velocímetro continua calculado a partir da velocidade física × 3,6.
- Frenagem separada em asfalto aberto: de 200 km/h para menos de 0,5 m/s em 2,75 s e 64,63 m, sem barreiras ou ré ajudando a parar. Não houve alteração adicional dos freios.
- high_speed_visual: 200,000 km/h, efeito periférico em intensidade 1 e FOV externo 52,36 graus. Capturas build/speed_200_chase.png e speed_200_cockpit.png.
- reverse (10), smoke (19), brakes e driving_effects (11) aprovados. O último também confirma as três faixas gravadas e o mute.
- Fonte sonora: V12 Formula One Engine.mp3, monsteruno, Freesound 67893, CC Sampling+ 1.0; termos e transformações em assets/audio/RECORDED_V12.md. Não foi afirmado modelo/ano de F1 ou RPM autenticada. A fonte pública é comprimida e a integração requer avaliação auditiva do usuário.
- V desliga o movimento de câmera e os traços de ar; M silencia áudio. O vento sonoro continua independente de V.


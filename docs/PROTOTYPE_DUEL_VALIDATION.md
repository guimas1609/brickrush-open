# P16.1 / C19.1 — integração e validação

## Estrutura

- Uma geometria em `p161_model.gd` e uma montagem física/visual em `prototype_assembly.gd`. Identidades são recursos separados, com nome, cores, rugosidade e metalicidade do detalhe.
- P16.1: vermelho e dourado metálico. C19.1: azul profundo e laranja não metálico. Borracha, tecido e estrutura têm materiais distintos e não herdam a troca de pintura.
- A sessão de protótipos desativa a construção visual legada: não monta mais um carro antigo e depois o oculta. Corpo físico, configuração, direção e raios de contato foram preservados.
- O menu oferece IA ou dois jogadores. J1 escolhe a identidade; o outro carro usa a identidade oposta. Ambos têm colisão física entre si. Fragmentos continuam sem colisão com os carros.
- Checkpoints preservam o sinal legado e oferecem `checkpoint_crossed_by(vehicle,index,forward)`. A sessão nova filtra por carro; J2 tem contagem própria e a IA não altera a volta de J1.

## Controle local e IA

Dois jogadores usam tela dividida horizontal, duas vistas do mesmo World3D e câmeras independentes. J1 usa WASD/C/R; J2 usa setas/End/Home. Esc pausa a sessão inteira. As três câmeras de cada jogador são cockpit, externa próxima e externa distante (8,5 m atrás, 3 m acima, FOV 50°). O menu inicia no modo local para facilitar o teste com o irmão do usuário.

A IA usa pontos de antecipação, volante progressivo, aceleração e freio físicos, com limite de 90 km/h na reta e redução em curvas. Freia atrás do jogador e não planeja ultrapassagens. Em espera, usa a regra de dois pedais para evitar engatar ré automaticamente. Se sair da pista ou ficar presa, procura um ponto de recuperação a pelo menos 12 m do outro carro. O botão de restauração de cada jogador afeta somente seu carro.

## Iluminação e geometria

Foi identificada uma causa geométrica dos artefatos: o fechamento das extremidades dos painéis tinha orientação invertida e compartilhava grupos de suavização com as laterais. As tampas agora apontam para fora e usam grupos separados. O ensaio verifica normais finitas, unitárias e orientação de ambas as tampas de todos os painéis moldados.

Sombras direcionais usam quatro cascatas, mistura entre divisões e resolução 4096; atlas de postes 2048, bias revisto e orçamento global de três postes. Seleção considera ambos os veículos, prioriza J1 e usa retenção de 5 m na classificação e 4 m no limite de alcance, com transição de 0,35 s. Não existe luz presa à câmera.

O SSAO foi reduzido de raio 0,7/intensidade 1,4 para 0,38/0,85, evitando escurecimento amplo sobre peças próximas. Em sessões de dois carros, restaurar J1 força nova seleção de postes sem apagar instantaneamente todas as sombras do outro veículo.

Reflexos do cenário usam seis capturas estáticas de 256 pixels por face, excluindo os dois veículos pela camada de cenário. Pintura e metal têm rugosidade e clearcoat controlados; a luz ambiente passou de 0,58 para 0,70 e a direcional de 0,32 para 0,36 para melhorar a leitura sem substituir o céu nublado. Chuva e piso molhado permanecem; spray e sobreposição de velocidade continuam desligados nos protótipos.

## Testes

- `prototype_geometry.gd`: verificação das 16.596 normais das carenagens e das tampas; zero inversões detectadas pelo teste.
- `prototype_duel.gd`: escolha das duas identidades, independência de materiais, colisão física, frenagem da IA, recuperação segura, isolamento de checkpoints, câmeras, controles de ambos os jogadores e pausa.
- `prototype_duel.gd -- --endurance`: três voltas por checkpoints para cada carro, em 97 segundos simulados, zero recuperações e zero falhas.
- `p161_integration.gd`: quatro rodas, raio constante, cockpit fechado, volante, aceleração, duas asas e restauração.
- `environment_lighting.gd`: orçamento de sombras, transições, panorama, seis capturas estáticas e exclusão dos veículos.
- `prototype_visual_review.gd`: capturas em três pontos e três câmeras; medições Vulkan em 1920×1080 para um carro, dois carros visíveis e dois jogadores em tela dividida. Resultados em `build/prototype_review/`.

A captura anterior à alteração tem área útil de 1920×1061 por causa da borda da janela; não deve ser usada como comparação percentual direta com as medições finais de 1920×1080. Os testes de imagem são amostras, não garantia de taxa mínima durante toda a volta. O motor registra sete RIDs de textura pendentes ao encerrar os ensaios com janela; a execução termina, mas esse diagnóstico permanece para investigação posterior.

### Amostras de desempenho — RTX 3050 Laptop 6 GB, Vulkan, 1920×1080

| Cenário | Mediana por quadro | P95 por quadro | FPS aproximado pela mediana |
|---|---:|---:|---:|
| Um protótipo | 16,255 ms | 17,530 ms | 61,5 |
| Dois protótipos visíveis, uma câmera | 16,759 ms | 17,768 ms | 59,7 |
| Dois jogadores, duas vistas horizontais | 17,032 ms | 18,638 ms | 58,7 |

Cada amostra contém 180 quadros após aquecimento, em enquadramento externo. A medição de carro único e a de câmera única com dois carros antecedem o último ajuste de SSAO; a tela dividida inclui esse ajuste. Esses dados registram o custo observado da rodada, não uma comparação isolada de uma única opção gráfica. `prototype_motion_review.gd` também produziu capturas em movimento nas três câmeras e após restauração; arquivos em `build/prototype_review/moving/`.

## Limites mantidos

Sem refinamento de áudio nesta rodada: motor apenas para J1 e ambiência única. As mãos continuam provisórias. IA conservadora, sem estratégia de corrida. P16.2 não foi iniciado. O estúdio e a cena individual permanecem disponíveis.

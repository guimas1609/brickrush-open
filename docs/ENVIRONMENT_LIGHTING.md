# Ambiente chuvoso e iluminação

A cena reference_stage usa resources/rainy_environment.tres (EnvironmentLook) para exposição, céu, ambiente, sol, neblina, luzes, alcance de sombras, resolução de reflexos e passos SSR. A direção é chuva dramática com céu frio e postes quentes. O HDRI continua fornecendo iluminação e reflexos do céu; a imagem da floresta serve como cenário distante.

## Panorama
Asset selecionado: assets/textures/forest_panorama.png, RGBA com transparência real. Criado com a ferramenta integrada image_gen, sem serviço necessário durante a execução do jogo. A ferramenta recebeu o alvo de 4096×1024, mas entregou 2172×724; esta é a resolução nativa efetivamente usada, sem aumento artificial. Uma segunda tentativa de expansão também devolveu a mesma resolução e não substituiu o asset selecionado.

Prompt original:
Create a photorealistic game environment asset: one extremely wide panoramic strip, aspect ratio 4:1, target 4096x1024, of a distant dense temperate deciduous forest treeline under cold dark overcast rainy daylight. Transparent background above the irregular natural canopy silhouette and around the forest; no sky pixels. The bottom is continuous dark forest understory, not ground terrain. Trees vary naturally in height and crown shape, dark muted olive and cool green leaves with atmospheric blue-grey haze, realistic photographic detail, not illustration. View from ground level toward distant forest at 300-400 metres. Entire width continuous forest, left and right edges visually matching for horizontal repeat; avoid distinctive focal trees at edges. No roads, racing circuit, cars, buildings, people, lights, fences, mountains, words, logos or graphic elements. Soft diffuse lighting, no sunbeams or directional baked highlights. This is a transparent cutout forest backdrop, not a scene mockup. Keep the treeline inside the image with generous transparent space above.

O anel fixo de raio 380 m e altura 90 m tem 128 segmentos. A repetição horizontal é calculada a partir da proporção da imagem, sem esticar uma única árvore ao longo de todo o circuito. O shader mistura as extremidades para evitar uma linha de junção dura, preserva o recorte transparente, desvanece a base e recebe neblina. Não lança sombras. O fundo é distante e não substitui a geometria próxima.

## Iluminação e reflexos
Postes usam SpotLight3D direcionados à pista. O controlador seleciona os três mais próximos dentro do alcance configurado e desvanece a opacidade de suas sombras em 0,35 s; não mantém mais de três mapas ativos. R reinicia a seleção; Esc congela atualização.

Seis ReflectionProbes UPDATE_ONCE cobrem os setores do circuito. Capturam apenas o bit de cenário 1<<9; o carro, cockpit e detritos ficam fora dessa captura. A geometria do cenário continua nos seus bits originais e ganha o bit adicional. SSR preserva reflexos dinâmicos em tela, com suas limitações de oclusão e bordas. Godot 4 configura a resolução do atlas na inicialização: o projeto define 128 e a cena aplica o valor de EnvironmentLook ao iniciar; alterações exigem reiniciar a cena/aplicação.

Asfalto usa tangentes, orientação de faces corrigida e perturbação de normal no espaço do chão; poças são máscaras contínuas em coordenadas de mundo. A pista plana recebe sombras, mas não as lança. Não houve alteração de posição dos vértices nem da aderência; trimesh aceita colisões em ambas as faces como antes.

## Vegetação e limites
As árvores próximas usam uma versão com cerca de 215 mil triângulos de folhas; versões distantes conservam folhas com sua área original. O script de LOD é ativado explicitamente após ser anexado a um nó que já entrou na árvore. A versão próxima fica restrita a 27 m do centro do grupo; árvores além de 45 m não lançam sombras. A geometria vem do Tree Small 02 CC0, descrito em assets/THIRD_PARTY.md.

Os personagens das arquibancadas e parte das construções continuam simplificados. O objetivo é uma melhora de atmosfera e profundidade, não equivalência fotográfica às referências. Permanecem limitações de SSR e aviso conhecido de sete texturas ao encerrar a sessão gráfica.

## Verificação
- tests/environment_lighting.gd: 11 verificações de horizonte, reflexos sem veículo, limite e transição das sombras, pausa, reset e LOD.
- tests/environment_visual.gd -- --before: seis capturas antes (três pontos × duas câmeras).
- tests/environment_visual.gd -- --lap: seis capturas depois, uma volta de aquecimento e uma volta física medida em 1920×1080; relatório em build/environment/lap_report.json.
- Os parâmetros são fixos entre capturas antes/depois: posições, câmeras e tamanho de renderização. Exposição é fixa em cada versão, com a mudança planejada entre as versões; não há exposição automática.

Medição preliminar: configuração de copas menos densas, 82,28 FPS / P95 13,54 ms; copas densas com alcance anterior de sombras, 45,99 FPS / P95 28,57 ms. A configuração final restringe copas detalhadas, sombras e SSR para equilibrar qualidade e desempenho. Usar o relatório final da volta para os números da entrega.


Configuração de equilíbrio escolhida: SSR com 24 passos, três sombras locais com alcance de 38 m, sombras de árvores até 45 m e copas de maior detalhe até 27 m do centro do grupo. Resolução de reflexos: 128. As demais distâncias são editáveis em EnvironmentLook; o LOD de árvores está em tree_cluster.gd.

As onze verificações de iluminação passaram; também passaram as 19 verificações de física, oito de proteção do cockpit e nove de integração. A configuração intermediária de equilíbrio mediu 67,63 FPS, mas P95 20,197 ms, ainda fora do limiar estrito; isso motivou a redução final de SSR e LOD. As medições não devem ser confundidas com FPS de uma cena parada.

Referência técnica para os ajustes: documentação oficial de RenderingServer, https://docs.godotengine.org/en/stable/classes/class_renderingserver.html . A API antiga de resolução por ReflectionProbe emite aviso de indisponibilidade no Godot 4 e não é usada; a resolução é configurada no atlas global ao iniciar.


Resultado final: 66.33 FPS médios, P95 19.518 ms, 2695 quadros em 40.628 s, uma volta física medida após uma volta de aquecimento, resolução 1920×1080. Meta aprovada no computador disponível (RTX 3050 Laptop 6 GB). Esse resultado não garante 60 FPS em outros computadores ou em todas as condições.

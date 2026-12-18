# Egito — revisão de sombras, solo e horizonte

Implementado em 23/10/2026 após a avaliação visual do usuário. Esta revisão substitui a aparência da primeira etapa de imersão.

## O que mudou

- Sombras direcionais com atlas de 8.192 pixels, profundidade de 32 bits, filtro Soft High e PCSS com tamanho angular de 0,55°. Alcance reduzido de 200 para 140 m e cascatas concentradas perto do carro. MSAA 4× durante a sessão do Egito e TAA nas câmeras externas. O cockpit usa MSAA sem filtro temporal para evitar rastros nos números do painel. As configurações são restauradas ao sair.
- Areia com cor e grão da textura original, mistura de duas orientações/escalas, variação ampla de tonalidade e pequenas manchas minerais. O relevo fino usa diferenças locais da imagem e desaparece gradualmente com a distância. A colisão continua lisa.
- Pequenos seixos decorativos fora das zebras, agrupados em MultiMesh e com desaparecimento gradual à distância.
- Asfalto do Egito com mais detalhe do agregado, normal mais presente e menor reflexão especular no piso seco. O shader compartilhado mantém os valores anteriores como padrão para os outros mapas.
- Horizonte em PNG: céu e nuvens do panorama existente combinados com o recorte de dunas/rochas do projeto. Projeção angular, fechamento suave da emenda horizontal e bordas verticais sem repetição. Sol alinhado com a luz real; versão noturna com cores frias, lua e estrelas.
- As serras geométricas simplificadas foram rebaixadas para não bloquear o cenário em PNG. Dunas próximas e monumentos continuam em 3D.

## Pesquisa e recursos

A escolha de cascatas próximas, filtro de sombra, PCSS e antialiasing foi baseada na [documentação oficial do Godot sobre luzes e sombras](https://docs.godotengine.org/en/stable/tutorials/3d/lights_and_shadows.html), na [API RenderingServer](https://docs.godotengine.org/en/stable/classes/class_renderingserver.html) e na [arquitetura do renderizador no repositório oficial](https://github.com/godotengine/godot-docs/blob/master/engine_details/architecture/internal_rendering_architecture.rst).

Também foram consultados o [catálogo de areia da Poly Haven](https://polyhaven.com/textures/ground-terrain/sand) e [Rogland Sunset](https://polyhaven.com/a/rogland_sunset). O download externo pelo shell não estava disponível, portanto nenhum desses dois recursos foi importado. Foram utilizados os PNGs já existentes no projeto (`desert_panorama_v1.png`, `desert_horizon_cutout_v1.png`, `sand_ripples_generated_v1.png`) e Rock 01 já licenciado em `assets/THIRD_PARTY.md`. Os PNGs do deserto são imagens geradas em uma etapa anterior, e não fotografias da Poly Haven. Nenhuma imagem nova foi gerada nesta revisão.

## Verificação

- `tests/egypt_immersion_check.gd`: aprovado para Pôr do sol e Noite; quatro rodas apoiadas, cockpit em deslocamento físico, varredura do circuito nas duas câmeras e restauração de MSAA/TAA ao sair da cena.
- `tests/egypt_terrain_clearance.gd`: 3.860 amostras, desvio máximo de 2,03 mm junto à pista e bases dos monumentos preservadas.
- Capturas reais em `build/egypt_immersion/beauty_before_sunset_*.png`, `beauty_after_sunset_*.png` e `beauty_after_night_*.png`. As comparações usam a mesma câmera e resolução de 1440 × 900.
- Sem áudio em todas as execuções (`--audio-driver Dummy`).
- Varredura gráfica sem `--fixed-fps`, RTX 3050 Laptop, 289 quadros medidos por câmera/clima: pôr do sol com média de 12,25 ms na câmera de corrida e 8,45 ms no cockpit; noite com 11,56 ms e 8,27 ms. P95 de 16,97 / 12,10 / 15,57 / 12,12 ms, respectivamente.

Esse teste percorre o mapa com a física congelada; não representa uma volta completa dirigida nem garante o mesmo desempenho em outras máquinas. A qualidade nova custa mais que a primeira etapa, principalmente por sombra 8K, TAA e MSAA 4×. Os testes finais não apresentaram erros de script ou de compilação de shader; persistem avisos locais de certificado/cache do ambiente.

## Limites visíveis

O horizonte distante é uma imagem 2D de resolução limitada: conserva algum desfoque e não oferece paralaxe de terreno 3D. O solo continua fisicamente plano junto à pista para preservar a dirigibilidade. A distorção experimental de calor permanece fora desta revisão.
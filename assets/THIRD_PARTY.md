# Recursos de terceiros

Recursos da Poly Haven, disponibilizados sob CC0 (https://polyhaven.com/license):

- **Asphalt 02** — https://polyhaven.com/a/asphalt_02 — `textures/asphalt_diff.jpg` e `textures/asphalt_normal.jpg`, resolução 1K. Fonte dos materiais de asfalto.
- **Tree Small 02** — https://polyhaven.com/a/tree_small_02 — `textures/tree_baked.png`, imagem com transparência gerada localmente a partir do modelo glTF 1K e seus materiais. O modelo de origem permanece em `tools/tree_source`, fora da distribuição do jogo; o circuito usa instâncias leves da imagem renderizada.
- **Blocky Characters 2.0** — Kenney, https://kenney.nl/assets/blocky-characters — `models/egypt/kenney_blocky_characters/`; personagens de plateia do Circuito das Pirâmides. CC0 1.0, sem atribuição obrigatória; `License.txt` original preservado no pacote.
- **Tree Small 02, versões 3D** — `models/tree_low.res`, `models/tree_medium.res` e `textures/tree/`: malhas simplificadas a partir dos níveis de detalhe do modelo original, com materiais 1K. Na cena detalhada, grupos próximos recebem mais geometria; copas também usam a imagem renderizada para preservar densidade.
- **Kloofendal Overcast PureSky** — https://polyhaven.com/a/kloofendal_overcast_puresky — `textures/overcast_sky.hdr`, panorama HDRI 2K usado no céu e na iluminação da cena detalhada.
- **Egypt desert panorama and sand ripples** — imagens originais geradas localmente com image_gen para `textures/egypt/desert_horizon_cutout_v1.png` e `textures/egypt/sand_ripples_generated_v1.png`; usadas, respectivamente, como horizonte distante e detalhe do terreno do Circuito das Pirâmides.
- **Sand Dunes** — Helindu, https://sketchfab.com/3d-models/sand-dunes-6bd9a0d96ef4463a8efd45af2be595ac — `sand_dune.glb`, duna de fundo do Circuito das Pirâmides. Licença CC BY 4.0; usada como cenário sem colisão.

Os arquivos do modelo de origem foram conferidos pelos hashes MD5 fornecidos pela API da Poly Haven. A imagem é gerada com `tools/bake_tree.gd`; as malhas reduzidas, com `tools/build_tree_lod.gd` (padrão: medium; argumento `-- --low`: low). Para reimportar a origem, remova temporariamente `tools/tree_source/.gdignore` e restaure-o depois da geração. A pasta é excluída do controle de versão e da importação normal para evitar distribuir o modelo pesado. O treino seco usa representações planas; a nova cena combina essas representações com árvores 3D simplificadas.

Tree Small 02: tree_near.res usa um nível de folhas mais detalhado, gerado com tools/build_tree_lod.gd -- --near; tree_forest.res preserva grupos de triângulos de folhas, gerado com tools/build_forest_lod.gd. Continuam derivados do mesmo modelo CC0.

forest_panorama.png é uma imagem original gerada com a ferramenta integrada image_gen; não é fotografia da Poly Haven. Prompt, resolução real e uso encontram-se em docs/ENVIRONMENT_LIGHTING.md.


Áudio V12 gravado: “V12 Formula One Engine.mp3”, monsteruno, Freesound 67893, CC Sampling+ 1.0. Pequenos trechos foram transformados em três loops; fonte, termos e alterações em assets/audio/RECORDED_V12.md. Não é CC0.

- **Rock 01** — https://polyhaven.com/a/rock_01 — três mapas 1K (cor, normal OpenGL e rugosidade) em `textures/rock/`, CC0: https://polyhaven.com/license. Metadados oficiais e hashes MD5 em `../tools/rio_rock_files.json`; arquivos conferidos no download. Utilizados no terreno do Rio com projeção em três eixos. Powered by Poly Haven (consulta de metadados pelo API).
- **Tree Small 02, copa intermediária do Rio** — `models/tree_canopy_lod.res`, derivada da malha CC0 `tree_forest.res`, preservando cartões de folhas completos; gerada por `../tools/build_rio_canopy.gd` (8.732 triângulos). Acompanha as atribuições de Tree Small 02 acima.

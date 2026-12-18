# Estudo: garagem personalizada

A garagem poderá oferecer pintura e adesivos sem modificar os modelos originais. Cada carro do jogador terá uma cópia independente da identidade (`PrototypeIdentity`), que já possui cores principal e de destaque; a montagem usa essa identidade para construir o modelo. É necessário mapear as peças e materiais de cada modelo, pois nem todas as partes usam as mesmas convenções e algumas geometrias são agrupadas. Os carros da IA já recebem identidades independentes; a personalização deve ser aplicada exclusivamente à cópia do jogador.

Para uma primeira versão, oferecer duas cores por carro, prévia 3D giratória e pontos de adesivo definidos por modelo. Importar imagens PNG/JPEG escolhidas em diálogo local, copiar os arquivos para `user://` e guardar referências, posições, escala e rotação em um perfil versionado por modelo. Para respeitar a transparência, aceitar PNG com canal alfa; recorte, escala e rotação no editor não precisam alterar o original. A aplicação pode usar planos de adesivo sobre superfícies mapeadas, evitando alterar malhas e materiais compartilhados. Testar limites por modelo, transparência, superfícies curvas, câmera interna, desempenho e persistência após reiniciar.

Limitar dimensões e tamanho dos arquivos, verificar falhas de leitura e mostrar uma prévia antes de salvar. Imagens ausentes ou inválidas devem ser ignoradas com aviso e a pintura mantida. Para online, envio, moderação e privacidade de imagens precisam de projeto próprio antes de compartilhar adesivos; nesta fase o estudo prevê apenas uso local. A escolha entre projeção de decalques e textura composta deve ser validada num protótipo com os diferentes modelos antes de expandir a todos.

## Apelido e apresentação

O futuro fluxo online deve pedir o apelido antes de o jogador marcar que está pronto. A garagem pode oferecer um adesivo de texto com esse apelido, com cor, tamanho e posição ajustáveis; a abertura da corrida poderá enquadrar cada carro para exibi-lo. Isso depende da garagem e do modo online, que ainda não foram implementados.

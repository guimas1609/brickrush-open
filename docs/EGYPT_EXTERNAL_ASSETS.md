# Egito — ativo externo selecionado

## Esfinge de Gizé

**Candidato selecionado:** [The Great Sphinx of Giza - Egypt, por Chenzoss](https://sketchfab.com/3d-models/the-great-sphinx-of-giza-egypt-f169dbe7974648babe327179091e0ee3).

- Licença exibida na página: CC BY (atribuição obrigatória).
- Geometria anunciada: 40 mil triângulos / 20 mil vértices.
- Fonte: download oficial do Sketchfab; requer uma sessão autenticada para obter o arquivo.
- Uso previsto: substituir exclusivamente a Esfinge procedural criada em `scripts/egypt_track.gd`.

## Integração planejada

1. Baixar o pacote original pela página do autor e preservar o arquivo-fonte com os créditos/licença.
2. Conferir se o pacote contém GLB ou glTF com texturas e importar isoladamente na Godot.
3. Normalizar escala, orientação e ponto de apoio, sem mudar a posição atual da Esfinge (`157, 0, -112`).
4. Aplicar colisão simplificada separada para manter a estabilidade do carro.
5. Manter as três pirâmides procedurais atuais, o traçado, os portões e a física sem alteração.
6. Capturar a mesma câmera geral antes/depois e validar a cena de duas telas.

Não usar como substituto o modelo do Watt Institution: embora também seja CC BY, sua página anuncia 1,5 milhão de triângulos, inadequado para este circuito sem uma redução de malha.

# Refinamento do deserto

## Base visual

- [x] Areia lateral: mipmaps, filtragem anisotrópica e detalhe de grãos em escala menor.
- [x] Remover manchas circulares gigantes e suavizar contraste/repetição do material.
- [x] Corrigir criação do sol nos climas Sol e Bruma.
- [x] Substituir panorama esticado por terreno 3D contínuo.
- [x] Dunas com alturas variadas, normais suaves e iluminação do próprio cenário.
- [x] Unificar material da areia próxima e das dunas; eliminar a faixa reta entre terreno e panorama.
- [x] Preservar área plana da pista, zebras, palmeiras próximas e fundações dos monumentos.
- [x] Comparar capturas antes/depois no mesmo enquadramento.
- [x] Conferir Sol, Bruma e Tempestade com renderização real e carro apoiado nas quatro rodas.

## Próximos lotes

Revisão após os prints de gameplay de 22/10: o roteiro atualizado, comparações,
correções de iluminação/poeira e o checklist do CrowdKit estão centralizados
em [`JOGAR.md`](../JOGAR.md#revisão-dos-prints-de-2210--carro-pista-e-poeira).
Os checks abaixo registram implementação; o aceite visual manual segue pendente.

- [x] Iluminação: contraste, exposição, oclusão e sombras revisados para carro, asfalto e dunas nos três climas.
- [x] Detalhes laterais: pórticos de bandeiras e caixas LEGO fora da faixa de corrida.
- [x] Pirâmides maiores: escala, composição e colisores proporcionais atualizados.
- [x] Mais público: quatro áreas com CrowdKit reutilizável e 505 espectadores; comparações e limites no `JOGAR.md`.
- [x] Pneus: poeira por contato/velocidade e camada de areia temporária nos quatro pneus.
- [x] Travessia da duna: poeira adicional enquanto o carro passa pelo túnel do Setor 3.
- [ ] Revisão final em corrida e medição de desempenho: roteiro manual centralizado em `JOGAR.md`.

## Verificação da etapa de dunas

`tests/egypt_terrain_clearance.gd` interpola a malha renderizada e verifica pista,
zebras e laterais até 22 m de cada lado do centro: 3.860 amostras, desvio máximo
de 4,13 mm. Mais 64 amostras verificam as fundações dos monumentos; todas as
normais apontam para cima. Terreno: 50.625 vértices, 100.352 triângulos, gerado
uma única vez na criação do circuito.

`tests/egypt_sand_review.gd` captura a cena real em seis enquadramentos e exercita
movimento de câmera. As imagens ficam em `build/egypt/sand_review/` com prefixos
`dunes_before` e `dunes_after`. A vista `north` foi deslocada do túnel para um
ponto desobstruído durante a revisão; usar `trackside`, `shoulder`, `distance`,
`east` ou `overview` para comparações antes/depois idênticas.

Limitações: dunas externas são cenário visual; a superfície física plana
existente continua sendo usada fora do asfalto. A câmera aérea de diagnóstico
ainda pode mostrar o limite distante do terreno. O túnel do Setor 3 mantém a
casca anterior até a etapa própria. A iluminação foi corrigida funcionalmente,
mas a revisão artística completa e o benchmark de desempenho continuam pendentes.

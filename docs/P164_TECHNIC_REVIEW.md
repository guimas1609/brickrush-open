# P16.4 — painéis Technic, ABS e retrovisores

Revisão exclusiva do P16.4 em `scripts/p164_technic_model.gd`. C19.4, B22 e L13 continuam usando seus modelos anteriores. Os arquivos de B22/L13 foram conferidos por hash; os dois permanecem na seleção de quatro carros do menu do Rio e nos atalhos próprios.

## Construção

O bico usa três peças moldadas com transições arredondadas. As laterais têm ombros, entradas de ar recuadas, painéis centrais e caudas afiladas. A cobertura do motor usa duas metades e uma cauda descendente. As lâminas e endplates das asas foram arredondados; vigas perfuradas ficam acima das placas para que os furos não sejam cobertos. Pinos azuis aparecem somente em algumas junções.

O entre-eixos de 3,136 m, bitola, pneus, motor, aderência, freios e recuperação permanecem iguais à base alongada. A revisão não muda o traçado ou a ambientação do Rio.

## Acabamento

Plástico vermelho/preto sem metalicidade ou camada de verniz, com rugosidade controlada e pequena variação entre peças. O perfil próprio é reaplicado depois dos perfis de iluminação e clima, evitando que a pista original substitua o ABS por pintura automotiva. A chuva reduz discretamente a rugosidade; o restante da iluminação de cada clima é preservado.

## Retrovisores

Duas carcaças vermelhas com suportes Technic e imagens reais das câmeras traseiras no cockpit. Cada imagem tem 256 × 128 pixels e atualiza até 15 vezes por segundo enquanto o cockpit está ativo. As faces de espelho são excluídas das câmeras traseiras para impedir recursão. No estúdio, as faces usam acabamento refletivo do ambiente, sem renderizar uma pista inexistente. O funcionamento não depende de capturas externas nem modifica a física.

## Validação

- `tests/technic4_integration.gd`: uma volta de cada carro no Cristo, frenagem, montagem, suspensão e asas destacáveis; passou sem recuperações ou danos.
- `tests/p164_rio_review.gd`: quatro carros no menu, dois retrovisores, geometria finita, proporções mecânicas e acabamento calibrado sob Sol/Chuva; verifica câmeras dos espelhos sem recursão e registra prints reais.
- `tests/p164_technic_review.gd`: comparação da fábrica anterior com a atual, usando iluminação e enquadramentos iguais, com interpolação da câmera desativada.

Capturas em `build/p164_technic/before/` e `build/p164_technic/after/`. O modelo continua estilizado: as peças não são uma reprodução de um catálogo LEGO. Os retrovisores atualizam abaixo da frequência da câmera principal para limitar custo; não foi medida uma taxa mínima de quadros com dois P16 e quatro espelhos ativos. O clima de chuva existente continua mais escuro que o Sol.

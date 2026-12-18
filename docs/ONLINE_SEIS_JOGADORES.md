# Primeiro teste online — seis jogadores

O objetivo é uma sala privada de até seis pessoas, cada uma com a versão Windows do Brick Rush. O primeiro teste será de corrida normal no Rio; nomes são escolhidos antes de marcar pronto e o grupo retorna à mesma sala depois da corrida.

## Situação atual

- A regra da sala foi criada e testada localmente: seis vagas, apelido, pronto, anfitrião, início, retorno e troca de anfitrião.
- O serviço experimental independente está publicado em `https://brick-rush-online-test.vamo-lutar.workers.dev` com a largada de teste ativada. A tela de sala usa esse endereço por padrão; permite criar ou entrar por código, escolher apelido e indicar que está pronto.
- Seis clientes do jogo foram testados juntos no serviço local e no serviço publicado: criação, entrada, estado pronto e transferência de anfitrião após saída. Todos os clientes do teste foram executados neste computador, não em seis redes distintas.
- Em uma versão experimental local, seis instâncias da corrida no Rio receberam uma largada comum e a posição dos outros cinco carros. Uma simulação de chegada registrou os resultados e devolveu as seis instâncias à mesma sala. A chegada foi provocada pelo teste: não foi uma corrida completa.
- Seis instâncias locais também passaram pelo mesmo fluxo usando o serviço publicado: largada, posições, chegada simulada e retorno à sala. Ainda falta uma corrida completa com computadores e redes diferentes.
- A ordem de chegada usa os avisos dos próprios clientes, sem validação independente das voltas no servidor. A latência pode alterar a ordem observada; não usar como classificação competitiva.
- A física e colisões em rede, latência, reconexão e segurança precisam de decisões e testes próprios; o serviço de sala não é um servidor de simulação de corrida.
- A Corrida Desleal, IA, imagens importadas e personalizações compartilhadas ficam para depois do primeiro teste de corrida normal.

Um pacote Windows experimental está disponível na página do jogo para realizar esse primeiro teste com amigos. Não apresentá-lo como versão online final. O serviço está na conta Cloudflare do usuário, separado do projeto antigo. Salas expiram após duas horas; acompanhar limites e custos da conta antes de ampliar o uso.

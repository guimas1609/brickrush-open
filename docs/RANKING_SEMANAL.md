# Corridas ranqueadas semanais

## Fluxo ranqueado

Uma sala ranqueada é criada com `POST /rooms?ranked=1`. O Worker só aceita esse caminho quando `ENABLE_RANKED=true`. O código de quatro dígitos é compartilhado pelos dois pilotos. Cada piloto precisa entrar com uma conta Google válida; o Worker verifica o JWT, fixa a identidade pelo `sub`, exige `ranked:true` no ingresso e limita a sala a dois participantes.

O início é permitido somente quando uma conexão de autoridade com `OFFICIAL_SERVICE_TOKEN` está ligada à rota WebSocket `/rooms/{codigo}/authority`, os dois pilotos estão prontos e o servidor confirma a configuração Rio, sol, três voltas, sem bots ou poderes. O Worker encaminha comandos de direção ao processo Godot headless e publica somente o estado produzido por esse processo. Os clientes não podem enviar uma classificação ranqueada. O processo mede voltas, posições e melhores voltas e envia um resultado uma vez; o Worker vincula cada identidade à lista de participantes da sala, valida todos os finalistas ativos e só então grava o resultado no D1.

Se um piloto abandonar, o processo remove esse carro da corrida e continua para o piloto restante. Um único finalista válido pode registrar uma vitória. Se todos abandonarem, se a conexão de autoridade cair ou se a apuração falhar, a corrida não produz resultado no ranking.

## Worker e armazenamento

O Worker normal mantém `ENABLE_RANKED=false` em [wrangler.toml](../tools/online/wrangler.toml). Para staging isolado existe [wrangler.staging.toml](../tools/online/wrangler.staging.toml), com nome, D1 e Durable Objects separados. Substitua o ID D1 de staging pelo valor criado para esse ambiente e aplique [0001_weekly_results.sql](../tools/web/cloudflare/migrations/0001_weekly_results.sql).

Configure no Worker os secrets `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_REDIRECT_URI`, `JWT_SECRET` e `OFFICIAL_SERVICE_TOKEN`. Use uma chave longa e exclusiva para staging em `OFFICIAL_SERVICE_TOKEN`; configure a mesma chave apenas no processo dedicado. Não distribua essa chave no cliente do jogo.

O ranking público é servido por `GET /ranking?week=current` e `GET /ranking?week=previous`. O D1 usa semanas de segunda-feira no fuso UTC-03. As categorias são vitórias e melhor volta.

## Iniciar o simulador dedicado

O processo usa a mesma física do projeto e roda sem áudio. Na máquina confiável, defina `BRICK_RUSH_OFFICIAL_TOKEN` e execute o auxiliar de staging:

```powershell
.\tools\online\run_ranked_authority.ps1 -WorkerBaseUrl 'https://<worker-staging>' -RoomCode '<código de quatro dígitos>'
```

O script abre `godot --headless --audio-driver Dummy` com [ranked_authority.tscn](../tools/online/ranked_authority.tscn) e [ranked_authority.gd](../tools/online/ranked_authority.gd). O processo deve permanecer ativo durante toda a corrida. Se a conexão cair, o Worker aborta a sala ranqueada sem publicar resultados.

## Aceitação em staging

1. Suba o Worker com `wrangler deploy --config tools/online/wrangler.staging.toml`, configure os secrets acima e aplique a migração D1 de staging.
2. Inicie o jogo em duas sessões, entre com duas contas Google diferentes, crie uma sala ranqueada e compartilhe o código da sala com o segundo piloto.
3. Inicie o simulador dedicado para esse código, marque ambos os pilotos como prontos e complete três voltas válidas.
4. Confirme ordem, melhor volta e uma vitória em `GET /ranking?week=current`; confirme também que `week=previous` permanece separado.
5. Repita abandonando uma sessão: um piloto restante só conta depois de completar a corrida. Interrompa uma corrida sem finalistas e confirme que o ranking não muda.

O modo normal de salas permanece sob `ENABLE_RACE`; `ENABLE_RANKED` fica desligado por padrão fora do arquivo de staging.

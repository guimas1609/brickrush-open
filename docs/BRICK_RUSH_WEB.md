# Brick Rush no navegador: preparação

O projeto web é independente e usa o preset **Brick Rush Web** em `export_presets.cfg`. A exportação exclui capturas, testes e ferramentas; não remove esses arquivos do projeto. O renderizador Compatibility é selecionado apenas para a plataforma web. As opções atuais geram uma versão sem threads e com texturas para computadores.

## Exportação e teste

1. Os modelos web oficiais do Godot 4.6.3 foram extraídos para `build/Godot/export_templates/4.6.3.stable` e configurados no preset; mantenha esses dois arquivos para novas exportações.
2. No PowerShell, execute `tools/web/exportar_web.ps1` na raiz do projeto. Os arquivos são gerados em `build/web`.
3. Sirva a pasta por um servidor HTTP local e abra `index.html` no navegador; não abra o arquivo diretamente. Confira menu, garagem, controles, áudio, Rio, Egito, Saturno e Corrida Desleal. Compare o visual e o desempenho com o aplicativo de computador.
4. Meça o tamanho de cada arquivo produzido. Cloudflare Pages e Workers Static Assets limitam cada arquivo estático a 25 MiB. Se o pacote ultrapassar o limite, avalie otimização e hospedagem dos arquivos maiores no Cloudflare R2, com configuração adequada de URL e acesso. A exportação atual produz um pacote de cerca de 216 MiB e um arquivo WebAssembly de cerca de 36 MiB; ambos excedem 25 MiB.
5. Antes de publicar, crie um projeto independente para Brick Rush na conta Cloudflare. Uma versão de prévia permite atualizações para testes; prévias são públicas por padrão, a menos que o acesso seja protegido.

A versão exportada abriu no navegador local com áudio Dummy: menu, seleção, corrida contra IA no Egito e aceleração por teclado foram testados. Os outros mapas, modos, controles, áudio normal, salvamento e uma corrida completa ainda precisam de validação. O renderizador web apresenta diferenças visuais e não oferece TAA. O modo online também exige implementação própria de rede e lobby; hospedagem estática não o habilita.

## Preparação Cloudflare (ainda não publicada)

O Worker em `tools/web/cloudflare/worker.mjs` encaminha apenas `index.pck` e `index.wasm` ao armazenamento R2 e serve os demais arquivos pelo recurso de arquivos estáticos. Dessa forma, tudo é carregado no mesmo endereço. `tools/web/preparar_cloudflare.ps1` copia apenas os arquivos pequenos para `build/web-cloudflare`; os dois arquivos grandes permanecem em `build/web` para envio ao R2. A configuração usa os nomes provisórios `brick-rush` e `brick-rush-builds`, que devem ser verificados na conta antes da criação.

A lógica de encaminhamento foi verificada localmente com R2 simulado; a implantação real, a associação ao R2 e o comportamento do navegador na Cloudflare ainda não foram testados. R2 requer habilitação na conta e tem franquia gratuita e possíveis cobranças por armazenamento e operações. Antes de criar recursos, verifique a conta, os limites e os custos. O Wrangler oficial aceita arquivos de até 315 MB por envio; os dois arquivos atuais cabem nesse limite. Arquivos de uma nova versão devem ser enviados junto com o HTML correspondente para evitar incompatibilidades.

No teste web local com `--audio-driver Dummy`, Saturno abriu na Corrida Desleal com nove adversários. A coleta e o uso de poderes, uma corrida completa, o áudio normal e demais circuitos não foram verificados nesta etapa.

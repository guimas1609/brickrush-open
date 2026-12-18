# Como contribuir

Use Godot **4.6.3 padrão**, sem .NET. Importe `project.godot` e execute com F5. Em Windows, o pacote completo da página Releases inclui o editor: basta usar `Abrir Editor.cmd`.

1. Faça um fork se não tiver acesso de escrita; clone o projeto.
2. Crie uma branch para sua alteração.
3. Edite cenas, scripts e recursos; preserve arquivos `.uid` e configurações `.import`.
4. Teste o menu e a pista/modo que você alterou. Informe o que foi testado no pull request.
5. Envie a branch e abra um pull request para `main`.

Os recursos originais devem ficar no Git; `.godot/` é um cache regenerado pelo editor. Executáveis e pacotes de distribuição ficam em Releases. Não envie saves, tokens, `.env`, `.dev.vars`, caches de Workers ou diretórios pessoais.

Ao rodar validações automatizadas, use `--audio-driver Dummy`, conforme `AGENTS.md`. Exemplo PowerShell, a partir da raiz:

```powershell
& './tools/godot/Godot_v4.6.3-stable_win64_console.exe' --headless --audio-driver Dummy --path . --editor --import --quit
& './tools/godot/Godot_v4.6.3-stable_win64_console.exe' --headless --audio-driver Dummy --path . --quit-after 150
```

Se o Godot estiver instalado fora do projeto, ajuste apenas o caminho do executável. Esses comandos não alteram o áudio dos atalhos de jogo.

Alguns testes históricos executados com `--script`, como `tests/smoke.gd`, ainda falham ao resolver o autoload `GameSelection`. A importação e a abertura do menu foram verificadas separadamente; a suíte histórica não deve ser tratada como aprovada.

O backend opcional está em `tools/online/` e `tools/web/cloudflare/`. Segredos devem ser configurados no ambiente do serviço; consulte os documentos nessas pastas. Não é necessário implantar o backend para editar pistas ou jogar localmente.

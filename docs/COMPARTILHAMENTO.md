# Validação do pacote de compartilhamento

A publicação usa uma cópia separada do projeto local. Inclui código, cenas, modelos, pistas, áudio e configurações de importação. Não inclui saves, caches, credenciais, referências pessoais, ferramentas-fonte pesadas ou capturas antigas da pasta `build/`.

Verificações realizadas com Godot 4.6.3 e `--audio-driver Dummy`:

- Importação completa em uma cópia sem cache: concluída. Uma segunda importação com dados do editor em pasta gravável não apresentou alertas.
- Menu principal: abriu e encerrou automaticamente sem erros.
- Cena `cristo_technic.tscn`: carregou e executou 120 quadros sem erros.
- Cena `egypt_pyramids.tscn`: carregou e executou 120 quadros sem erros de script; apresentou aviso de objetos não liberados ao encerrar.
- Teste histórico `tests/smoke.gd`: falhou ao resolver `GameSelection` no modo `--script` e foi interrompido. A suíte histórica não está aprovada.

Os testes de abertura foram headless; não substituem uma volta manual, medição de desempenho, validação visual ou teste de multiplayer. Os demais circuitos estão incluídos, mas não foram percorridos nesta publicação.

O ZIP Windows inclui o executável oficial do Godot para rodar os arquivos do projeto e abrir o editor. Não é uma exportação independente em `.exe`/`.pck`. Os executáveis ficam somente no pacote de Releases, mantendo o Git focado no projeto editável.

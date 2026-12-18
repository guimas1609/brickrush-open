# Brick Rush

Jogo de corrida em Godot 4.6.3 para jogar e desenvolver em conjunto. Este repositório contém o projeto editável, carros, pistas, músicas, texturas, modelos, testes e ferramentas.

## Baixar e jogar no Windows

1. Abra [a versão para download](https://github.com/guimas1609/brickrush-open/releases/latest).
2. Baixe **BrickRush-Windows-Completo.zip** (o ZIP do jogo, não o “Source code”).
3. Extraia o ZIP inteiro para uma pasta antes de abrir.
4. Execute **Jogar.cmd**. Para editar, execute **Abrir Editor.cmd**.

O pacote é portátil: inclui o executável oficial do Godot 4.6.3, que executa o jogo diretamente a partir dos arquivos do projeto. Não precisa instalar Godot, Git ou templates de exportação para jogar. Mantenha todas as pastas juntas; o executável sozinho não contém as pistas. A primeira abertura pode demorar enquanto os recursos são importados. Os atalhos normais mantêm o som ligado.

## Abrir o código para contribuir

Clone este repositório ou use **Code → Download ZIP**. Instale o [Godot 4.6.3 padrão, sem .NET](https://github.com/godotengine/godot/releases/tag/4.6.3-stable), importe **project.godot** e pressione **F6** para executar uma cena ou **F5** para abrir o menu principal.

Opcionalmente, copie `Godot_v4.6.3-stable_win64.exe` para `tools/godot/` para usar os atalhos `.cmd`. O pacote Windows completo já inclui esse arquivo.

Para contribuir, crie uma branch, faça suas alterações e abra um pull request. Quem não tem permissão de escrita pode fazer um fork primeiro. Não envie a pasta `.godot`, saves, credenciais ou caches. Veja [CONTRIBUTING.md](CONTRIBUTING.md).

## Conteúdo

- `scenes/`, `scripts/`, `resources/`: cenas, lógica e configurações do jogo.
- `assets/`, `musica jogo/`, `arquivos para mapa novo/` e modelos na raiz: recursos usados pelas pistas e menus.
- `tests/`, `tools/`: validação, geração de recursos e código dos serviços online.
- `JOGAR.md`: modos, controles e limitações das pistas.
- `docs/`: documentação técnica e histórico; capturas antigas em `build/` não estão incluídas.

Entre os circuitos estão Rio/Cristo, Pirâmides do Egito, Saturno, Interlagos e o cenário de vulcão; a disponibilidade de cada um depende do modo escolhido. Nem todos os modos e circuitos têm validação manual completa. O multiplayer e o login dependem de serviços externos; publicar o código não configura esses serviços. Não são necessárias contas para abrir o projeto e testar as corridas locais/IA.

## Licenças

O código segue a [licença MIT existente neste repositório](LICENSE). Recursos de terceiros mantêm suas próprias licenças; veja [assets/THIRD_PARTY.md](assets/THIRD_PARTY.md) e os créditos junto dos recursos. A licença MIT não substitui essas condições. Godot usa [licença MIT](GODOT-LICENSE.txt). O projeto não é afiliado às marcas representadas.

Para histórico das etapas anteriores, consulte [docs/HISTORICO_LOCAL.md](docs/HISTORICO_LOCAL.md).

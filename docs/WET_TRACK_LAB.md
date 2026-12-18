# Laboratório de pista molhada — etapa 1

Abra `Laboratorio Pista Molhada.cmd`. A cena `scenes/wet_track_lab.tscn`
reutiliza a sessão dos dois protótipos: escolha P16.1 ou C19.1 e contra IA
ou dois jogadores. As entradas normais, estúdio e treino individual continuam
intactos; a cena principal não foi substituída.

## Comparação

- **B:** alterna entre o material anterior e o novo, inclusive pausado.
- **J1:** WASD, C para as três câmeras, R para restaurar.
- **J2:** setas, End para as três câmeras, Home para restaurar.
- **Esc:** pausa; F11: tela cheia.

O novo tratamento está limitado ao lado esquerdo do circuito, da reta de
largada à entrada da curva norte (XZ entre -52/-111 e -23/30, transição de
5 m nas bordas). Fora desse trecho, o shader reproduz o acabamento anterior.
Não são adicionadas placas transparentes sobrepostas à pista.

## Alterações

- Máscaras estáticas de drenagem, poças médias e bordas quebradas, em
  coordenadas do mundo. As poças não deslizam com o carro nem com o tempo.
- Separação entre regiões menos molhadas, película úmida e água acumulada,
  controlando cor e rugosidade sem transformar água em metal.
- Relevo do agregado suavizado sob água acumulada.
- Ondulações pequenas com posições, fases e frequências variadas, limitadas
  às poças e atenuadas à distância para diminuir cintilação.
- Materiais anterior/experimental separados; B troca a referência do material
  sem modificar geometria, colisão, aderência ou estado dos veículos.

Spray dos pneus e overlay da câmera continuam desativados. Chuva ambiente,
HDRI, iluminação, áudio e física permanecem iguais aos da sessão original.

## Pesquisa aplicada

Foi estudado o shader Godot 4 de Lexpartizan/Mujtaba:
https://github.com/Lexpartizan/Godot_rain_shader/blob/master/godot4/raineffects2.gdshader

O estudo orientou a separação entre película, poças e normais de chuva.
Não instalamos o addon nem copiamos seu shader; a implementação do laboratório
é própria, estendendo o asfalto já existente. Permanecem as texturas Asphalt 02
da Poly Haven, CC0, descritas em `assets/THIRD_PARTY.md`. Material Maker não é
dependência desta entrega: as máscaras são procedurais e não exigem instalação.

## Verificação reproduzível

Godot 4.6.3, com caminho absoluto em `--log-file`:

```powershell
.\tools\godot\Godot_v4.6.3-stable_win64_console.exe --headless --path . --log-file 'C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/wet_lab_headless.log' --script res://tests/wet_track_lab.gd
.\tools\godot\Godot_v4.6.3-stable_win64_console.exe --path . --log-file 'C:/Users/paulo/Downloads/PROJETOS/LEGO RACING/build/wet_lab_visual.log' --script res://tests/wet_track_lab.gd -- --visual
```

O teste funcional confere a troca por B, repetição de tecla, isolamento da
cena normal, materiais, colisão, escolha dos carros e tela dividida.
O teste gráfico acrescenta capturas antes/depois nas três câmeras, na curva,
em movimento e em tela dividida. Em `build/wet_track_lab/` ficam as imagens
e `report.json`, com amostras estáticas de 180 quadros em 1920x1080, após
aquecimento, VSync desligado. Ambos os modos têm dois carros físicos;
`single` significa uma câmera de jogador, não um único carro físico.

Essas amostras não garantem desempenho em uma corrida completa. Não rodar
outros testes gráficos simultaneamente ao medir. O ambiente restrito pode
emitir aviso de cache de shaders indisponível; a compilação inicial é
excluída da amostra por aquecimento. Avisos de liberação de texturas ao sair
devem ser acompanhados separadamente de crescimento de memória em jogo.

## Limites e próxima aprovação

Validação em 20/10/2026: teste funcional do laboratório aprovado (19
verificações); teste gráfico aprovado (37 verificações, 16 capturas); regressão
dos dois carros aprovada (41 verificações). A rodada gráfica final na RTX 3050
Laptop 6 GB registrou:

| Modo, dois carros físicos | Anterior | Novo |
| --- | ---: | ---: |
| Uma câmera de jogador | 60,5 FPS | 60,6 FPS |
| Tela dividida | 57,6 FPS | 58,6 FPS |

São amostras curtas, estáticas, com a câmera externa distante. As pequenas
diferenças estão sujeitas à variação de execução; não demonstram aceleração
do shader novo. Nenhuma luz, probe, partícula ou chamada de desenho extra
foi adicionada pelo material. O teste gráfico emitiu aviso de cache de shaders
indisponível e, ao encerrar, aviso de sete texturas não liberadas; não houve
erro de compilação do shader. Não há teste de longa duração de memória nesta
etapa.

Ainda são visíveis descontinuidades em blocos nos reflexos já presentes na
versão anterior. Esta etapa não os declara corrigidos. A etapa 2 deve isolar
SSR/probes, revisar transições e iluminar melhor a carroceria. Não tentamos
esconder esses problemas com luz presa à câmera ou bloom excessivo.

Antes de ampliar o acabamento para o circuito todo, avaliar humanamente:
quantidade de água, contraste das poças, leitura em movimento, visibilidade
das curvas e diferença entre os três enquadramentos.

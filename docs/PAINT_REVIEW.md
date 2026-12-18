# Revisão de pintura e luz

`Revisao Pintura.cmd` abre uma comparação separada usando P16.1/C19.1.
**L** alterna a revisão com a etapa 5. Esta mesma revisão é a base da pista
P16.2/C19.2. B/G/T/K e todos os controles de pilotagem continuam disponíveis.

A revisão recupera os valores anteriores de exposição (0,86), iluminação
ambiente (0,70), energia do céu (0,32), contraste, energia e resposta especular
do sol e os postes (energia 14, tonalidade original). **Não** é uma reversão
integral da etapa 2: mantém o ruído inteiro estável, a camada de piso, os
ajustes de bias de sombras, SSR, LEDs e configuração segura das probes.
As poças conservam o mesmo shader, material, parâmetros e geometria; sua
aparência pode variar porque a iluminação global voltou ao balanço anterior.

A pintura recebe rugosidade 0,23, clearcoat 0,55 e rugosidade de clearcoat
0,12; vermelho/azul continuam não metálicos. Dourado mantém a metalicidade
da identidade e rugosidade 0,23; laranja continua pintura acetinada, 0,38.
As seis probes estáticas de 256 px recebem intensidade 1,10. Não há luz
presa ao carro ou à câmera, novos postes ou novas probes. Ambos os carros
continuam excluídos das capturas do cenário. L pede recaptura uma vez, não
um reflexo renderizado continuamente por quadro.

O estúdio .2 usa o HDRI já licenciado para reflexos, mantendo fundo neutro.
Essa separação usa a propriedade documentada
[Environment.reflected_light_source](https://docs.godotengine.org/en/4.6/classes/class_environment.html#class-environment-property-reflected-light-source).

`tests/paint_review.gd` passou em 36 verificações sem janela e no ensaio
gráfico. As capturas em `build/paint_review/` comparam etapa 5 e revisão nos
mesmos pontos/câmeras. Os ensaios A/B/A são estáticos em 1080p: o primeiro
individual variou de 46,57 para 107,21 FPS entre as duas referências, portanto
não permite atribuir ganho à revisão. Na tela dividida: 59,15 / 55,88 / 63,85
FPS (anterior / revisão / anterior repetido). Não há garantia de 60 FPS em
corrida. Os resultados brutos estão em `report.json`.

Reflexos ainda são uma aproximação por capturas estáticas e SSR, não ray
tracing. O céu nublado produz reflexos suaves; a leitura muda com posição,
ângulo e proximidade dos postes. O ajuste deve ser aprovado visualmente,
não tratado como realismo final.

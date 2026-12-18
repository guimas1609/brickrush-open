# V12 gravado — créditos e licença

**V12 Formula One Engine.mp3** — **monsteruno**, publicado no Freesound em 23/02/2009.
Fonte: https://freesound.org/people/monsteruno/sounds/67893/
Licença indicada pelo autor: **Creative Commons Sampling+ 1.0**.
Termos: https://creativecommons.org/licenses/sampling+/1.0/
Texto integral: https://creativecommons.org/licenses/sampling+/1.0/legalcode

A página descreve o som como motor antigo V12 de Fórmula 1. Ela não confirma modelo, ano, posição dos microfones ou rotações reais. Esta integração não afirma ser uma gravação autenticada de Ferrari 412 T2 ou de um modelo específico. Não há endosso do autor ao jogo.

## Origem e transformação
Foi utilizada a prévia pública de alta qualidade disponibilizada na própria página:
https://cdn.freesound.org/previews/67/67893_964474-hq.mp3
O download original do Freesound exige login; não foi acessado. O arquivo original completo não é incluído nos assets distribuídos do jogo. A cópia de trabalho está em tools/audio_source/, ignorada pelo projeto e pelo controle de versão.

A fonte é mono e comprimida; a página informa 22050 Hz e 56 kbps. Converter para WAV 44100 Hz não restaura detalhes perdidos na fonte.

Foram selecionados três trechos de três segundos em 74,00 s, 28,75 s e 171,25 s. Alterações: remoção de DC e frequências abaixo de 80 Hz, crossfade ordenado da emenda de aproximadamente 150 ms, correção lenta da envoltória, correção residual da emenda e normalização a pico 0,82. Os ciclos finais têm aproximadamente 2,85 segundos e são importados como PCM de 16 bits. O jogo mistura as faixas com ganho de potência constante, variando afinação pela rotação contínua da transmissão e volume pela carga. A desaceleração usa essas mesmas vozes para evitar uma cópia de fase independente. Isso é transformação por amostragem, não reprodução contínua da gravação completa.

Arquivos derivados: f1_recorded_low.wav, f1_recorded_mid.wav e f1_recorded_high.wav. O manifesto recorded_v12_manifest.json registra os trechos e mudanças. Frequências dominantes são medidas espectrais, não RPM reais autenticadas. Gerador reproduzível: tools/prepare_recorded_v12.py; requer a cópia de trabalho e NumPy apenas durante preparação, sem dependência no jogo.

## Condições a preservar
Creditar título, autor e fonte, indicar mudanças e disponibilizar os termos da licença em qualquer redistribuição. Sampling+ permite amostrar e transformar criativamente a obra para fins comerciais e não comerciais; a redistribuição integral da obra é permitida apenas para fins não comerciais. A licença contém restrição de uso publicitário e não permite impor restrições adicionais incompatíveis com seus termos. Não se trata de CC0 nem de uma autorização irrestrita.

O crédito aparece também na pausa do jogo. Ao preparar uma distribuição, incluir este arquivo junto dos créditos/licenças da versão. O áudio permanece editável em arquivos separados e os créditos não devem ser removidos.

## Qualidade e limites
Esta primeira integração usa uma gravação publicada como F1 V12 em lugar de síntese pura. Não equivale a uma biblioteca profissional com microfones de cockpit, rotações/cargas documentadas e amostras sem compressão. Não foi feita avaliação auditiva subjetiva pelo agente; foram verificados reprodução, faixas, transições, mute e ausência de picos digitais no material preparado. O ajuste fino de timbre depende de escuta durante a pilotagem.

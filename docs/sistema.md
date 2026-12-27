# O que sabemos do cartucho e do menu

Atualizado em 25/12/2026 (Etapa 0). O teste só de leitura v0.1 rodou no console.

## Cartucho do usuário
- **Confirmado: clone do v1.** Foto da tela de informações: OS Version 4, Firm. Version 1, Assembly Date 31.07.2012, Assembly Time 16:42:54. O menu abre com o cartão só de jogos, então fica na memória interna.
- Console: PC Engine branco (o primeiro modelo), pela foto. O cartucho tem um botão pequeno ao lado do microSD, provavelmente de reinício.
- O menu mostra 9 itens na raiz, inclusive `System Volume Information`, e abre essa pasta.
- Confirmado: o cartão que o usuário indicou como original (`/Volumes/PC_ENGINE`, FAT32, 8 GB) tem 1014 `.pce` e nenhum `TBED`, `os.pce`, `tos.pce`, save ou configuração. Também não há texto de menu dentro dos arquivos.
- Cópia conferida por SHA-256 em `original/` (1016 arquivos). Os jogos são idênticos aos do backup no disco ARQUIVOS.
- O macOS criou `.Spotlight-V100` e `.fseventsd` no cartão ao conectá-lo; não estão na cópia.

## Como distinguir as versões

| Sinal | v1 | v2 | Origem |
|---|---|---|---|
| Abrir um jogo | até cerca de 45 s (grava em flash) | quase imediato (RAM) | relato do blog Nerdly Pleasures |
| Menu oficial | `tos.pce`, 131072 bytes | `TBED/os.pce`, 32768 bytes | arquivos da Stone Age Gamer |
| Textos no menu | "OS Version", "Firm. Version", "OS update..." | "Turbo EverDrive V2", "Bootloader1", "Bootloader2" | textos dentro dos arquivos |

"OS v1" e "OS v2" na página de downloads são duas versões do menu do **hardware v2**. O do hardware v1 é o "v1.X OS v4", na área Legacy.

SHA-256 dos menus oficiais:
- hardware v1, OS v4: `80f115f8e961cf843df135957630121b89634fe2fd8d2a9380ccc550ff5a6a19`
- hardware v2, OS v1: `194bf018eec91045885254b5f98258faf77b1e0283ae20437accc31083cd55d8`
- hardware v2, OS v2: `60d2ca5fccc5e5e139c07d71fb0f3f443204230b2915f300b78d16e9eb7ec730`

## Clones (relatos de terceiros, lidos só em resumo de busca)
- https://pcengine.proboards.com/thread/881/super-cheap-chinese-turbo-everdrive : clone barato descrito como v1.
- https://pcengine.proboards.com/thread/1462/forum-newbie : aparelho que não ligou nem com o menu oficial nem com o TEOS; a resposta foi que parecia clone do v1.
- Não achamos relato de TEOS funcionando em clone.

## TEOS 3.01 (lido no código)
`TEOS.PCE` publicado: 32768 bytes, SHA-256 `f56560a0fce852a6a76f72ec76d4ff83b3116e57865ebc54887546c937596d84`.

- Exige o v2: 4 MB de RAM no cartucho, configuração do cartão em `$4002` (no v1 é `$4008`) e uma só chave de liberação (`$A5` em `$4005`; o v1 pede também `$56` em `$400A`).
- Aberto como jogo, copia-se para o banco 7 da RAM do cartucho e reinicia. Os outros bancos não são tocados nesse passo.
- Não achamos nenhuma escrita na EEPROM ou no registrador I2C (`$4009`).
- Não cria arquivos: só sobrescreve os que já existem. Grava no cartão em três casos:
  1. `BRAM-0x.BIN`: salvar ou trocar na tela de BRAM, com confirmação em RUN;
  2. `MB128-0x.BIN`: salvar na tela de Memory Base 128, com confirmação em RUN;
  3. `TENNOKOE.BIN`: na partida, só depois de usar o Tennokoe Bank pelo TEOS e se o conteúdo mudou.
- A tela de BRAM também pode alterar a BRAM do console (restaurar, trocar).
- Suposição: num v1 ele trava ao procurar o cartão. **Não testar num v1**: não sabemos o efeito das escritas dele sobre a flash.

## Menu oficial do v1 (OS v4, lido no binário; pode diferir do clone)
- Libera os registradores com `$A5` em `$E005` e `$56` em `$E00A`; configuração do cartão em `$E008`. É o protocolo do v1.
- Contém a sequência de apagar e gravar flash (`AA`/`55`/`80`/`AA`/`55`/`30` em `$6AAA`/`$6555`): confirma que o v1 grava jogos em flash.
- Traz o nome `TOS.PCE` e os textos "OS update..." e "DO NOT TURN OFF THE SYSTEM".
- Registradores vistos em `$E000` (banco 0 em MPR7): `+0` dados do cartão, `+3` USB, `+4` estado, `+5` chave 1, `+6` configuração, `+7` mapa de blocos, `+8` configuração do cartão, `+A` chave 2.
- Jogos: `$E007` com parte alta `$30` ou `$40` (blocos 3 e 4) antes de apagar e gravar em `$40` em diante. Para abrir: `$E006=$03`, `$E007=$43`, trava com `$E005=0` e salta para `[$FFFE]`, tudo a partir da RAM do console.
- Atualização do menu: único ponto com `$E006=$08`; copia dos bancos `$50-$5F` para `$40-$4F` e reinicia com `$E007=0`.
- O próprio menu trava e volta a liberar os registradores só por programa, rodando da RAM do console.
- Confirmado no console: um programa aberto como jogo libera os registradores e lê o cartão. Também confirmado (v0.2): apagar e gravar outro jogo nos blocos 3 e 4 e abri-lo.
- No simulador: ao ligar, o cartucho roda o bloco 0, que salta para o bloco 1. O bloco 1 parece ser o menu em uso (é o que o atualizador regrava) e o bloco 0, a partida de fábrica. Bytes `$F4-$F7` do bloco 0: data e hora de montagem, próprias de cada cartucho.
- Confirmado no console: o bloco 1 é idêntico, byte a byte (CRC32), ao menu oficial v4.
- Botões do menu oficial no simulador: RUN abre; SELECT abre de novo o último jogo sem regravar; I mostra as informações.
- `$E001` é espelho de `$E000`. Bit 0 de `$E004`: cartão pronto; bit 1: flash pronta.
- **Regra para o nosso código: nunca usar `$E006=$08` e nunca apagar ou gravar com `$E007` fora de `$3x`/`$4x`.**

## Cuidados
- `tos.pce` oficial do v1 tem o texto "OS update...": parece regravar o menu na memória interna. **Nunca pôr esse arquivo no cartão.**

## Programa de teste v0.1 (só leitura)
- Fonte em `teste-leitura/`, pronto em `saida/teste-v0.1.pce`, 32768 bytes, SHA-256 `b0457aedf9f232403fe134e9764d218a376b1a9cf4a6f58857189a9da859bf6c`.
- Linha 1: acesso aos registradores. Linha 2: compara os blocos 0 a 7 com o menu oficial v4, banco a banco (`=` igual, `x` diferente, `-` vazio). O banco 0 do bloco 0 deve dar `x` por causa da data. Linha 3: lê a raiz do cartão.
- Erros do cartão: 01 não responde, 02 não inicia, 03 recusa a leitura, 04 sem dados, E1 sem assinatura, E2 não é FAT32.

### Resultado no console (25/12/2026, fotos do usuário)
- Acesso OK. Registradores `$E000-$E00B`: `00 00 03 00 33 33 33 03 03 01 01 01`; mapa escrito e relido: `01 03` (a parte alta não volta na leitura).
- Bloco 1: 16 de 16 iguais. Bloco 0: 9 de 16 (diferem os bancos 0, 5, 6, 7, 10, 11 e 12): provavelmente uma versão de fábrica mais antiga do menu; dela **não temos cópia**.
- Bloco 2 vazio. Bloco 3: nosso teste nos bancos 0 e 1, vazio do 2 ao 7 e restos de outro jogo a partir do 8: o apagamento é em setores de 64 KB. Blocos 4 a 7 com dados.
- Cartão de 32 GB lido (FAT32), nomes corretos.

## Como o menu oficial v4 grava jogos (observado no simulador)
- Em sequência a partir do bloco 3, banco 0. Exceção: jogos de exatamente 384 KB têm os 128 KB finais no início do bloco 4.
- Descarta o cabeçalho de 512 bytes. Jogos de 2,5 MB ocupam os blocos 3 a 7.
- Troca 1 byte (`F0` por `80`) em jogos americanos que recusam o console japonês. Tem um defeito: não acha o trecho quando ele cruza uma página de 256 bytes. Na coleção, isso só afeta TaleSpin (U).
- Botões: a leitura do controle de 6 botões alterna entre direções e botões extras; no quadro extra, as quatro direções aparecem juntas.
- O aviso de quadro do vídeo (`$0000`, bit 5) só aparece com o bit 3 do registrador 5 ligado.

## Programa de teste v0.2 (abre jogos; grava nos blocos 3 e 4)
- Fonte em `teste-abrir/`, pronto em `saida/teste-v0.2.pce`, SHA-256 `ff8ed0cc4f35efedcf2b54e094f2d9636525c10426fe4e263936763a2250d0bf`. **Aprovado no console em 25/12/2026** (R-Type e Bomberman). Defeito: RUN ainda apertado entrava na primeira pasta; corrigido na fonte depois.
- Aceita jogos de até 1 MB; recusa os maiores e os de tamanho irregular, sem gravar.
- Simulador, 1014 jogos: 1005 deixam a flash idêntica à do menu oficial; 1 difere pelo defeito acima (TaleSpin); 8 recusados sem gravar (7 Street Fighter II e Krunch V0.8).
- Falhas forçadas (energia, cartão, memória, arquivo cortado, menu fora do lugar): o bloco do menu nunca foi atingido.
- Erros: A acesso; 0 a 3 cartão; F não é FAT32; L pasta; T tamanho; C arquivo cortado; P blocos fora do esperado; E apagar; R leitura; G gravação; M mapa proibido. T, C e P param antes de apagar.

## Teste v0.3: velocidade da lista
- A v0.2 relia a pasta desde o começo a cada página: 6 quadros na 2ª página, 22 na 10ª. A v0.3 guarda até 768 itens na VRAM (`$2000` em diante, 32 palavras cada) e não usa o cartão para trocar de página.
- Leitura do cartão em bloco (`TAI`, SPICFG bit 2), como o menu oficial faz.
- Medido no simulador, pasta de 197 jogos: trocar de página, 1 quadro (menu oficial: 16 a 21); entrar na pasta, 12 quadros (oficial: 91). O simulador não imita a demora do próprio cartão: os tempos reais precisam do console.
- Pasta com mais de 768 itens: os excedentes não aparecem. A maior do usuário tem 223.
- No menu oficial, II entra na pasta e RUN abre o jogo.

## SPICFG (`$E008`): correção de 25/12/2026
- Bit 0: cartão solto. **Bit 1 ligado = rápido** (antes estava anotado ao contrário no código). Bit 2: leitura automática.
- O menu oficial inicia o cartão com o bit 1 desligado, depois liga e só então lê em bloco (`TAI`, valor 6).
- Confirmado no console: a v0.3 leu em bloco com o bit 1 desligado (valor 4) e deu ERRO F. O simulador agora imita essa falha.
- A v0.4 lê 16 setores da raiz pelos dois métodos; se algum diferir, usa só a leitura byte a byte ("leitura segura"). As duas foram provadas no simulador.

## Lista da v0.5
- Cartões gravados no macOS: as entradas "." e ".." têm atributo `$12` (pasta + oculta). Visto numa imagem criada pelo Mac; explica o II que não voltava no console. O cartão falso agora faz igual.
- Ordem: 768 números de ficha em `$3500`; cada item entra no lugar certo por busca binária. Compara só as 28 primeiras letras, sem diferenciar maiúsculas; nomes iguais até ali ficam na ordem do cartão.
- Simulador, entrar na pasta: 197 jogos, 16 quadros (20 embaralhados); 768 embaralhados, 93.
- Leitura rápida em bloco (SPICFG valor 6) confirmada no console com a v0.4.

## PCE-PLUS v0.6 (`menu/`, aprovado no console em 25/12/2026)
- `menu/menu.s` + `graficos.py`, 40 KB: banco 0 partida; 1 vai para a RAM `$2200`; 2 tela e lista (`$8000`); 3 e 4 gráficos (`$A000`). Depois que começa a apagar, só roda o que está na RAM.
- A instrução de mover blocos com parâmetros escritos nela mesma (`movetr`, na ordenação) tem de ficar na RAM. Na ROM, a escrita se perde e ainda chega à flash como comando inválido. O simulador agora conta essas escritas (`perdidas`).
- Lista: até 512 itens por pasta, 55 letras por nome, fichas na VRAM `$4000`, ordem em `$3600`. Compara as 55 letras, sem o `.pce`.
- **Street Fighter II (2,5 MB)**: gravado em sequência nos blocos 3 a 7, abre com CFG=3 e MAP=`$43`, como no menu oficial. O jogo escolhe o bloco visto em `$40-$7F` escrevendo em `$1FF0-$1FF3`. Confirmado no console em 25/12/2026: o jogo abre no clone.
- **Entrega ao jogo**: o menu oficial deixa `$1402`=1. Com 7 (até a v0.5), o Street Fighter II fica em tela preta no simulador. A v0.6 usa 1.
- Simulador, 1014 jogos: 1011 deixam a flash idêntica à do menu oficial; TaleSpin (U) difere pelo defeito do oficial; 2 de tamanho irregular recusados sem gravar (Krunch V0.8 e Street Fighter II [b1]).
- 48 jogos sorteados, abertos pelos dois menus: 31 mostram imagem nos dois, 17 ficam pretos nos dois (limite do simulador).

## Capas (v0.7; aprovadas no console na v0.8, 25/12/2026)
- Arquivo `PCEPLUS/CAPAS.DAT` no cartão, só lido pelo menu. Formato em `capas/capa.js` (função `monta`): marca, lista em ordem de código e capas de 7 setores. A pasta `PCEPLUS` não aparece na lista. Sem o arquivo, ou com ele estragado ou incompleto, o menu funciona sem capas.
- O jogo é achado pelo nome: CRC-32 do nome sem `.pce`, até 55 letras, em maiúsculas, com `?` no lugar do que não é ASCII. Renomear o jogo no cartão desliga a capa.
- Capa de 80x80, 8 paletas de 15 cores (paletas 8 a 15; o visual usa 0 a 6). Duas áreas na VRAM: blocos `$2C0` e `$330`; a nova só aparece quando está completa.
- Carga: 7 quadros parado, depois um passo por quadro. Medido no simulador, cerca de 17 quadros até a capa aparecer. O tempo real do cartão precisa do console.
- `capas/capa.js` serve ao site e ao gerador (`jsc` do macOS). Acervo do usuário: 1013 nomes, 601 com capa, 386 capas; demos, músicas e 11 jogos ficam sem.
- Provas (`simulador/capas.py`): 1013 nomes com a capa certa; 24 sequências ao acaso com lista igual à v0.6; 16 casos de arquivo estragado ou erro de leitura.

## Tela preta da v0.7 e conserto automático, v0.8
- Console: a v0.7 aberta pelo menu original fica em tela preta (relato do usuário, 25/12/2026). A v0.6 abria.
- **Defeito do menu original, visto no simulador:** ele supõe que o arquivo está inteiro num só lugar do cartão e não segue a FAT. De um arquivo partido, só o primeiro pedaço sai certo. Vale para qualquer jogo. O nosso menu segue a FAT.
- Com a v0.7 partida depois de 32 KB, o banco das cores vem errado e a tela fica preta: mesmo sintoma. **Suposto** que foi isso no cartão do usuário: o macOS não informa onde o arquivo está sem senha de administrador.
- v0.8, 32 KB: o banco 0 tem a partida, o código da RAM (`$E200`) e as letras (`$F000`). Ao ligar, confere duas somas por banco (`sano`). Se algo veio errado, mostra "Arrumando o menu...", acha `PCEPLUS.PCE` na raiz e se regrava na área de jogos (`arruma`). Tenta uma vez; se não der, pede para copiar de novo o arquivo.
- O conserto depende de o banco 0 chegar certo: exige grupos (clusters) de 8 KB ou mais. O nome no cartão tem de ser `PCEPLUS.PCE`, na raiz.
- O trecho de região procurado em jogos americanos fica invertido no nosso programa. Do contrário, o menu original ou o conserto trocariam esse byte em nós, e os jogos americanos deixariam de abrir.
- Prova: `simulador/conserto.py`.

## Nome no cartão, v0.9
- Ordem do menu original (simulador): pastas antes dos arquivos; dentro de cada grupo, espaço, `!`, `-`, números, letras e, por último, `_`. A primeira linha já vem marcada. II entra na pasta; RUN abre o arquivo.
- O menu original abre qualquer arquivo como jogo, até o `CAPAS.DAT` (tela preta; só a área de jogos é gravada). Por isso o menu tem de ser o primeiro da pasta.
- O menu se acha pelo apelido curto (8.3): só as 5 primeiras letras e a extensão, porque o número depois do `~` varia. O macOS gerou `~5` e `~2`.
- v0.9: pasta `!MENU PCEPLUS` com tudo. v0.10, a pedido: `!MENU PCEPLUS.PCE` na raiz e capas em `PCEPLUS`. O conserto procura na raiz um `!MENU*.PCE` de 32 KB.

## Busca, v0.11 (aprovada no console em 25/12/2026)
- `procura` varre o cartão numa passada, com fila de pastas. Usa as mesmas 512 fichas da VRAM: jogos de 0 para cima, pastas de 511 para baixo (511 = raiz). Limites: 255 pastas e 512 fichas somadas; se não couber, avisa.
- Na busca, o último byte do tamanho na ficha guarda o número da pasta; `carrega` o separa e zera.
- Comparação (`casa`): só letras e números, até 55 letras do nome; o espaço separa palavras e todas têm de aparecer. `RTYPE` e `R TYPE` acham "R-Type".
- Blocos gráficos que não cabem até `$FF` vão para `$3A0` a `$3BF`. RAM usada: `$3B00` a `$3B71`. `$3000` a `$3473`: favoritos (v0.12).
- Corrente da FAT em círculo sem resultado: a busca não termina sozinha, mas II para.
- O tempo real da busca no console não foi medido.

## Projeto Retrogamer POA (indicado pelo usuário, visto em 25/12/2026; nada instalado)
- https://pcengine.antonioscartezzini.com.br/ e https://github.com/opssemnik/firmware-turbo-everdrive-turbo-ed-flashmaster-v1-pcengine-turbografx16 : versão modificada do OS v4 do v1, em português. Só as ferramentas têm licença MIT; o menu deriva do oficial.
- Troca o menu interno (bloco 1) pelo atualizador oficial: um arquivo `TOS.PCE` aberto no menu. Diz servir a originais e clones v1; não achei nos textos lidos relato de teste em clone. O histórico cita resultados no console e versões (v15 e v16) em que os jogos não abriam.
- O `TOS.PCE` v20 (MD5 cd31ef9a...) difere do oficial nos bancos 0, 3, 5, 6 e 10 a 15.
- Simulado: bloco 1 apagado ou gravado pela metade = tela preta, sem recuperação. No simulador o bloco 0 é cópia do menu oficial; o do cartucho real é diferente e pode agir de outro jeito. Não verificado: botão de recuperação ao ligar.

## Favoritos, recentes e ajustes, v0.12 (aprovado no console em 25/12/2026)
- `PCEPLUS/DADOS.DAT`, 65536 bytes, formato em `dados/criar.py`: 37 partes, cada uma com duas cópias (vez + duas somas). Grava sempre por cima da cópia mais velha.
- Gravação (`escreve`, `grav1`, `gravsec`, CMD24): relê o setor de destino e só grava se lá estiverem a marca, o número da parte e a cópia certos; depois relê e compara. Se não conferir, tenta mais uma vez no modo lento. Nunca muda FAT, pastas nem tamanho de arquivo.
- **Confirmado no console:** a gravação CMD24 funciona e os dados continuam depois de desligar.
- Cada ficha guarda nome, tamanho, cluster e pasta. Ao abrir por favoritos, recentes ou RUN, o menu confere se o jogo ainda está lá; se mudou, procura no cartão inteiro.
- A estrela usa um resumo de 4 bytes do nome mais o tamanho. O mesmo jogo em duas pastas recebe estrela nas duas. Sem repetição entre os nomes do usuário.
- Com o `DADOS.DAT` ausente ou estragado, o menu funciona sem essas funções.
- O código fica no banco 3, em `$A000`; RAM `$3000` a `$3473`. Ao ligar, lê 74 setores a mais.

## Busca ao vivo, menu e Sobre, v0.13 (aprovado no console em 25/12/2026)
- Com 2 letras (`BASE`) o menu lê o cartão e guarda nas fichas o que combina. Letras a mais só filtram as fichas, 12 por quadro (`filtra`); não leem o cartão. Apagar abaixo de `BASE` pede outra leitura.
- Durante a leitura, `tecvar` olha o controle entre um setor e outro, sem esperar o quadro; a pessoa continua escrevendo.
- Quem combina ganha o bit 7 no byte alto de `ORD`; RUN junta esses no começo da lista e limpa o bit (`mostra`). Fora do teclado, nenhum código pode ler `ORD` com o bit ligado.
- `BVAL` = 1 só enquanto as fichas são da busca; `varre`, `varretudo` e `lisini` o zeram.
- Se não couber tudo (512 fichas), cada letra nova pede outra leitura. Na coleção do usuário, o par de letras mais comum ("ER") tem 301 jogos, então só acontece com uma letra.
- RAM `$3B80` a `$3BB2`. Livre: 994 bytes no banco 1, 832 no banco 2 e 326 no banco 3.
- **Não medido:** quanto a leitura demora no console.

## Save state: segundo estudo, 25/12/2026 (só simulador; nada no menu)
- Ideia: a mesma rotina das trapaças, na interrupção de vídeo, percebe uma combinação de botões, guarda o jogo no microSD e devolve depois.
- O console deixa **ler** RAM (8 KB), VRAM (64 KB), cores (1 KB), mapa de bancos e registradores do processador: cerca de 73 KB. **Não** deixa ler os registradores de vídeo, som e temporizador.
- Medida (`estado/medir.py`, com o simulador alterado `estado/sim-estado.c`): guarda em 2 momentos da partida, liga o jogo de novo, devolve e compara a imagem 30 e 150 quadros depois, com os mesmos botões. 378 jogos de versão conhecida; 315 de até 512 KB deram para medir.
- Imagem idêntica nos dois momentos: 193 só com o que se lê; **230** deduzindo os registradores de vídeo (valor fixo do jogo, ou cópia que ele mantém na RAM, aprendidos em outra partida); 256 se todos fossem conhecidos (parte do resto é o próprio teste que não se repete igual).
- Jogos de até 512 KB deixam o bloco 4 livre (nos de 384 KB, parte dele) para o nosso código. Os maiores ocupam esse lugar.
- **Suposto, a provar no console**: liberar os registradores e gravar no microSD com o jogo parado no meio; tempo de gravar; som ao voltar (o simulador não tem som); leitura extra do controle de 6 botões sem trocar o modo; guardar no meio de uma transferência de vídeo (o endereço de escrita da VRAM não se lê).

## Ficha do jogo, v0.15 (aprovado no console em 25/12/2026)
- `PCEPLUS/FICHAS.DAT` (formato em `fichas/gerar.py`): um setor por jogo, com os textos já prontos e a posição de cada um. `PCEPLUS/FOTOS.DAT`: igual ao `CAPAS.DAT`. Sem os arquivos, a ficha abre só com as opções.
- Dados e fotos do libretro. A versão exata é achada pelo CRC; para as outras versões, valem os dados do jogo de mesmo nome, que podem diferir (ano ou editora de outra região).
- `ftroca` põe as fotos no lugar das capas enquanto a ficha está aberta, e `fictro` faz o mesmo com a lista de trapaças. A carga da foto usa `SECTOR` entre um quadro e outro: quem ler o cartão no meio tem de chamar `fcalma` antes.
- RAM `$34B5` a `$34CA`. Livre: 1280 bytes no banco 0, 921 no 1, 768 no 2 e **37 no 3**.

## Trapaças, v0.14 (aprovado no console em 25/12/2026)
- `PCEPLUS/TRAPACAS.DAT`, formato em `trapacas/gerar.py`. O jogo é achado pelo nome; antes de marcar e antes de abrir, o menu confere duas somas dos primeiros 8 KB. No computador, a ligação é pelo CRC do arquivo inteiro (lista No-Intro).
- Ao gravar o jogo na área de jogos, `trpset` põe no banco 0 uma rotina (guarda A, repõe os valores na RAM, segue para a interrupção do jogo) e desvia `$FFF8` para ela. O arquivo do cartão não muda.
- Lugar da rotina: trecho só de `FF` ou `00` que o jogo não leu durante o teste (`LIDOS` no simulador). Em 15 jogos não cabem todas ao mesmo tempo; a tela avisa.
- As marcadas ficam no `DADOS.DAT`, parte 36, bytes 1 a 12 (código do nome, versão, 48 bits).
- De 224 jogos com código de memória: 185 aceitos; 20 sem espaço; 15 não rodam no simulador; 3 com a interrupção fora do banco 0; 1 sem trapaça aprovada. O efeito de cada código dentro do jogo **não foi conferido**, só que o jogo roda e a rotina é executada.
- O simulador ganhou temporizador, interrupção por linha, fim de transferência e o atraso de uma instrução do `CLI`. Sem isso, cerca de 50 jogos ficavam pretos.
- Código no banco 0 depois das letras; RAM `$3474` a `$34B4`; a rotina é montada em `$3000`, por cima dos favoritos, só quando o jogo já vai abrir. Livre: 1913 bytes no banco 0, 966 no 1, 832 no 2 e 101 no 3.

## Trapaças e save state: estudo de 25/12/2026 (só simulador, nada no menu ainda)
- Acervo libretro: 322 arquivos, 246 com códigos; quase todos (908 de 1060) no formato `1fXXXX:VV`, que é um valor na RAM do console, a repor o tempo todo.
- Jeito testado (`trapacas/estudo.py`, precisa da pasta `cht/` com os arquivos do acervo): ao gravar o jogo na área de jogos, pôr uma rotina curta num espaço vazio do banco 0 e desviar para ela a interrupção de vídeo (`$FFF8`). O arquivo do cartão não muda.
- 165 jogos do usuário com código, casados pelo nome, até 3 códigos cada: 106 rodaram com os códigos na RAM; 15 rodaram, mas o jogo reescreve parte dos valores; 25 estavam com tela preta na hora da foto também sem trapaça (inconclusivo); 15 sem espaço vazio; 3 fora do padrão; 1 ficou preto só com trapaça (Sinistron U). Não foi conferido se o efeito no jogo é o descrito.
- **Suposto**: funciona no console. Espaço vazio pode estar em uso por algum jogo; a versão do arquivo tem de ser a exata.
- Save state: a conclusão daqui (sem jeito geral) foi **revista** em 25/12/2026; ver "Save state: segundo estudo".

## Simulador (`simulador/`)
- `sim.c`: processador, vídeo básico, flash e microSD do v1. `cartao.py`: cartão FAT32 falso.
- O menu oficial v4 liga, lista o cartão e abre jogos nele; as telas batem com as fotos do usuário.
- Limites: o tempo é aproximado; imita sprites só de forma simples; não imita som nem defeitos elétricos.
- `comparar.py`: abre cada jogo pelo menu oficial e pelo nosso programa e compara a flash. `falhas.py`: falhas forçadas. A flash simulada fica pronta na hora: não prova os tempos reais de apagar e gravar.

## Teste de save state 1 (25/12/2026) - so simulador
- Motor em `estado/motor.s`, gravado no comeco do bloco 4 (banco $40) junto com o jogo; o vetor do quadro passa por um desvio no espaco vazio do banco 0.
- Pilha: no R-Type o ponteiro chega a $2A (sobram uns 42 bytes). A primeira versao do motor usava pilha demais e confundia guardar com voltar. Agora os 512 primeiros bytes da RAM vao para um setor de rascunho antes de qualquer uso, e voltam no fim.
- `SALVO.DAT`: 352 setores seguidos. 0 marca, 1 rascunho, copias em 2 e 162 (cabecalho, 16 RAM, 128 VRAM, 2 cores). O cabecalho e o ultimo a ser gravado: energia cortada durante a gravacao mantem a copia anterior.
- Registradores de video do R-Type: 9 a 15 e 19 fixos; 5 a 8 deduzidos por um byte da RAM que diz o modo do jogo (97,6% a 99,9% das amostras). Alguns poucos momentos podem voltar com um quadro diferente.
- Arquivo ausente, partido, curto ou com marca errada, ou cartao que recusa gravar: o jogo segue e nada e guardado. No simulador nao ha aviso nesse caso.
- O conserto automatico procura o programa pelo nome: um teste ao lado do menu precisa de nome proprio, senao vira o menu.
- Suposto, a confirmar no console: gravacao no cartao com o jogo parado, tempo, som ao voltar e controle de 6 botoes.

## Teste de save state 2 (25/12/2026)
- O teste 1 falhou no console. O Mac pode partir um arquivo novo mesmo com o cartao quase vazio, porque aproveita os buracos deixados pelos apagados. Pedir espaco inteiro ao sistema (F_PREALLOCATE) tambem nao garante. **Nenhum arquivo nosso pode exigir estar inteiro.** Suposto que foi isso no cartao do usuario: sem senha de administrador nao da para ver.
- Agora o menu grava em $4800 a lista dos blocos do SALVO.DAT (4 bytes cada, ate 44; blocos de 4 KB ou mais) e o motor a consulta a cada setor.
- "Sem save state N": 0 ESTADO.DAT nao achado; 1 nao leu; 2 marca errada; 3 outro jogo; 4 jogo diferente do conhecido; 5 SALVO.DAT ausente ou com outro tamanho; 6 blocos pequenos demais; 7 corrente do arquivo quebrada.
- `python3 simulador/cadeia.py <imagem>` mostra em que blocos cada arquivo ficou.

**Confirmado no console (25/12/2026), com o R-Type (J):** guardar no cartao com o jogo parado, voltar, voltar depois de desligar, e o controle de 6 botoes. O usuario respondeu "todos os testes ok" a uma lista que incluia imagem, controles e som. A causa da falha do teste 1 (arquivo partido) fica reforcada: so isso e o aviso mudaram no teste 2.

## Save state no menu, v0.16 (so simulador)
- `ESTADOS.DAT`: lista como a do TRAPACAS.DAT e 7 setores por jogo (ficha e rotina com as regras de video). `SALVOS.DAT`: 384 vagas de 384 setores; vaga fixa por jogo em `estado/vagas.json`. O ponto leva o codigo do nome do jogo: de outro jogo, nao volta.
- A rotina vai em $4000 (banco $40; $70 nos jogos de 384 KB), regras em $4A00, tabela de blocos em $4C00.
- Pilha: a rotina gasta 20 bytes. So comeca se couber; senao tenta no quadro seguinte. Sem isso, o Puzzle Boy travava as vezes. O teste 2 (aprovado) ainda nao tinha essa trava.
- 358 jogos conhecidos de ate 512 KB: 263 aprovados; 35 sem espaco para o desvio, 28 nao rodam no simulador, 9 com poucos avisos de quadro, 5 com a interrupcao fora do banco 0, 18 reprovados. Populous usa memoria propria no bloco 4. Victory Run ja sai errado no simulador.
- Suposto: jogos de corrida e outros que mudam a imagem no meio da tela podem mostrar diferenca no console por causa do tempo do desvio (uns 150 ciclos por interrupcao).

## Save state, v0.17 (so simulador)
- Temporizador ($0C00/$0C01, aviso em $1403): corre durante a gravacao e deixa aviso pendente. Se o jogo foi interrompido dentro da rotina de musica, ela era chamada de novo por cima dela mesma e o jogo travava. Ao sair, a rotina recomeca o temporizador e apaga o aviso.
- `SALVOS2.DAT`: vagas 384 a 511. Ficha do ESTADOS.DAT, bytes 20-23: codigo do nome do dono da vaga, que e o gravado no ponto.
- Fora da tabela: Bikkuriman World (modificados): desliga a area de controles em parte das interrupcoes e a leitura dos botoes escreve num endereco do jogo. System Card e programas de demonstracao tambem ficam fora.

**v0.16 e v0.17 aprovadas no console pelo usuario em 26/12/2026.**

## Menu dentro do jogo e volta ao lugar, v0.18 (so simulador)
- Rotina em `estado/motor.s`, $4E00 a $55FF do mesmo banco do save state; $4C00 a $4DFF e a tabela de blocos da vaga. O `ESTADOS.DAT` passou a 11 setores por jogo e marca "PCE-PLUS ESTADO2".
- Usa na VRAM $0000-$07FF e $1000-$15FF; antes, guarda-os em 14 setores livres da vaga (a partir do 310). Nao mexe nos tempos horizontais nem em $0400 (nao se leem); mapa de 64 colunas por causa dos jogos de imagem larga. $402D e $402E: tempos da VRAM e centro da tela de cada jogo, postos por gerar.py.
- **Endereco de escrita da VRAM (MAWR) nao se le.** Jogo interrompido no meio de uma carga continuava no lugar errado e estragava o cenario (Mr. Heli). `acham`: escreve so o byte alto e depois uma palavra que nao existe na VRAM, procura onde caiu e repoe as duas pelo "ou exclusivo" das palavras pares e impares. O endereco e o byte baixo pendente vao no cabecalho do ponto (bytes 15 a 18, "M" no 18). Pontos antigos tem zeros e voltam como antes. Custa duas leituras da VRAM (uns 0,4 s, calculado).
- Sair: ao abrir um jogo com save state, `guamen` copia o proprio PCE-PLUS para os 4 bancos depois da rotina (bloco 4). O menu do jogo confere a copia, leva a parte da RAM para $2200 e chama `volram` (endereco em $E1FC do programa), que confere os blocos, apaga e grava o bloco 3 e liga o programa. Se falhar: "Falha ao gravar: V"; desligar e ligar traz o menu original.
- Com os registradores abertos, os 256 primeiros bytes do banco 0 ficam escondidos; pelo banco $40 com o mapa $33 se leem.
- `VOLT` ($3BB4) = "FAT3" so depois de sair de um jogo: `volpas` sobe pelos ".." desde a pasta do jogo mais recente e reabre as pastas da raiz ate la.
- Suposto, a confirmar no console: tempo para abrir o menu e para sair; som ao continuar (as notas voltam na proxima nota).
- Limite: em telas de carregamento o jogo pode nao dar a vez, e o menu nao abre naquele instante.

## Simulador novo e v0.19 (so simulador)
- `simulador/sim.c` e `estado/sim-estado.c` sao agora o mesmo programa, mais fiel: avisos de video so quando o jogo os pediu; ciclos reais; imagem linha a linha (rolagem e exibicao de cada linha); copias da camada movel com atraso; byte residual nas leituras de $0800 a $17FF. Jogos que "nao rodavam" cairam de 57 para 11.
- **Defeito da v0.16 a v0.18, achado aqui:** o desvio e a leitura do controle gastavam mais de 300 ciclos (uma linha tem 455) em cada interrupcao, tambem nas do meio da tela. Jogos que dividem a tela perdiam a troca (Magical Chase sem o painel, OutRun com a pista errada, Cyber Knight em outra tela). Agora `rapido` ($4000) le so o meio byte dos botoes, uma vez, sem mexer na alternancia dos 6 botoes, e sai se nao for "so SELECT" (uns 90 ciclos ao todo, calculado). Os jogos em que isso nao percebe o SELECT levam `calma`: entrada direta em `quadro`, como antes (`gerar.py` troca o endereco em $4001).
- **Defeito da v0.16 a v0.18, achado aqui:** a espera do fim de quadro nunca acabava se o jogo estivesse com esse aviso desligado naquele instante (Legendary Axe, Knight Rider, Takin' It to the Hoop: parado com o fundo verde depois de guardar; o ponto ficava gravado). `mostra` e `sincro` ligam o aviso antes de esperar; `regs` devolve o valor do jogo.
- Desvio curto, para jogos sem 18 bytes livres: 11 bytes (`48 43 04 48 a9 b 53 04 4c 03 40`), inteiro ou em duas pecas (uma em $1FF0). A saida e montada na pilha por `curtov`. $4006 fica na pilha guardada no ponto: **nunca mudar de lugar**. Com trapacas ligadas, esses jogos abrem sem save state.
- `ESTADOS.DAT`, marca "PCE-PLUS ESTADO3": na ficha, em 32, as pecas do desvio prontas (formato em `estado/dat.py`). O menu so as copia (`PEC`, `trpset`).
- `SALVOS2.DAT` pode crescer: o menu conta as vagas pelo tamanho. Novo: 384 vagas (72 MB), 384 a 767. **No cartao de quem ja usa, so acrescentar no fim, nunca trocar o que existe.**
- `estado/fechar.py` fecha a lista e escreve `estado/aprovados.json` (menu), `estado/compatibilidade.json` (site: CRC32, nome, situacao e explicacao, sem pedaco de jogo) e as duas listas em `saida/`.
- Metal Stoker, ShockMan e Shubibinman 2 param sozinhos com o controle no modo de 6 botoes no simulador, sem a nossa rotina: o defeito e do jogo (a confirmar no console).
- Arquivos com o mesmo nome e outro conteudo: na lista do `ESTADOS.DAT`, o byte 6 diz quantas fichas seguidas ha para o nome. O menu (`estvar`) soma os 8 primeiros KB do arquivo e escolhe; ultima ficha vazia = ha versao conhecida sem save state. Comeco igual e mesma receita: uma ficha para as duas. A busca pelo nome usa so as 55 primeiras letras.

## Idioma (v0.20)
- Programa de 48 KB: bancos 4 (portugues) e 5 (ingles), sempre vistos em $C000 (MPR6), com cada texto e desenho de rodape no mesmo endereco. Trocar de idioma = trocar de banco (`apling`, `troca`). Fonte: `menu/textos.txt`.
- `apling` fica no banco 1: ao ligar, em $A000 ainda esta o banco 2. (Defeito achado no simulador antes da entrega: rodava dados como programa e so travava na volta do jogo.)
- `DADOS.DAT`, parte 36 (ajustes): byte 13 = idioma (0 nunca escolhido, 1 portugues, 2 ingles). Versoes antigas ignoram e gravam 0.
- `TRAPACAS.DAT`: setor 0, bytes 20 e 21 = quantos setores adiante estao as mesmas fichas em ingles. `FICHAS.DAT`: ingles nos 256 bytes de cima de cada setor (textos a partir de 272).
- `motor.s`: $4022 = 2 para ingles, posto pelo menu ao abrir o jogo. A rotina esta quase cheia ($5600).
- Titulos ja guardados no outro idioma ("Inicio", "Favoritos"...) sao trocados na hora de mostrar (`trad`).
- O menu se esconde da lista com 32 ou 48 KB.

## Sons (v0.21)

Confirmado só no simulador.

- Um canal do PSG. O temporizador do console (`$0C00` = 116, um quadro) marca o tempo **sem interrupção**: o aviso é lido em `$1403`, bit 2. `somq` é chamado a cada setor lido do cartão e `somqua` a cada quadro, para o som não parar enquanto o menu lê.
- `somsil` cala o canal, para o temporizador e limpa o aviso pendente (escrita em `$1403`). `somfim` espera o som acabar antes de gravar o jogo na área de jogos.
- `DADOS.DAT`, parte 36 (ajustes), byte 14: 1 = sons desligados; qualquer outro valor = ligados.
- Variáveis: `somn` `$20FF`, `SOMC` `$3BBA`, `SOMT` `$3BBB`, `SOMD` `$3BBC` (1 = desligados), `SOMD0` `$3BBD`.

## Memória limpa ao abrir um jogo (v0.21)

- Há jogos que usam a memória sem limpar antes. Tower of Druaga (duas versões) trava com restos aleatórios e abre com zeros ou `$FF`, também na v0.20 (simulador).
- `parte` copia um trecho para `$2100`, que zera `$2200-$3FFF`, a página zero e o resto da pilha, e entrega o console ao jogo. Sobram 52 bytes do próprio trecho em `$2100-$2139`.
- A volta do jogo ao menu (`volram`) **não** pode limpar: `VOLT` (`$3BB4`) leva o lugar da lista. Por isso usa `partev` e `menuj` sem a limpeza.
- No simulador: `RAMJ` e `RAMS` mexem no conteúdo da memória ao abrir e `SOMLOG` registra as escritas de som (ver `simulador/sim.c`).

## Site (26/12/2026, so Chrome com cartao simulado)
- O navegador grava num arquivo ao lado e troca no fim: gravacao interrompida deixa o arquivo antigo. Depois o site le de volta e compara.
- Vaga do save state: sai do conteudo do jogo (`estado/donos.json` e `vagas.json`), igual para todas as pessoas. Dois arquivos de mesmo nome, mesmo comeco e mesma receita usam uma ficha so: vale a vaga que ja esta no ESTADOS.DAT do cartao (3 casos na colecao do usuario); sem ele, a mais antiga.
- `SALVOS.DAT` e `SALVOS2.DAT`: criados so se nao existem ou se tem 0 bytes.
- `docs/dados/estados.json`: a nossa rotina e, por CRC32, a ficha e as diferencas. Nenhum byte de jogo.
- Capas: raw.githubusercontent.com e, se falhar, cdn.jsdelivr.net. As convertidas ficam guardadas no navegador.

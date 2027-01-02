# PCE-PLUS

Um menu melhor, com capas, save state, trapaças, busca, favoritos, temas e tudo em português, para clones do **Turbo EverDrive v1**, o cartucho de microSD para PC Engine.

O PCE-PLUS é um projeto independente, feito por fã: não é um produto do fabricante do cartucho nem uma versão oficial do sistema dele.

### ➡️ [Abrir o site e instalar pelo navegador](https://ftbraian.github.io/PCE-Plus/)

**In English:** PCE-PLUS is a new menu for Turbo EverDrive v1 clones, with box art, save states, cheats, search and favorites. [Open the site in English](https://ftbraian.github.io/PCE-Plus/en/). The menu itself also has an English option.

**Todos os meus projetos:** [retroscene.com.br/@ftbraian](https://retroscene.com.br/@ftbraian)

![Demonstração do menu](docs/img/leiame/demo.gif)

> [!WARNING]
> **Confira o seu cartucho antes.** O PCE-PLUS foi testado em cartuchos com *OS Version 4, Firm. Version 1, 31.07.2012*, e usuários relatam que funciona em outros dois modelos. Veja [a lista e como conferir o seu](#o-meu-cartucho-serve). Projeto não oficial, sem garantia: faça uma cópia do microSD inteiro antes.

**Funciona pelo microSD, e pode abrir sozinho ao ligar.** O PCE-PLUS fica no cartão e abre como se fosse um jogo. Se você quiser, instale também no cartucho, e ele [abre assim que você liga o console](#abrir-ao-ligar). O menu original não é apagado.

**Este repositório não contém jogos nem o sistema do fabricante.** Você usa os jogos que já estão no seu cartão.

## Índice
- [O que muda](#o-que-muda)
- [O meu cartucho serve?](#o-meu-cartucho-serve)
- [Instalar pelo navegador](#instalar-pelo-navegador)
- [Como usar no console](#como-usar-no-console)
- [Abrir ao ligar](#abrir-ao-ligar)
- [Botões](#botões)
- [Save state](#save-state) · [Trapaças](#trapaças) · [Capas e fichas](#capas-e-fichas)
- [O que fica no cartão](#o-que-fica-no-cartão)
- [Limitações](#limitações)
- [O que já foi testado](#o-que-já-foi-testado)
- [Como funciona](#como-funciona)
- [Créditos e licença](#créditos-e-licença)

## O que muda

| | |
|---|---|
| ![Lista com capa](docs/img/leiame/lista.png) | **Capas dos jogos**<br>A capa do jogo escolhido aparece ao lado da lista, dentro de um cartão de jogo. O nome mais completo fica no rodapé. |
| ![Ficha do jogo](docs/img/leiame/ficha.png) | **Ficha do jogo**<br>Aperte **I** em um jogo: foto da tela, ano, jogadores, gênero, produtora e editora. Dali você joga, liga trapaças e marca favorito. |
| ![Jogo com save state](docs/img/leiame/save-state.png) | **Save state**<br>Guarde o jogo no meio da partida e volte depois, mesmo desligando o console. São 637 versões de jogos aceitas. |
| ![Menu dentro do jogo](docs/img/leiame/menu-do-jogo.png) | **Menu dentro do jogo**<br>**SELECT + lado** para o jogo e mostra: continuar, guardar, voltar ao save state ou sair para a lista. |
| ![Trapaças](docs/img/leiame/trapacas.png) | **Trapaças**<br>Só as feitas para a versão exata do seu jogo. Valem para aquele jogo e são esquecidas ao abrir outro. |
| ![Busca](docs/img/leiame/busca.png) | **Busca em todo o cartão**<br>Segure **SELECT** e escreva parte do nome. Os primeiros resultados aparecem enquanto você escreve. |
| ![Favoritos](docs/img/leiame/favoritos.png) | **Favoritos e recentes**<br>Segure **I** para marcar um jogo, **II** para ver os favoritos e **RUN** para ver os 16 últimos jogos abertos. Cabem 128 favoritos. |
| ![Tema Noite](docs/img/leiame/tema-noite.png) | **Três temas**<br>PCE Plus, claro; Noite, escuro; e Turbo, cinza e laranja. A escolha fica guardada no cartão. |
| ![Menu em inglês](docs/img/leiame/ingles.png) | **Português e inglês**<br>A troca vale para as telas, as fichas, as trapaças e o menu dentro do jogo. |
| ![Como usar](docs/img/leiame/como-usar.png) | **Ajuda na tela**<br>**SELECT** > *Como usar* mostra todos os botões, em seis páginas. |

**E ainda:** sons no menu, que você pode desligar; pastas em cima e jogos em ordem alfabética; e, ao sair de um jogo pelo menu dentro do jogo, a lista volta para o mesmo lugar.

<details>
<summary>Ver o tema Turbo</summary>

![Tema Turbo](docs/img/leiame/tema-turbo.png)

</details>

As imagens foram feitas no simulador do projeto. Os jogos, capas e fotos que aparecem nelas pertencem aos seus donos e servem só para mostrar o menu.

## O meu cartucho serve?

Ligue o console e, no menu original, aperte **I**. Compare o que aparece:

| No menu original | Situação |
|---|---|
| **OS Version 4, Firm. Version 1, 31.07.2012** | ✅ Testado no console |
| Outra versão do v1, ou outro clone | ⚠️ Ninguém testou ainda. Veja [como fazer o teste](https://ftbraian.github.io/PCE-Plus/ajuda/) |
| Turbo EverDrive V2, PRO ou CORE | ❌ Não compatível: são cartuchos diferentes por dentro |

Pela aparência, dá para ter uma pista:

| Cartucho | Situação |
|---|---|
| Placa preta com "TURBO-ED", etiqueta "Turbo EverDrive" | ✅ Testado por nós |
| Placa preta com "TURBO-ED", etiqueta "Turbo 500 in 1" | ✅ Funciona, segundo usuários |
| Placa preta com "TURBO V1.8" ou "TURBO V1.9", capa transparente e "TURBO" dourado | ✅ Funciona, segundo usuários |
| Placa preta com "TURBO-ED", etiqueta "GT" | ⚠️ Ainda sem relato |
| Placa verde com "TURBO-ED v2.5" | ❌ É o V2: não deve funcionar |

A aparência só ajuda a reconhecer. O que vale é a versão mostrada na tela.

Testou em outra versão? [Conte para nós](https://github.com/ftbraian/PCE-Plus/issues), dizendo o que aparece nessa tela e se um jogo abriu.

## Instalar pelo navegador

Você precisa de um computador com leitor de cartão e do Chrome ou do Edge. Um usuário também conseguiu [pelo celular](https://ftbraian.github.io/PCE-Plus/ajuda/#celular): Android, no Chrome, com um adaptador USB.

**Primeira vez?** Siga o **[passo a passo com imagens](https://ftbraian.github.io/PCE-Plus/#instalar)**: ele mostra cada tela e o que fazer se aparecer alguma mensagem.

[![Tela do site com o botão Abrir o microSD em destaque](docs/img/instalar/abrir.png)](https://ftbraian.github.io/PCE-Plus/#instalar)

1. **Copie o microSD inteiro para o computador.** É a sua garantia. Se o computador quiser formatar o cartão, **não aceite**: isso apaga tudo.
2. Abra **[ftbraian.github.io/PCE-Plus](https://ftbraian.github.io/PCE-Plus/)** e clique em **Abrir o microSD**. Escolha o cartão inteiro, não uma pasta dentro dele.
3. Quando o navegador perguntar, permita que o site edite o cartão.
4. Siga os três passos:
   - **Menu:** confirmar que já copiou o cartão e copiar o menu. Também serve para atualizar quando sair uma versão nova ou trocar de versão.
   - **Capas:** preparar capas, fichas, trapaças e save state dos seus jogos. Dá para trocar a capa por outra do acervo ou por uma imagem sua.
   - **Tema:** escolher as cores e ligar ou desligar os sons.
5. Na tela **Pronto**, se quiser que ele [abra ao ligar](#abrir-ao-ligar), copie também o instalador.
6. Ejete o cartão no computador antes de tirar e veja [como usar no console](#como-usar-no-console).

**Já usa o PCE-PLUS?** Os seus favoritos e save states são mantidos ao atualizar.

**Os seus arquivos não saem do computador.** O site lê e grava o cartão no próprio navegador, sem cadastro. Ele só soma 1 a um contador público de instalações, que fica em um serviço gratuito de fora, o [Abacus](https://abacus.jasoncameron.dev/), sem enviar nada do seu cartão.

**Usa outro navegador?** O site junta tudo em um arquivo `.zip`, para você extrair e copiar para o cartão.

<details>
<summary>Só quero o menu, sem usar o site</summary>

1. Baixe o arquivo `.pce` da [versão mais nova](https://github.com/ftbraian/PCE-Plus/releases/latest).
2. Mude o nome dele para `!MENU PCEPLUS.PCE`.
3. Copie para o cartão, **fora das pastas**.

Assim o menu abre os jogos, mas fica sem capas, fichas, trapaças e save state, e não guarda favoritos nem o tema. Para ter tudo isso, use o site.

</details>

**Para deixar de usar**, ligue o console e siga pelo menu original. Se quiser, apague `!MENU PCEPLUS.PCE` do cartão. A pasta `PCEPLUS` guarda os seus favoritos e save states: só apague se não precisar mais deles.

## Como usar no console

Sem instalar no cartucho, é assim:

1. **Ligue o console.** Aparece o menu original do cartucho, como sempre.
2. **Escolha `!MENU PCEPLUS`**, logo depois das pastas, e aperte **RUN**.
3. **Pronto.** Daí em diante, você escolhe e abre os jogos pelo PCE-PLUS.

> [!IMPORTANT]
> **Sem instalar, é preciso fazer isso toda vez que ligar o console.** O menu original fica em uma memória interna e abre primeiro. Para o PCE-PLUS abrir sozinho, veja [Abrir ao ligar](#abrir-ao-ligar).

## Abrir ao ligar

É opcional. O site copia o `!INSTALAR.PCE` para o cartão, e você instala pelo console. Depois disso, o PCE-PLUS abre assim que você liga.

> [!NOTE]
> **Já foi instalado em vários cartuchos e funcionou bem.** Serve para os que mostram *OS Version 4, Firm. Version 1, 31.07.2012*. O PCE-PLUS vai para uma área livre da memória do cartucho, e o menu original continua lá. Antes de gravar, o instalador confere o cartucho; se for diferente, avisa e não grava nada. Só não desligue o console até aparecer **PRONTO**.

1. **Teste a saída de segurança.** Com o console desligado, segure **I + II** e ligue. Tem de abrir um menu com faixas verdes. **Não abriu? Não instale.**
2. Desligue e ligue de novo. No menu original, abra o **!INSTALAR**. Só continue se as três primeiras linhas mostrarem **CERTO**.
3. Segure **I** por 3 segundos e espere **PRONTO**. Não desligue enquanto ele grava ou confere.
4. Solte e segure **I** de novo por 3 segundos. "Abrir ao ligar" muda para **SIM**.
5. Desligue e ligue o console.

O passo a passo com imagens está [no site](https://ftbraian.github.io/PCE-Plus/#abrir-ao-ligar).

| Ao ligar o console | O que abre |
|---|---|
| sem apertar nada | PCE-PLUS |
| segurando **II** | menu original |
| segurando **I + II** | menu de fábrica, com faixas verdes |

**Para desfazer**, abra o **!INSTALAR** e segure **II** por 3 segundos. **Saiu uma versão nova?** O cartucho não se atualiza sozinho: veja [como atualizar](https://ftbraian.github.io/PCE-Plus/#atualizar).

## Botões

**Na lista de jogos**

| Botão | Toque | Segurando |
|---|---|---|
| Cima / baixo | escolhe | rola rápido |
| Esquerda / direita | muda a página | |
| **I** | abre a pasta ou a ficha do jogo; na ficha, joga | marca ou tira dos favoritos |
| **II** | volta | mostra os favoritos |
| **SELECT** | menu: tema, idioma, sons, ajuda | busca em todo o cartão |
| **RUN** | abre o último jogo; na ficha, joga | mostra os jogos recentes |

**Durante o jogo**, nos que aceitam save state

| Botões | O que fazem |
|---|---|
| **SELECT + cima** | guarda o save state |
| **SELECT + baixo** | volta ao save state |
| **SELECT + lado** | abre o menu dentro do jogo |

**Na busca:** **I** escreve, **II** apaga (ou sai, se não houver letras) e **RUN** mostra a lista.

## Save state

- **Um ponto por jogo.** Guardar de novo troca o anterior.
- A ficha do jogo diz se ele aceita: *não tem*, *sim, vazio* ou *guardado*.
- A tela fica **verde** ao guardar. **Vermelha** quer dizer que não deu: tente em outro momento do jogo.
- São **637 versões de jogos**, de até 768 KB, incluindo traduções e versões modificadas. Cada uma passou por testes no simulador antes de entrar na lista.
- O jogo é reconhecido pelo conteúdo do arquivo. Mudar o nome não atrapalha.

Alguns jogos ficaram de fora porque não voltaram certo no teste. Os maiores, de 1 MB ou mais, ocupam no cartucho o lugar de que o recurso precisa.

Quem vem de uma versão anterior à v1.02 precisa **preparar os jogos de novo** no site, para os 46 jogos novos aceitarem save state. As capas, os favoritos e os save states continuam.

## Trapaças

Na ficha do jogo, vá até **Trapaças** e aperte **I**. Na lista, **I** liga ou desliga e **RUN** joga.

- Só aparecem as feitas para a **versão exata** do jogo. Uma trapaça de outra versão pode travá-lo.
- São esquecidas ao abrir outro jogo.
- Em alguns jogos não há espaço para trapaças e save state juntos. Nesses, aparece *Sem save state* ao abrir com trapaças.

## Capas e fichas

O site procura as capas e as fotos pelo nome do arquivo e prepara as imagens para as cores do console. Se uma capa não aparecer ou vier errada, clique no jogo, no passo **2. Capas**, e escolha outra.

Quando não há dados da versão exata, a ficha usa os do jogo de mesmo nome. Por isso, o ano ou a editora podem ser de outra região.

## O que fica no cartão

| Arquivo | O que guarda |
|---|---|
| `!MENU PCEPLUS.PCE` | o menu, fora das pastas |
| `!INSTALAR.PCE` | o instalador, se você escolheu copiar |
| `PCEPLUS/CAPAS.DAT`, `FICHAS.DAT` e `FOTOS.DAT` | capas, dados e fotos dos jogos |
| `PCEPLUS/TRAPACAS.DAT` | trapaças |
| `PCEPLUS/ESTADOS.DAT` | quais jogos aceitam save state |
| `PCEPLUS/SALVOS.DAT` e `SALVOS2.DAT` | **seus save states** |
| `PCEPLUS/DADOS.DAT` | **seus favoritos**, recentes, tema, idioma e sons |

Os três últimos arquivos são seus: não apague e não troque por outros. O menu só grava neles, nunca nos seus jogos.

## Limitações
- Sem [instalar no cartucho](#abrir-ao-ligar), o menu original sempre aparece primeiro.
- O save state e o menu dentro do jogo só funcionam nas versões da lista. Nas outras, a ficha avisa: *Sem save state e menu no jogo*.
- Nos outros jogos, para trocar de jogo é preciso reiniciar o console e abrir o PCE-PLUS de novo.
- Não serve para jogos de CD.
- O cartão precisa estar no formato FAT32.

Mais dúvidas? Veja as **[perguntas frequentes](https://ftbraian.github.io/PCE-Plus/ajuda/)**, com busca.

## O que já foi testado

| Parte | Simulador | Console |
|---|:---:|:---:|
| Lista, capas, ficha, busca, favoritos e recentes | ✅ | ✅ |
| Trapaças, temas, sons, idiomas e *Como usar* | ✅ | ✅ |
| Menu dentro do jogo | ✅ | ✅ |
| Abrir ao ligar: instalar, atualizar e desfazer | ✅ | ✅ em vários cartuchos |
| Save state | ✅ as 637 versões | ✅ em parte dos jogos |

| Site | Cartão simulado | Cartão de verdade |
|---|:---:|:---:|
| Chrome, gravando direto no cartão, no macOS | ✅ | ✅ |
| Arquivo `.zip`, para os outros navegadores | ✅ no Chrome | ainda não |
| Android, no Chrome, com adaptador USB | ✅ tela de celular no Chrome | ✅ segundo um usuário |
| Windows, Firefox e Safari | ainda não | ainda não |

Console usado: PC Engine branco, o primeiro modelo, com controle de 6 botões.

## Como funciona

O menu original abre o PCE-PLUS como abriria qualquer jogo. A partir daí, o nosso programa lê o cartão, mostra a lista e carrega o jogo escolhido na memória do cartucho. Nos jogos da lista de save state, ele junta ao jogo uma pequena rotina, que guarda e devolve o estado do console. O arquivo do jogo no cartão nunca é alterado.

O que descobrimos do cartucho está em [docs/sistema.md](docs/sistema.md).

| Pasta | Conteúdo |
|---|---|
| `menu/` | o menu, em assembly do HuC6280, e os textos nos dois idiomas |
| `instala/`, `desvio/` | o instalador e o desvio que faz o PCE-PLUS abrir ao ligar |
| `estado/` | a rotina do save state, a lista de jogos provados e os testes de cada um |
| `capas/`, `fichas/`, `trapacas/`, `dados/` | geram os arquivos da pasta `PCEPLUS` |
| `simulador/` | simulador do cartucho e do microSD, em C, e os testes do menu |
| `docs/` | o site, sem servidor nem dependências, e as anotações; `docs/en/` é a versão em inglês, criada por `web/ingles.py` |
| `web/` | gera as tabelas do site e o testa em um navegador |
| `teste-leitura/`, `teste-abrir/` | os primeiros programas de teste |

### Para desenvolver

Feito e testado no macOS, com Python 3.9. O montador é o PCEAS, do projeto [huc](https://github.com/jbrandwood/huc) (pasta `src/mkit/as`).

```
# montar o menu
python3 menu/montar.py CAMINHO/DO/pceas teste-leitura/font8x8_basic.h menu.pce

# compilar o simulador
cc -O2 -o sim simulador/sim.c

# ver o site no computador, em http://localhost:8080
python3 -m http.server 8080 --bind 127.0.0.1 --directory docs
```

A maior parte dos testes usa jogos, que não são distribuídos aqui. O uso de cada um está no início do arquivo.

## Achou um problema?

Use **[Reportar um problema](https://ftbraian.github.io/PCE-Plus/ajuda/#reportar)**: o site mostra o que costuma resolver e monta a mensagem para você. Ou [abra uma *issue*](https://github.com/ftbraian/PCE-Plus/issues) com a versão do PCE-PLUS (**SELECT** > *Sobre*), a versão mostrada no menu original e o que apareceu na tela. Por favor, não anexe jogos nem o sistema do cartucho.

## Créditos e licença
- Criação e testes no console: [ftbraian](https://github.com/ftbraian), que também fez o [MEGA X7 Plus](https://github.com/ftbraian/MegaX7Plus), para Mega Drive. Todos os projetos publicados: [retroscene.com.br/@ftbraian](https://retroscene.com.br/@ftbraian)
- Fichas e trapaças: adaptadas do [libretro-database](https://github.com/libretro/libretro-database), sob a mesma licença, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.pt-br), com filtros e textos traduzidos
- Capas e fotos: acervo [libretro-thumbnails](https://github.com/libretro-thumbnails/NEC_-_PC_Engine_-_TurboGrafx_16)
- Letras do menu: font8x8, de Daniel Hepper, domínio público
- Fontes do site: Dela Gothic One e M PLUS 1, licença SIL OFL 1.1
- Montador: PCEAS, mantido por John Brandwood

Licença [GPL-2.0](LICENSE) para o código deste repositório: você pode usar, mudar e distribuir, desde que publique o código das suas mudanças com a mesma licença. PC Engine, Turbo EverDrive e os nomes, capas e cenas de jogos pertencem aos seus donos. Projeto gratuito, sem ligação com a NEC, a Hudson, a Krikzz ou os fabricantes de clones.

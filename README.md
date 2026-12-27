# PCE-PLUS

Menu melhorado, em português e inglês, para clones do Turbo EverDrive v1 (PC Engine), com um site que copia e atualiza tudo no microSD pelo navegador.

**Site:** https://ftbraian.github.io/PCE-Plus/

Nada é instalado no cartucho: o PCE-PLUS fica no microSD e abre como se fosse um jogo.

## O que ele faz
- Capas ao lado da lista e ficha do jogo, com foto, ano, gênero e jogadores
- Save state em 591 versões de jogos provadas, um ponto por jogo
- Trapaças só da versão exata do jogo
- Menu dentro do jogo, nos jogos com save state
- Busca no cartão inteiro, favoritos e jogos recentes
- Três temas, sons, português e inglês

## Cartuchos compatíveis
Aperte I no menu original e compare:

| Menu original | Situação |
|---|---|
| OS Version 4, Firm. Version 1, 31.07.2012 | Testado em console de verdade |
| Outras versões do v1 e outros clones | Não testado; o site explica como experimentar |
| V2, PRO e CORE | Não compatível: é outro hardware |

## Como instalar
1. Copie o microSD inteiro para o computador.
2. Abra o site no Chrome ou no Edge, no computador, e clique em **Abrir o microSD**.
3. Siga os passos e ejete o cartão.
4. No console, escolha **!MENU PCEPLUS** no menu original e aperte RUN.

O menu original sempre aparece primeiro. É um limite do cartucho: ele fica numa memória interna, que o PCE-PLUS não altera. É preciso abrir o PCE-PLUS toda vez que ligar o console.

## Botões

| Botão | Toque | Segurando |
|---|---|---|
| Cima / baixo | escolhe | rola rápido |
| Esquerda / direita | muda a página | |
| I | abre a ficha; de novo, joga | marca favorito |
| II | volta | mostra favoritos |
| SELECT | menu | busca |
| RUN | abre o último jogo | jogos recentes |

Durante o jogo, com save state: SELECT + cima guarda, SELECT + baixo volta e SELECT + lado abre o menu.

## Limitações
- Save state só em jogos da tabela, de até 512 KB.
- Não há suporte a jogos de CD.
- Trapaças ligadas tiram o save state de alguns jogos com pouco espaço livre.

## O que já foi testado

| Parte | Simulador | Console |
|---|---|---|
| Menu v1.00, em PC Engine branco com controle de 6 botões | sim | sim, como v0.23: só o número da versão mudou |
| Save state nas 591 versões | todas | uma parte delas |
| Site no Chrome, gravando direto no cartão | sim | sim |
| Download em .zip para outros navegadores | só no Chrome | não |

## Para quem programa
O menu está em `menu/`, a rotina do save state em `estado/`, o simulador em `simulador/` e o site em `docs/`, com o gerador das tabelas em `web/`. O que se sabe do cartucho está em `docs/sistema.md`. O montador é o PCEAS, de https://github.com/jbrandwood/huc.

## Créditos e licença
- Criado por ftbraian, com base na experiência do [MegaX7Plus](https://github.com/ftbraian/MegaX7Plus).
- Fichas e trapaças: [libretro-database](https://github.com/libretro/libretro-database), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.pt-br). Capas e fotos: acervo libretro-thumbnails.
- Letras do menu: font8x8, domínio público. Fontes do site: Dela Gothic One e M PLUS 1, licença OFL.
- Código próprio: GPL-2.0.

Projeto de fã, gratuito, sem garantia e sem ligação com os fabricantes do console ou dos cartuchos. Não distribui jogos. Jogos, capas e fotos pertencem aos seus donos.

// Criado por web/ingles.py a partir de docs/site/app.js. Nao mexer aqui.
// Pagina inicial e telas do cartao. Precisa de capa.js, nucleo.js e cartao.js.
(function () {
  'use strict';
  function $(s) { return document.querySelector(s); }
  function $$(s) { return Array.prototype.slice.call(document.querySelectorAll(s)); }
  function mil(n) { return String(n).replace(/\B(?=(\d{3})+$)/g, ','); }
  function jogosN(n) { return mil(n) + (n === 1 ? ' game' : ' games'); }
  var MENU = '!MENU PCEPLUS.PCE', PASTA = 'PCEPLUS/', INSTALA = '!INSTALAR.PCE';

  /* ---- funcoes: a pessoa escolhe e a tela mostra ---- */
  var abas = $$('.escolha [role=tab][data-clipe]');
  function funcao(b, foco) {
    abas.forEach(function (x) { var s = x === b; x.setAttribute('aria-selected', s); x.tabIndex = s ? 0 : -1; });
    $('#fn-tela').setAttribute('aria-labelledby', b.id);
    Tocador.troca($('#fn-tocador'), b.dataset.clipe, { src: 'img/' + b.dataset.reserva, alt: b.dataset.alt });
    if (foco) b.focus();
    var r = $('#fn-tocador').getBoundingClientRect(); if (r.top < 0 || r.top > innerHeight * .6) $('#fn-tocador').scrollIntoView({ block: 'start' });
  }
  abas.forEach(function (b, i) {
    b.onclick = function () { funcao(b); };
    b.onkeydown = function (e) {
      var d = { ArrowDown: 1, ArrowRight: 1, ArrowUp: -1, ArrowLeft: -1 }[e.key]; if (!d) return;
      e.preventDefault(); funcao(abas[(i + d + abas.length) % abas.length], true);
    };
  });

  /* ---- tabelas do site ---- */
  var tab = {}, SEM = {"desliga os controles do console em parte do tempo": "it turns off the console’s controls part of the time", "em algumas telas não guarda": "it can’t save on some screens", "em muitas telas não guarda": "it can’t save on many screens", "jogo com mais de 768 KB (ainda não tem jeito)": "the game is larger than 768 KB (no way to do it yet)", "não abre no simulador, então não dá para provar": "it doesn’t open in the simulator, so it can’t be tested", "não volta certo": "it doesn’t come back correctly", "o jogo não avisa a cada quadro como os outros": "the game doesn’t signal every frame like the others", "pode travar": "it may freeze", "usa memória própria no mesmo lugar da nossa rotina": "it uses the same memory as our routine", "use o controle no modo comum, de 2 botões: o próprio jogo não aceita o modo de 6": "use the controller in the normal 2-button mode: the game itself doesn’t accept 6-button mode"};
  function vazio() { return Nucleo.mudaAjustes(Nucleo.dadosVazio(), 0, true, 2); }   // arquivo novo: menu em ingles
  function tabela(n) {
    if (!tab[n]) { tab[n] = fetch((n === 'versoes' ? 'dados/' : '../dados/') + n + '.json').then(function (r) { if (!r.ok) throw new Error('SITE'); return r.json(); }, function () { throw new Error('SITE'); }); tab[n].catch(function () { delete tab[n]; }); }
    return tab[n];
  }
  var acC, acF;
  async function acervos() { if (!acC) { var a = await tabela('acervo'); acC = new Nucleo.Acervo(a.capas, a.outro); acF = new Nucleo.Acervo(a.fotos, a.outro); } }

  /* ---- guardado neste navegador: contas dos jogos e capas ja convertidas, para nao repetir ---- */
  var gaveta = new Promise(function (ok) { try { var r = indexedDB.open('pceplus', 1); r.onupgradeneeded = function () { r.result.createObjectStore('g'); }; r.onsuccess = function () { ok(r.result); }; r.onerror = r.onblocked = function () { ok(null); }; } catch (e) { ok(null); } });
  function pega(k) { return gaveta.then(function (b) { return b && new Promise(function (ok) { try { var r = b.transaction('g').objectStore('g').get(k); r.onsuccess = function () { ok(r.result); }; r.onerror = function () { ok(null); }; } catch (e) { ok(null); } }); }); }
  function guarda(k, v) { gaveta.then(function (b) { if (b) try { b.transaction('g', 'readwrite').objectStore('g').put(v, k); } catch (e) { /* sem espaco: segue sem guardar */ } }); }

  /* ---- trabalhadores que convertem as imagens ---- */
  var equipe = [], espera = new Map(), vez = 0;
  function pede(o) {
    if (!equipe.length) for (var i = Math.max(2, Math.min(4, (navigator.hardwareConcurrency || 2) - 1)); i--;) {
      var w = new Worker('../site/oficina.js'); w.onmessage = function (e) { var p = espera.get(e.data.id); espera.delete(e.data.id); if (e.data.capa) p[0](e.data.capa); else { var x = new Error(e.data.erro); x.falta = e.data.falta; p[1](x); } };
      w.onerror = function () { espera.forEach(function (p) { p[1](new Error('oficina')); }); espera.clear(); }; equipe.push(w);
    }
    return new Promise(function (ok, nao) { o.id = ++vez; espera.set(o.id, [ok, nao]); equipe[vez % equipe.length].postMessage(o); });
  }
  async function doAcervo(pasta, nome) { var k = 'i1/' + pasta + '/' + nome, c = await pega(k); if (!c || c.length !== TAM) { c = await pede({ pasta: pasta, nome: nome }); guarda(k, c); } return c; }

  /* ---- mensagens ---- */
  function explica(e) {
    var n = e && e.name, m = String(e && e.message || '').replace('jogos demais', 'too many games');
    if (n === 'NotAllowedError' || n === 'SecurityError') return 'The browser did not allow saving. Click again and choose “Edit files” or “Allow”.';
    if (n === 'QuotaExceededError') return 'The card is full. Free up about 200 MB and try again. What was on it is still there.';
    if (n === 'NotFoundError' || n === 'NotReadableError') return 'The card did not respond. Check that it is still inserted and open it again.';
    if (n === 'NoModificationAllowedError' || n === 'InvalidStateError') return 'The card can’t be written to right now. Check the lock on the adapter and whether another program is using the card.';
    if (m === 'SITE') return 'I couldn’t load part of the site. Check your internet connection and try again.';
    if (m.indexOf('CONFERE:') === 0) return 'The file ' + m.slice(8) + ' was written, but didn’t read back the same. The card may be faulty. Try again.';
    return 'Something went wrong (' + (n || 'error') + (m ? ': ' + m : '') + '). Nothing else was changed. Try again.';
  }
  function recado(t, ruim) { var r = $('#recado'); r.textContent = t || ''; r.hidden = !t; r.classList.toggle('ruim', !!ruim); if (t && ruim) r.scrollIntoView({ block: 'nearest' }); }
  var ocupado = false;
  async function trabalha(botao, texto, f) {                                      // um trabalho por vez, com o botao dizendo o que acontece
    if (ocupado) return; ocupado = true; recado(''); var t = botao.textContent, n = false; botao.disabled = true; botao.textContent = texto;
    try { n = await f(function (x) { botao.textContent = x; }); } catch (e) { recado(explica(e), true); console.error(e); }
    ocupado = false; botao.disabled = false; botao.textContent = t; mostraMenu(); return n;
  }
  addEventListener('beforeunload', function (e) { if (ocupado || cartao && !cartao.direto && cartao.saidas.size && !baixou) { e.preventDefault(); e.returnValue = ''; } });

  /* ---- abrir o cartao ---- */
  var cartao = null, versoes = null, menu = null, feito = {}, baixou = false;
  function aviso(t, ruim, seguir) { var a = $('#abrir-aviso'); a.hidden = !t; a.classList.toggle('ruim', !!ruim); $('#abrir-texto').textContent = t || ''; $('#abrir-mesmo').hidden = !seguir; if (t) a.scrollIntoView({ block: 'nearest' }); }
  async function abrir() {
    if (ocupado) return; aviso('');
    if (!Cartao.direto) { if (!('webkitdirectory' in document.createElement('input')) || /Android|iPhone|iPad/.test(navigator.userAgent)) { $('#navegador').hidden = true; return aviso('This browser can’t write to the microSD. On Android, try an up-to-date Chrome. On iPhone, use a computer.', true); } $('#pasta').value = ''; $('#pasta').click(); return; }
    var h; try { h = await window.showDirectoryPicker({ id: 'pceplus', mode: 'readwrite' }); } catch (e) { if (e.name !== 'AbortError') aviso(explica(e), true); return; }
    await comeca(function () { return Cartao.abre(h, function (n) { aviso('Opening the card: ' + jogosN(n) + '...'); }); });
  }
  $('#pasta').onchange = function () { var l = this.files; if (l.length) comeca(function () { return Cartao.daLista(l); }); };
  var esperaSeguir = null;
  async function comeca(f) {
    ocupado = true; aviso('Opening the card...');
    try {
      var c = await f(); versoes = await tabela('versoes'); ocupado = false;
      if (!c.jogos.length && !c.arquivos.has(MENU.toLowerCase())) { esperaSeguir = c; return aviso('I found no games in “' + c.nome + '”. Choose the whole microSD, not a folder inside it.', true, true); }
      await entra(c);
    } catch (e) { ocupado = false; aviso(explica(e), true); console.error(e); }
  }
  $('#abrir-mesmo').onclick = function () { if (esperaSeguir) entra(esperaSeguir).catch(function (e) { aviso(explica(e), true); }); };
  async function entra(c) {
    cartao = c; esperaSeguir = null; feito = {}; baixou = false; lido = false; mexeu = false; trocadas(false); aviso(''); recado('');
    var capas = Nucleo.leCapas(await Cartao.le(c, PASTA + 'CAPAS.DAT')), fotos = Nucleo.leCapas(await Cartao.le(c, PASTA + 'FOTOS.DAT'));
    c.jogos.forEach(function (j) { var k = Nucleo.codigo(j.nome); j.capa = capas.get(k) || null; j.foto = fotos.get(k) || null; });
    await qualMenu(); await qualInstalador(); tinha = inst; var d = await Cartao.le(c, PASTA + 'DADOS.DAT'), a = Nucleo.dadosBom(d) ? Nucleo.ajustes(d) : { tema: 0, sons: true, idioma: 2 };
    $$('input[name=tema]')[a.tema].checked = true; $('#sons').checked = a.sons; $('#ingles').checked = a.idioma === 2;
    $('#copia').checked = false; if (window.comInstalador) $('#ligar-risco').checked = false;
    $('#nome-cartao').textContent = c.nome; $('#total').textContent = jogosN(c.jogos.length); $('#de-novo').hidden = !c.arquivos.has('pceplus/estados.dat'); mostraMenu(); estado('antes'); limite = 60; grade();
    vai('menu'); rota();
  }
  $$('[data-abrir]').forEach(function (b) { b.onclick = function () { abrir(); }; });
  $('#outro').onclick = function (e) { e.preventDefault(); if (ocupado) return; if (location.hash.indexOf('#cartao') === 0) location.hash = ''; setTimeout(abrir, 0); };

  /* ---- telas do cartao, com endereco proprio para o botao Voltar do navegador ---- */
  var telas = ['menu', 'capas', 'tema', 'pronto'];
  function rota() {
    var n = telas.indexOf(location.hash.replace('#cartao-', '')), dentro = !!cartao && location.hash.indexOf('#cartao-') === 0 && n >= 0, estava = document.body.classList.contains('no-cartao');
    if (!cartao && location.hash.indexOf('#cartao-') === 0) { history.replaceState(null, '', location.pathname); aviso('Open the microSD to continue.'); }
    document.body.classList.toggle('no-cartao', dentro); $('#inicio').hidden = dentro; $('#cartao').hidden = !dentro;
    if (!dentro) { if (estava) { $$('.volta-pronto').forEach(function (e) { e.hidden = location.hash.length < 2; }); var alvo = location.hash.length > 1 && document.getElementById(location.hash.slice(1)); if (alvo) { alvo.scrollIntoView({ behavior: 'instant' }); setTimeout(function () { alvo.scrollIntoView({ behavior: 'instant' }); }, 250); } else scrollTo(0, 0); } return; }
    $$('.passo').forEach(function (p, i) { p.hidden = i !== n; });
    $$('.passos a').forEach(function (a, i) { if (i === n) a.setAttribute('aria-current', 'step'); else a.removeAttribute('aria-current'); a.classList.toggle('ok', i < 3 && !!feito[telas[i]]); });
    if (n === 3) resumo();
    var h = $$('.passo')[n].querySelectorAll('h1'); for (var i = 0; i < h.length; i++) if (h[i].offsetParent) { h[i].focus({ preventScroll: true }); break; }
    scrollTo(0, 0);
  }
  $$('[data-vai]').forEach(function (b) { b.addEventListener('click', function () { if (!ocupado) { recado(''); vai(b.dataset.vai); } }); });
  $$('.passos a').forEach(function (a) { a.addEventListener('click', function () { if (!ocupado) recado(''); }); });
  function vai(t) { location.hash = '#cartao-' + t; }
  addEventListener('hashchange', rota);

  /* ---- passo 1: menu ---- */
  async function qualMenu() {
    var b = await Cartao.le(cartao, MENU); menu = null; if (!b) return; var c = Nucleo.hex8(Nucleo.crc(b)), v = versoes.versoes.filter(function (x) { return x.crc === c; })[0];
    menu = { v: v ? v.v : versoes.antigas[c] || '', bytes: b };
  }
  var tinha = '';                                                                 // como o instalador estava ao abrir o cartao: quem ja tinha ve o caminho de atualizar
  var inst = '';                                                                  // instalador no cartao: '' nenhum, 'novo' ou 'velho'
  async function qualInstalador() { if (!window.comInstalador) return; var b = await Cartao.le(cartao, INSTALA); inst = !b ? '' : Nucleo.hex8(Nucleo.crc(b)) === versoes.instalador.crc ? 'novo' : 'velho'; }
  async function buscaInstalador() { var i = versoes.instalador, r = await fetch(i.arquivo).catch(function () { throw new Error('SITE'); }), b = new Uint8Array(await r.arrayBuffer()); if (!r.ok || Nucleo.hex8(Nucleo.crc(b)) !== i.crc) throw new Error('SITE'); return b; }
  async function gravaInstalador(b) { await Cartao.escreve(cartao, INSTALA, b); await qualInstalador(); feito.ligar = 'Installer' + (tinha ? ' updated to v' + versoes.instalador.v : ' v' + versoes.instalador.v + (cartao.direto ? ' copied to the card' : ' prepared')); baixou = false; }
  function velho(v) { var p = v.split('.'); return +p[0] === 0 && +p[1] < 19; }                             // ate a v0.18 o arquivo dos save states era outro
  function mostraMenu() {
    if (!cartao) return; var at = versoes.versoes[0], novo = !menu, em = menu && menu.v === at.v, conhece = menu && menu.v, junto = inst === 'velho' && !cartao.sinais.v2;
    $('#qual').textContent = jogosN(cartao.jogos.length) + ', ' + (novo ? 'no PCE-PLUS yet' : conhece ? 'with PCE-PLUS v' + menu.v : 'with a PCE-PLUS I don’t recognize');
    $('#menu-novo').hidden = !novo; $('#menu-tem').hidden = novo;
    if (!novo) {
      $('#menu-titulo').textContent = em && junto ? 'The installer needs an update' : em ? 'The menu is up to date' : conhece ? 'There is a new menu version' : 'I don’t recognize this menu';
      $('#menu-texto').textContent = (em && junto ? 'The menu on the card is already v' + at.v + ', the newest. The installer on the card is old.' : em ? 'The card already has v' + at.v + ', the newest. You can go on to the box art.' : conhece ? 'You have v' + menu.v + '. The newest is v' + at.v + '. What’s new: ' + at.novo : 'The file ' + MENU + ' is different from the ones this site knows. It may be an incomplete copy. You can replace it with v' + at.v + '.') + ' Your favorites and save states stay as they are.';
    }
    if (window.comInstalador) { $('#aviso-inst').hidden = novo || !junto; $('#so-ligar').hidden = !em || junto || !!cartao.sinais.v2; }
    var certo = !novo || $('#copia').checked, g = $('#gravar-menu'), p = $('#passar-menu');
    if (!ocupado) { g.disabled = !certo; g.textContent = novo ? 'Copy the menu to the card' : em ? 'Update the installer' : junto ? 'Update the menu and the installer' : 'Update to v' + at.v; } g.hidden = !!em && !junto;
    p.className = em && !junto ? 'botao' : 'liso'; p.textContent = em && !junto ? 'Continue' : 'Continue without changes'; $('#falta').hidden = !novo || !!certo; $('#aviso-v2').hidden = !cartao.sinais.v2 || !novo;
    var o = $('#outras-lista'); o.textContent = ''; $('#outras').hidden = novo;
    versoes.versoes.forEach(function (v) { if (menu && v.v === menu.v || v === at) return; var b = document.createElement('button'); b.type = 'button'; b.className = 'leve'; b.textContent = 'Change to v' + v.v; b.onclick = function () { gravaMenu(v, b); }; o.appendChild(b); });
  }
  async function dadosDoCartao() {                                                // o arquivo dos favoritos: cria so se nao existir
    var d = await Cartao.le(cartao, PASTA + 'DADOS.DAT'); if (d && d.length && !Nucleo.dadosBom(d)) throw new Error('the DADOS.DAT file on the card is not the one the menu uses'); return d && d.length ? d : null;
  }
  // Contador de instalacoes: so soma 1, sem dizer nada do cartao nem da pessoa. Conta cada vez que o menu e gravado, so no site publicado; se falhar, nada muda.
  // ANTES: instalacoes contadas a mao, de antes de o contador existir (26 e 27/12/2026).
  var CONTA = 'contaTeste' in window ? window.contaTeste : location.hostname === 'ftbraian.github.io' ? 'https://abacus.jasoncameron.dev/' : '', CHAVE = 'ftbraian-pce-plus/instalacoes', ANTES = 20, nova = false;
  function pedeConta(que) { return fetch(CONTA + que + '/' + CHAVE, { credentials: 'omit', referrerPolicy: 'no-referrer', cache: 'no-store' }).then(function (r) { return r.ok ? r.json() : null; }); }
  function contaInstalacao() {
    if (!CONTA || !nova) return;
    nova = false; pedeConta('hit').catch(function () { });
  }
  function mostraConta() {
    if (CONTA) pedeConta('get').then(function (j) { if (j) { $('#conta-numero').textContent = (ANTES + Number(j.value)).toLocaleString('en-US'); $('#conta').hidden = false; } }).catch(function () { });
  }
  function gravaMenu(v, botao) {
    var antes = menu;
    return trabalha(botao, 'Copying...', async function () {
      var r = await fetch('../versoes/PCEPLUS-v' + v.v + '.pce').catch(function () { throw new Error('SITE'); }), b = new Uint8Array(await r.arrayBuffer()); if (!r.ok || Nucleo.hex8(Nucleo.crc(b)) !== v.crc) throw new Error('SITE');
      var bi = v === versoes.versoes[0] && inst === 'velho' && !cartao.sinais.v2 ? await buscaInstalador() : null;                 // quem ja usa o instalador atualiza os dois juntos
      if (!await dadosDoCartao()) await Cartao.escreve(cartao, PASTA + 'DADOS.DAT', vazio());
      if (antes) await Cartao.escreve(cartao, PASTA + 'MENU-ANTERIOR.BAK', antes.bytes);
      await Cartao.escreve(cartao, MENU, b); await qualMenu();
      feito.menu = antes ? 'Menu: ' + (antes.v ? 'from v' + antes.v : 'from the previous one') + ' to v' + v.v : 'Menu: PCE-PLUS v' + v.v + (cartao.direto ? ' copied to the card' : ' prepared'); baixou = false; nova = true; if (cartao.direto) contaInstalacao();
      if (bi) await gravaInstalador(bi); return true;
    }).then(function (ok) { if (ok) { recado(cartao.direto ? ((feito.ligar ? 'Menu and installer copied and checked. ' : 'Menu copied and checked. ') + (antes && cartao.arquivos.has('pceplus/estados.dat') ? 'Now, prepare the games.' : 'Now, the box art.')) : 'Menu prepared. You download everything at the end. Now, the box art.'); vai('capas'); } });
  }
  $('#gravar-menu').onclick = function () {
    if (menu && menu.v === versoes.versoes[0].v) return trabalha(this, 'Copying...', async function () { await gravaInstalador(await buscaInstalador()); return true; }).then(function (ok) { if (ok) vaiOferta(); });
    gravaMenu(versoes.versoes[0], this);
  };
  $$('#menu-novo input').forEach(function (i) { i.onchange = mostraMenu; });

  /* ---- passo 2: capas, fichas, trapacas e save state ---- */
  var lido = false, parar = false, mexeu = false, conta = null;
  function estado(e) { $$('[data-estado]').forEach(function (x) { x.hidden = x.dataset.estado.split(' ').indexOf(e) < 0; }); }
  function anda(fase, i, n, t0) {
    $('#barra').max = n; $('#barra').value = i; $('#busca-conta').textContent = fase + ': ' + mil(i) + ' of ' + mil(n);
    var s = (performance.now() - t0) / 1000, r = i > 5 && s > 2 ? s / i * (n - i) : 0; $('#resta').textContent = !r ? '' : r < 50 ? 'Less than 1 minute left' : 'About ' + Math.ceil(r / 60) + ' min';
  }
  async function leJogos() {
    var l = cartao.jogos, t0 = performance.now(), i = 0;
    for (; i < l.length && !parar; i++) {
      var j = l[i]; if (!j.crc) { var f = await Cartao.arquivo(j.item), k = 'j2/' + j.cam + '|' + f.size + '|' + f.lastModified, m = await pega(k); if (!m) { m = Nucleo.mede(new Uint8Array(await f.arrayBuffer())); guarda(k, m); } j.crc = m.crc; j.tam = m.tam; j.soma = m.soma; j.video = m.video; }
      if (i % 5 === 0) anda('Reading the games', i, l.length, t0);
    }
    lido = i === l.length;
  }
  async function busca() {
    if (ocupado) return; ocupado = true; parar = false; recado(''); estado('busca'); $('#parar').disabled = false; $('#parar').textContent = 'Stop'; $('#parar').focus({ preventScroll: true });
    try {
      var nomes = (await tabela('fichas')).nomes; await acervos(); if (!lido) await leJogos();
      if (!lido) { ocupado = false; estado('antes'); recado('You stopped while the games were being read. Nothing was changed on the card. When you come back, it picks up where it stopped.'); return; }
      var fila = new Map();
      cartao.jogos.forEach(function (j) { [['capa', acC, 'Named_Boxarts'], ['foto', acF, 'Named_Snaps']].forEach(function (p) { if (j[p[0]]) return; var n = p[1].doJogo(j, nomes); if (!n) return; var k = p[2] + '/' + n; if (!fila.has(k)) fila.set(k, { pasta: p[2], nome: n, tipo: p[0], l: [] }); fila.get(k).l.push(j); }); });
      var L = Array.from(fila.values()), i = 0, prontas = 0, falhas = 0, seguidas = 0, t0 = performance.now(); anda('Getting the images', 0, L.length, t0);
      await Promise.all(Array.from({ length: 8 }, async function () {
        while (i < L.length && !parar) { var x = L[i++]; try { var c = await doAcervo(x.pasta, x.nome); x.l.forEach(function (j) { j[x.tipo] = c; }); seguidas = 0; } catch (e) { if (!e.falta) { falhas++; if (++seguidas > 12) parar = true; } } prontas++; anda('Getting the images', prontas, L.length, t0); }
      }));
      conta = { falhas: falhas, parou: parar && i < L.length, rede: seguidas > 12, nada: !L.length }; ocupado = false; await fim();
    } catch (e) { ocupado = false; estado(lido ? 'fim' : 'antes'); recado(explica(e), true); console.error(e); }
  }
  var pacote = null;
  async function monta() {
    var J = cartao.jogos, F = await tabela('fichas'), e = Nucleo.estados(J, await tabela('estados'), await Cartao.le(cartao, PASTA + 'ESTADOS.DAT')), t = Nucleo.trapacas(J, await tabela('trapacas')), f = Nucleo.fichas(J, F, function (j) { return acC.doJogo(j, F.nomes); });
    pacote = { e: e, t: t, f: f }; return pacote;
  }
  async function fim() {
    var p = await monta(), c = cartao.jogos.filter(function (j) { return j.capa; }).length;
    $('#capas-fim').textContent = conta.rede ? 'The internet connection failed. What has already arrived is kept: try again in a while, or save it as it is.' : conta.parou ? 'You stopped. What has already arrived is kept and can be saved.' : 'Everything is ready to save. Check the box art below and change any you like.' + (conta.falhas ? ' ' + mil(conta.falhas) + ' images didn’t arrive; you can try again.' : '');
    var n = $('#numeros'); n.textContent = ''; [[c, 'with box art'], [p.f.jogos, 'with details'], [p.t.jogos, 'with cheats'], [p.e.jogos, 'support save states']].forEach(function (x) { var d = document.createElement('div'), b = document.createElement('b'); b.textContent = mil(x[0]); d.appendChild(b); d.appendChild(document.createTextNode(' ' + x[1])); n.appendChild(d); });
    $('#continuar-busca').hidden = !conta.parou && !conta.falhas; $('#aviso-velho').hidden = !(menu && menu.v && velho(menu.v)); estado('fim'); trocadas(false); grade(); if (location.hash === '#cartao-capas') $('#gravar-capas').focus({ preventScroll: true });
  }
  $('#buscar').onclick = $('#continuar-busca').onclick = busca;
  $('#parar').onclick = function () { parar = true; this.disabled = true; this.textContent = 'Stopping...'; };
  function pares(q) { return cartao.jogos.filter(function (j) { return j[q]; }).map(function (j) { return [j.nome, j[q]]; }); }
  $('#gravar-capas').onclick = function () {
    trabalha(this, 'Saving...', async function (diz) {
      var p = await monta(), W = function (n, b) { diz('Saving ' + n + '...'); return Cartao.escreve(cartao, PASTA + n, b); }, pula = menu && menu.v && velho(menu.v);
      await W('FICHAS.DAT', p.f.bytes); await W('TRAPACAS.DAT', p.t.bytes);
      if (!pula && p.e.jogos) { for (var n of ['SALVOS.DAT', 'SALVOS2.DAT']) await Cartao.criaSalvos(cartao, PASTA + n, function (i, t) { diz('Making room for the save states: ' + Math.round(((n === 'SALVOS.DAT' ? 0 : t) + i) / t * 50) + '%'); }); await W('ESTADOS.DAT', p.e.bytes); }
      await W('CAPAS.DAT', Nucleo.juntaCapas(pares('capa'))); await W('FOTOS.DAT', Nucleo.juntaCapas(pares('foto')));
      if (!await dadosDoCartao()) await W('DADOS.DAT', vazio());
      feito.capas = 'Box art in ' + jogosN(pares('capa').length) + ', details in ' + mil(p.f.jogos) + ', cheats in ' + mil(p.t.jogos) + (pula ? '. Save states were left as they were, because the menu is old' : ' and ' + mil(p.e.jogos) + ' support save states'); mexeu = false; baixou = false; return true;
    }).then(function (ok) { if (ok) { recado(cartao.direto ? 'Everything saved and checked. Now, the theme.' : 'Everything prepared. You download it at the end. Now, the theme.'); trocadas(false); vai('tema'); } });
  };
  $('#gravar-trocas').onclick = function () {
    trabalha(this, 'Saving...', async function () { await Cartao.escreve(cartao, PASTA + 'CAPAS.DAT', Nucleo.juntaCapas(pares('capa'))); feito.capas = 'Box art: changed the ones you chose'; mexeu = false; baixou = false; return true; }).then(function (ok) { if (ok) { recado(cartao.direto ? 'Box art saved and checked.' : 'Box art prepared. You download it at the end.'); trocadas(false); } });
  };

  function trocadas(v) { $('#trocadas').hidden = !v; $('#buscar').className = v ? 'leve' : 'botao'; }   // um botao principal por vez

  /* capas: grade e troca */
  var limite = 60, atual = null, nova = null, rodada = 0;
  function pinta(c) { var t = document.createElement('canvas'); t.width = t.height = 80; t.className = 'px'; t.getContext('2d').putImageData(new ImageData(previa(c), 80, 80), 0, 0); return t; }
  function poe(e, c) { e.textContent = ''; if (c) e.appendChild(pinta(c)); else { var s = document.createElement('span'); s.className = 'sem'; s.textContent = 'no box art'; e.appendChild(s); } }
  function semExt(n) { return n.replace(/\.(pce|png)$/i, ''); }
  function simples(t) { return t.normalize('NFKD').replace(/[\u0300-\u036f]/g, '').toLowerCase(); }
  function grade() {
    var g = $('#grade'), q = simples($('#filtro').value.trim()), so = $('#quais').value; g.textContent = '';
    var l = cartao ? cartao.jogos.filter(function (j) { return (!q || simples(j.nome).indexOf(q) >= 0) && (!so || (so === 'sem') === !j.capa); }) : [];
    l.slice(0, limite).forEach(function (j) {
      var li = document.createElement('li'), b = document.createElement('button'), a = document.createElement('span'), s = document.createElement('span'); b.type = 'button'; b.className = 'hucard'; a.className = 'arte'; poe(a, j.capa);
      s.className = 'nome'; s.textContent = semExt(j.nome); b.appendChild(a); b.appendChild(s); b.setAttribute('aria-label', semExt(j.nome) + (j.capa ? '' : ', no box art') + ': change the box art'); b.onclick = function () { abreTroca(j); }; li.appendChild(b); g.appendChild(li);
    });
    $('#nada').hidden = l.length > 0; $('#mais').hidden = l.length <= limite; $('#mais').textContent = 'Show more (' + mil(l.length - limite) + ')';
  }
  $('#filtro').oninput = $('#quais').onchange = function () { limite = 60; grade(); }; $('#mais').onclick = function () { limite += 120; grade(); };
  function escolheCapa(c, b) { nova = c; $$('#troca-lista button').forEach(function (x) { x.setAttribute('aria-pressed', x === b); }); poe($('#troca-agora'), c); $('#usar').disabled = false; $('#troca-aviso').textContent = 'This is how it looks on the console.'; }
  async function abreTroca(j) {
    atual = j; nova = null; $('#troca-nome').textContent = semExt(j.nome); poe($('#troca-agora'), j.capa); $('#usar').disabled = true; $('#troca-aviso').textContent = ''; $('#troca').showModal();
    var p = Nucleo.limpo(j.nome); $('#troca-busca').value = p.slice(0, 2).join(' '); procura(j);
    var t = $('#troca-estado'); t.textContent = ''; if (j.crc) try { var E = await tabela('estados'); if (atual === j) t.textContent = 'Save state: ' + (j.crc in E.jogos ? 'yes.' : E.sem[j.crc] ? 'no, ' + SEM[E.sem[j.crc]] + '.' : 'this game isn’t in our table.'); } catch (e) { /* so informacao */ }
  }
  async function procura() {
    var r = ++rodada, l = $('#troca-lista'), v = $('#troca-vazio'); l.textContent = ''; v.textContent = 'Searching...';
    try { await acervos(); } catch (e) { v.textContent = explica(e); return; } if (r !== rodada) return;
    var q = Nucleo.limpo($('#troca-busca').value), n = acC.nomes.filter(function (x) { var t = ' ' + Nucleo.limpo(x).join(' '); return q.length && q.every(function (w) { return t.indexOf(' ' + w) >= 0; }); }).slice(0, 9);
    v.textContent = n.length ? '' : 'Nothing with that name. Try another word or use an image from your computer.';
    n.forEach(function (x) {
      var b = document.createElement('button'); b.type = 'button'; b.disabled = true; b.title = semExt(x); b.setAttribute('aria-label', semExt(x)); b.setAttribute('aria-pressed', false); b.className = 'vem'; l.appendChild(b);
      doAcervo('Named_Boxarts', x).then(function (c) { b.className = ''; b.disabled = false; b.appendChild(pinta(c)); b.onclick = function () { escolheCapa(c, b); }; }, function () { b.remove(); if (r === rodada && !l.children.length) v.textContent = 'The box art didn’t arrive. Check your internet connection.'; });
    });
  }
  var pausa = 0; $('#troca-busca').oninput = function () { clearTimeout(pausa); pausa = setTimeout(procura, 350); };
  $('#troca-arquivo').onclick = function () { $('#imagem').value = ''; $('#imagem').click(); };
  $('#imagem').onchange = function () { var f = this.files[0], j = atual; if (!f) return; $('#troca-aviso').textContent = 'Converting the image...'; pede({ blob: f }).then(function (c) { if (atual === j) escolheCapa(c, null); }, function () { $('#troca-aviso').textContent = 'I couldn’t open this image. Use JPG, PNG or WEBP.'; }); };
  $('#usar').onclick = function () { var k = Nucleo.codigo(atual.nome); cartao.jogos.forEach(function (j) { if (Nucleo.codigo(j.nome) === k) j.capa = nova; }); mexeu = true; $('#troca').close(); trocadas(!!$('[data-estado=fim]').hidden); recado('Box art changed. It still has to be saved to the card.'); grade(); };
  $('#cancelar').onclick = function () { $('#troca').close(); };

  /* ---- passo 3 e fim ---- */
  $('#gravar-tema').onclick = function () {
    trabalha(this, 'Saving...', async function () {
      var t = $$('input[name=tema]').findIndex(function (i) { return i.checked; }), s = $('#sons').checked, g = $('#ingles').checked, d = await dadosDoCartao() || vazio(), a = Nucleo.ajustes(d);
      if (a.tema !== t || a.sons !== s || (a.idioma === 2) !== g || !cartao.arquivos.has((PASTA + 'DADOS.DAT').toLowerCase())) await Cartao.escreve(cartao, PASTA + 'DADOS.DAT', Nucleo.mudaAjustes(d, t, s, g ? 2 : 1));
      feito.tema = 'Theme: ' + $('input[name=tema]:checked').value + ', sounds ' + (s ? 'on' : 'off') + ', menu in ' + (g ? 'English' : 'Portuguese'); baixou = false; return true;
    }).then(function (ok) { if (ok) vai('pronto'); });
  };
  /* ---- abrir ao ligar: so copia o instalador para o cartao; quem grava no cartucho e a pessoa, no console ---- */
  function vaiOferta() { vai('pronto'); rota(); setTimeout(function () { $('#oferta').scrollIntoView(); $('#oferta-titulo').focus({ preventScroll: true }); }, 60); }
  function mostraLigar() {                                                         // a caixa do abrir ao ligar, antes de concluir
    var em = menu && menu.v === versoes.versoes[0].v, v2 = !!cartao.sinais.v2, mostra = em && !v2, tem = inst === 'novo', copiou = tem && !!feito.ligar, emdia = tem && !copiou, zip = !cartao.direto, b = zip && cartao.saidas.size > 0;
    var marcou = $('#ligar-risco').checked || !!tinha, atualizou = copiou && !!tinha, decide = mostra && !tem, passos = mostra && copiou, P = '#', Q = tinha ? 'atualizar' : 'ligar-passos';
    $('#oferta').hidden = !mostra; $('#oferta-escolha').hidden = tem || !!tinha; $('#ligar-nao').hidden = tem || !!tinha; $('#gravar-ligar').hidden = tem; $('#ligar-falta').hidden = tem || marcou;
    $('#oferta-titulo').textContent = atualizou ? b ? 'After copying, update the cartridge' : 'Now update the cartridge' : emdia ? 'The installer on the card is up to date' : tem ? 'The installer is ' + (zip ? 'in the files' : 'on the card') : inst ? 'Update the installer on the card?' : 'Last step: start at power-on';
    $('#oferta-texto').textContent = atualizou ? b ? 'The new installer is included in the files. First, download and copy everything to the card, as explained below. Then follow the instructions on the console.' : 'The PCE-PLUS that opens at power-on is in the cartridge, and doesn’t change by itself. Update it on the console:'
      : emdia ? 'If you have already installed this version in the cartridge, there is nothing left to do.' : tem ? b ? 'First, download the files and copy them to the card, as explained below. Then follow the instructions on the console.' : 'You still have to install it on the console. Open the instructions and keep them in view, or take a photo of them.'
      : inst ? 'It is old. The PCE-PLUS in the cartridge is updated separately, with the new installer.' : 'Install PCE-PLUS in the cartridge, and it opens as soon as you turn the console on. ' + (zip ? 'The installer is included in the files you download' : 'The site copies the installer now') + ', and you install it on the console. It has been installed on several cartridges and worked well.';
    // quem so copiou o instalador nunca pode pular o teste de seguranca (I + II): por isso os dois caminhos sempre aparecem
    $('#nunca').hidden = !atualizou; $('#oferta-atualiza').hidden = !atualizou || b;
    $('#oferta-link').href = P + (emdia ? 'ligar-passos' : Q); $('#oferta-link').textContent = emdia ? 'I haven’t installed it yet: see the steps' : tinha ? 'See the update instructions' : 'See the installation instructions'; $('#oferta-link').className = tem ? 'leve' : ''; $('#oferta-link2').hidden = !emdia;
    document.querySelectorAll('.com-inst').forEach(function (e) { e.hidden = !passos; e.querySelector('a').href = P + Q; });
    if (!ocupado) { $('#gravar-ligar').disabled = !marcou; $('#gravar-ligar').textContent = inst ? 'Update the installer' : zip ? 'Include the installer' : 'Copy the installer'; } $('#ligar-falta').textContent = 'Tick the box above to ' + (zip ? 'include it.' : 'copy it.');
    $('#agora').textContent = decide && !tinha ? 'To use it without installing' : 'Now'; $('#sem-zip').hidden = b || mostra && atualizou; $('#sem-inst').hidden = !!inst; $('#ligue').hidden = passos; $('#sempre').hidden = !!inst;
    var f = $('#ficou'); f.hidden = mostra || v2 || !menu; f.textContent = (inst ? 'The menu on the card isn’t the newest, and the one in the cartridge doesn’t change by itself. To update, go back to ' : 'To have it open at power-on, update the menu first. Go back to '); var a = document.createElement('a'); a.href = '#cartao-menu'; a.textContent = 'step 1'; f.append(a, '.');
    $('#concluir').textContent = decide ? tinha ? 'Finish without updating' : 'Finish without installing' : 'Finish'; $('#concluir').className = decide || b ? 'liso' : 'botao';
    $('#baixar-zip').className = decide ? 'leve' : 'botao'; $('#baixar-zip').textContent = decide ? tinha ? 'Download without the new installer' : 'Download without the installer' : 'Download the files';
  }
  if (window.comInstalador) {
    $('#ligar-risco').onchange = mostraLigar; $('#so-ligar').onclick = vaiOferta;
    $('#gravar-ligar').onclick = function () {
      trabalha(this, 'Copying...', async function () {
        await gravaInstalador(await buscaInstalador()); return true;
      }).then(function (ok) { if (ok) { resumo(); $('#oferta-titulo').focus({ preventScroll: true }); $('#oferta').scrollIntoView({ block: 'nearest' }); } else mostraLigar(); });
    };
  }
  function resumo() {
    var u = $('#resumo'), l = [feito.menu, feito.capas, feito.tema, feito.ligar].filter(Boolean), z = !cartao.direto && cartao.saidas.size > 0; u.textContent = ''; recado('');
    $('#pronto-titulo').textContent = !l.length ? 'Nothing was changed on the card' : z ? 'Now download and copy' : 'Done, the card is up to date';
    (l.length ? l : ['You went through the steps without saving. Go back to any of them whenever you like.']).forEach(function (t) { var li = document.createElement('li'); li.textContent = t; u.appendChild(li); });
    $('#sem-gravar').hidden = !mexeu; $('#com-zip').hidden = !z; $('#sem-zip').hidden = z; $('#sempre').hidden = !!feito.ligar;
    $('#concluir').className = z ? 'liso' : 'botao'; if (window.comInstalador) mostraLigar();
  }
  $('#baixar-zip').onclick = function () {
    trabalha(this, 'Preparing...', async function () {
      var tem = Array.from(cartao.arquivos.keys()).some(function (k) { return k.indexOf('pceplus/') === 0; });   // quem ja tem a pasta recebe os arquivos soltos: trocar a pasta apagaria os save states
      var b = await Cartao.zip(cartao, function (n) { return n.indexOf(PASTA) === 0 ? (tem ? '2 - copy into the PCEPLUS folder/' + n.slice(PASTA.length) : '1 - copy to the card, outside any folder/' + n) : '1 - copy to the card, outside any folder/' + n; });
      var a = document.createElement('a'); a.href = URL.createObjectURL(b); a.download = 'PCE-PLUS for the card.zip'; a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); }, 60000); baixou = true; contaInstalacao(); return true;
    });
  };
  $('#concluir').onclick = function () { location.hash = ''; };
  if (!Cartao.direto) $('#navegador').hidden = false;
  estado('antes'); rota(); mostraConta();
})();

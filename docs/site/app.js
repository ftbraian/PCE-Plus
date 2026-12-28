// Pagina inicial e telas do cartao. Precisa de capa.js, nucleo.js e cartao.js.
(function () {
  'use strict';
  function $(s) { return document.querySelector(s); }
  function $$(s) { return Array.prototype.slice.call(document.querySelectorAll(s)); }
  function mil(n) { return String(n).replace(/\B(?=(\d{3})+$)/g, '.'); }
  function jogosN(n) { return mil(n) + (n === 1 ? ' jogo' : ' jogos'); }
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
  var tab = {};
  function tabela(n) {
    if (!tab[n]) { tab[n] = fetch('dados/' + n + '.json').then(function (r) { if (!r.ok) throw new Error('SITE'); return r.json(); }, function () { throw new Error('SITE'); }); tab[n].catch(function () { delete tab[n]; }); }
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
      var w = new Worker('site/oficina.js'); w.onmessage = function (e) { var p = espera.get(e.data.id); espera.delete(e.data.id); if (e.data.capa) p[0](e.data.capa); else { var x = new Error(e.data.erro); x.falta = e.data.falta; p[1](x); } };
      w.onerror = function () { espera.forEach(function (p) { p[1](new Error('oficina')); }); espera.clear(); }; equipe.push(w);
    }
    return new Promise(function (ok, nao) { o.id = ++vez; espera.set(o.id, [ok, nao]); equipe[vez % equipe.length].postMessage(o); });
  }
  async function doAcervo(pasta, nome) { var k = 'i1/' + pasta + '/' + nome, c = await pega(k); if (!c || c.length !== TAM) { c = await pede({ pasta: pasta, nome: nome }); guarda(k, c); } return c; }

  /* ---- mensagens ---- */
  function explica(e) {
    var n = e && e.name, m = String(e && e.message || '');
    if (n === 'NotAllowedError' || n === 'SecurityError') return 'O navegador não deu permissão para gravar. Clique de novo e escolha “Editar arquivos” ou “Permitir”.';
    if (n === 'QuotaExceededError') return 'O cartão está cheio. Libere uns 200 MB e tente de novo. O que já estava nele continua lá.';
    if (n === 'NotFoundError' || n === 'NotReadableError') return 'O cartão não respondeu. Veja se ele continua encaixado e abra-o de novo.';
    if (n === 'NoModificationAllowedError' || n === 'InvalidStateError') return 'O cartão não aceita gravação agora. Veja a trava do adaptador e se outro programa está usando o cartão.';
    if (m === 'SITE') return 'Não consegui carregar uma parte do site. Confira a internet e tente de novo.';
    if (m.indexOf('CONFERE:') === 0) return 'O arquivo ' + m.slice(8) + ' foi gravado, mas não voltou igual. O cartão pode estar com defeito. Tente de novo.';
    return 'Algo deu errado (' + (n || 'erro') + (m ? ': ' + m : '') + '). Nada mais foi mudado. Tente de novo.';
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
    if (!Cartao.direto) { if (!('webkitdirectory' in document.createElement('input')) || /Android|iPhone|iPad/.test(navigator.userAgent)) { $('#navegador').hidden = true; return aviso('Este navegador não consegue gravar no microSD. No Android, tente o Chrome atualizado. No iPhone, use um computador.', true); } $('#pasta').value = ''; $('#pasta').click(); return; }
    var h; try { h = await window.showDirectoryPicker({ id: 'pceplus', mode: 'readwrite' }); } catch (e) { if (e.name !== 'AbortError') aviso(explica(e), true); return; }
    await comeca(function () { return Cartao.abre(h, function (n) { aviso('Abrindo o cartão: ' + jogosN(n) + '...'); }); });
  }
  $('#pasta').onchange = function () { var l = this.files; if (l.length) comeca(function () { return Cartao.daLista(l); }); };
  var esperaSeguir = null;
  async function comeca(f) {
    ocupado = true; aviso('Abrindo o cartão...');
    try {
      var c = await f(); versoes = await tabela('versoes'); ocupado = false;
      if (!c.jogos.length && !c.arquivos.has(MENU.toLowerCase())) { esperaSeguir = c; return aviso('Não achei nenhum jogo em “' + c.nome + '”. Escolha o microSD inteiro, e não uma pasta dentro dele.', true, true); }
      await entra(c);
    } catch (e) { ocupado = false; aviso(explica(e), true); console.error(e); }
  }
  $('#abrir-mesmo').onclick = function () { if (esperaSeguir) entra(esperaSeguir).catch(function (e) { aviso(explica(e), true); }); };
  async function entra(c) {
    cartao = c; esperaSeguir = null; feito = {}; baixou = false; lido = false; mexeu = false; trocadas(false); aviso(''); recado('');
    var capas = Nucleo.leCapas(await Cartao.le(c, PASTA + 'CAPAS.DAT')), fotos = Nucleo.leCapas(await Cartao.le(c, PASTA + 'FOTOS.DAT'));
    c.jogos.forEach(function (j) { var k = Nucleo.codigo(j.nome); j.capa = capas.get(k) || null; j.foto = fotos.get(k) || null; });
    await qualMenu(); await qualInstalador(); tinha = inst; var d = await Cartao.le(c, PASTA + 'DADOS.DAT'), a = Nucleo.dadosBom(d) ? Nucleo.ajustes(d) : { tema: 0, sons: true };
    $$('input[name=tema]')[a.tema].checked = true; $('#sons').checked = a.sons;
    $('#copia').checked = false; if (window.comInstalador) $('#ligar-risco').checked = false;
    $('#nome-cartao').textContent = c.nome; $('#total').textContent = jogosN(c.jogos.length); mostraMenu(); estado('antes'); limite = 60; grade();
    vai('menu'); rota();
  }
  $$('[data-abrir]').forEach(function (b) { b.onclick = function () { abrir(); }; });
  $('#outro').onclick = function (e) { e.preventDefault(); if (ocupado) return; if (location.hash.indexOf('#cartao') === 0) location.hash = ''; setTimeout(abrir, 0); };

  /* ---- telas do cartao, com endereco proprio para o botao Voltar do navegador ---- */
  var telas = ['menu', 'capas', 'tema', 'pronto'];
  function rota() {
    var n = telas.indexOf(location.hash.replace('#cartao-', '')), dentro = !!cartao && location.hash.indexOf('#cartao-') === 0 && n >= 0, estava = document.body.classList.contains('no-cartao');
    if (!cartao && location.hash.indexOf('#cartao-') === 0) { history.replaceState(null, '', location.pathname); aviso('Abra o microSD para continuar.'); }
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
  async function gravaInstalador(b) { await Cartao.escreve(cartao, INSTALA, b); await qualInstalador(); feito.ligar = 'Instalador' + (tinha ? ' atualizado para a v' + versoes.instalador.v : ' v' + versoes.instalador.v + (cartao.direto ? ' copiado para o cartão' : ' preparado')); baixou = false; }
  function velho(v) { var p = v.split('.'); return +p[0] === 0 && +p[1] < 19; }                             // ate a v0.18 o arquivo dos save states era outro
  function mostraMenu() {
    if (!cartao) return; var at = versoes.versoes[0], novo = !menu, em = menu && menu.v === at.v, conhece = menu && menu.v, junto = inst === 'velho' && !cartao.sinais.v2;
    $('#qual').textContent = jogosN(cartao.jogos.length) + ', ' + (novo ? 'ainda sem o PCE-PLUS' : conhece ? 'com o PCE-PLUS v' + menu.v : 'com um PCE-PLUS que não reconheci');
    $('#menu-novo').hidden = !novo; $('#menu-tem').hidden = novo;
    if (!novo) {
      $('#menu-titulo').textContent = em && junto ? 'Falta atualizar o instalador' : em ? 'O menu está em dia' : conhece ? 'Há uma versão nova do menu' : 'Não reconheci este menu';
      $('#menu-texto').textContent = (em && junto ? 'O menu do cartão já é a v' + at.v + ', a mais nova. O instalador do cartão é antigo.' : em ? 'O cartão já tem a v' + at.v + ', a mais nova. Você pode continuar para as capas.' : conhece ? 'Você tem a v' + menu.v + '. A mais nova é a v' + at.v + '. Novidade: ' + at.novo : 'O arquivo ' + MENU + ' é diferente dos que este site conhece. Pode ser uma cópia incompleta. Dá para trocar pela v' + at.v + '.') + ' Seus favoritos e save states continuam como estão.';
    }
    if (window.comInstalador) { $('#aviso-inst').hidden = novo || !junto; $('#so-ligar').hidden = !em || junto || !!cartao.sinais.v2; }
    var certo = !novo || $('#copia').checked, g = $('#gravar-menu'), p = $('#passar-menu');
    if (!ocupado) { g.disabled = !certo; g.textContent = novo ? 'Copiar o menu para o cartão' : em ? 'Atualizar o instalador' : junto ? 'Atualizar o menu e o instalador' : 'Atualizar para a v' + at.v; } g.hidden = !!em && !junto;
    p.className = em && !junto ? 'botao' : 'liso'; p.textContent = em && !junto ? 'Continuar' : 'Continuar sem mudar'; $('#falta').hidden = !novo || !!certo; $('#aviso-v2').hidden = !cartao.sinais.v2 || !novo;
    var o = $('#outras-lista'); o.textContent = ''; $('#outras').hidden = novo;
    versoes.versoes.forEach(function (v) { if (menu && v.v === menu.v || v === at) return; var b = document.createElement('button'); b.type = 'button'; b.className = 'leve'; b.textContent = 'Trocar para a v' + v.v; b.onclick = function () { gravaMenu(v, b); }; o.appendChild(b); });
  }
  async function dadosDoCartao() {                                                // o arquivo dos favoritos: cria so se nao existir
    var d = await Cartao.le(cartao, PASTA + 'DADOS.DAT'); if (d && d.length && !Nucleo.dadosBom(d)) throw new Error('o arquivo DADOS.DAT do cartão não é o que o menu usa'); return d && d.length ? d : null;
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
    if (CONTA) pedeConta('get').then(function (j) { if (j) { $('#conta-numero').textContent = (ANTES + Number(j.value)).toLocaleString('pt-BR'); $('#conta').hidden = false; } }).catch(function () { });
  }
  function gravaMenu(v, botao) {
    var antes = menu;
    return trabalha(botao, 'Copiando...', async function () {
      var r = await fetch('versoes/PCEPLUS-v' + v.v + '.pce').catch(function () { throw new Error('SITE'); }), b = new Uint8Array(await r.arrayBuffer()); if (!r.ok || Nucleo.hex8(Nucleo.crc(b)) !== v.crc) throw new Error('SITE');
      var bi = v === versoes.versoes[0] && inst === 'velho' && !cartao.sinais.v2 ? await buscaInstalador() : null;                 // quem ja usa o instalador atualiza os dois juntos
      if (!await dadosDoCartao()) await Cartao.escreve(cartao, PASTA + 'DADOS.DAT', Nucleo.dadosVazio());
      if (antes) await Cartao.escreve(cartao, PASTA + 'MENU-ANTERIOR.BAK', antes.bytes);
      await Cartao.escreve(cartao, MENU, b); await qualMenu();
      feito.menu = antes ? 'Menu: ' + (antes.v ? 'da v' + antes.v : 'do anterior') + ' para a v' + v.v : 'Menu: PCE-PLUS v' + v.v + (cartao.direto ? ' copiado para o cartão' : ' preparado'); baixou = false; nova = true; if (cartao.direto) contaInstalacao();
      if (bi) await gravaInstalador(bi); return true;
    }).then(function (ok) { if (ok) { recado(cartao.direto ? (feito.ligar ? 'Menu e instalador copiados e conferidos. Agora, as capas.' : antes && +(antes.v || '0').split('.')[0] >= 1 && cartao.arquivos.has('pceplus/capas.dat') ? 'Menu atualizado e conferido. Suas capas continuam no cartão. Se não pôs jogos novos, continue sem preparar.' : 'Menu copiado e conferido. Agora, as capas.') : 'Menu preparado. Você baixa tudo no fim. Agora, as capas.'); vai('capas'); } });
  }
  $('#gravar-menu').onclick = function () {
    if (menu && menu.v === versoes.versoes[0].v) return trabalha(this, 'Copiando...', async function () { await gravaInstalador(await buscaInstalador()); return true; }).then(function (ok) { if (ok) vaiOferta(); });
    gravaMenu(versoes.versoes[0], this);
  };
  $$('#menu-novo input').forEach(function (i) { i.onchange = mostraMenu; });

  /* ---- passo 2: capas, fichas, trapacas e save state ---- */
  var lido = false, parar = false, mexeu = false, conta = null;
  function estado(e) { $$('[data-estado]').forEach(function (x) { x.hidden = x.dataset.estado.split(' ').indexOf(e) < 0; }); }
  function anda(fase, i, n, t0) {
    $('#barra').max = n; $('#barra').value = i; $('#busca-conta').textContent = fase + ': ' + mil(i) + ' de ' + mil(n);
    var s = (performance.now() - t0) / 1000, r = i > 5 && s > 2 ? s / i * (n - i) : 0; $('#resta').textContent = !r ? '' : r < 50 ? 'Falta menos de 1 minuto' : 'Faltam cerca de ' + Math.ceil(r / 60) + ' min';
  }
  async function leJogos() {
    var l = cartao.jogos, t0 = performance.now(), i = 0;
    for (; i < l.length && !parar; i++) {
      var j = l[i]; if (!j.crc) { var f = await Cartao.arquivo(j.item), k = 'j1/' + j.cam + '|' + f.size + '|' + f.lastModified, m = await pega(k); if (!m) { m = Nucleo.mede(new Uint8Array(await f.arrayBuffer())); guarda(k, m); } j.crc = m.crc; j.tam = m.tam; j.soma = m.soma; }
      if (i % 5 === 0) anda('Lendo os jogos', i, l.length, t0);
    }
    lido = i === l.length;
  }
  async function busca() {
    if (ocupado) return; ocupado = true; parar = false; recado(''); estado('busca'); $('#parar').disabled = false; $('#parar').textContent = 'Parar'; $('#parar').focus({ preventScroll: true });
    try {
      var nomes = (await tabela('fichas')).nomes; await acervos(); if (!lido) await leJogos();
      if (!lido) { ocupado = false; estado('antes'); recado('Você parou durante a leitura dos jogos. Nada foi mudado no cartão. Quando voltar, ela continua de onde parou.'); return; }
      var fila = new Map();
      cartao.jogos.forEach(function (j) { [['capa', acC, 'Named_Boxarts'], ['foto', acF, 'Named_Snaps']].forEach(function (p) { if (j[p[0]]) return; var n = p[1].doJogo(j, nomes); if (!n) return; var k = p[2] + '/' + n; if (!fila.has(k)) fila.set(k, { pasta: p[2], nome: n, tipo: p[0], l: [] }); fila.get(k).l.push(j); }); });
      var L = Array.from(fila.values()), i = 0, prontas = 0, falhas = 0, seguidas = 0, t0 = performance.now(); anda('Buscando as imagens', 0, L.length, t0);
      await Promise.all(Array.from({ length: 8 }, async function () {
        while (i < L.length && !parar) { var x = L[i++]; try { var c = await doAcervo(x.pasta, x.nome); x.l.forEach(function (j) { j[x.tipo] = c; }); seguidas = 0; } catch (e) { if (!e.falta) { falhas++; if (++seguidas > 12) parar = true; } } prontas++; anda('Buscando as imagens', prontas, L.length, t0); }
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
    $('#capas-fim').textContent = conta.rede ? 'A internet falhou. O que já veio está guardado: tente continuar daqui a pouco ou grave assim mesmo.' : conta.parou ? 'Você parou. O que já veio está guardado e pode ser gravado.' : 'Tudo pronto para gravar. Confira as capas abaixo e troque a que quiser.' + (conta.falhas ? ' ' + mil(conta.falhas) + ' imagens não vieram; dá para tentar de novo.' : '');
    var n = $('#numeros'); n.textContent = ''; [[c, 'com capa'], [p.f.jogos, 'com ficha'], [p.t.jogos, 'com trapaças'], [p.e.jogos, 'aceitam save state']].forEach(function (x) { var d = document.createElement('div'), b = document.createElement('b'); b.textContent = mil(x[0]); d.appendChild(b); d.appendChild(document.createTextNode(' ' + x[1])); n.appendChild(d); });
    $('#continuar-busca').hidden = !conta.parou && !conta.falhas; $('#aviso-velho').hidden = !(menu && menu.v && velho(menu.v)); estado('fim'); trocadas(false); grade(); if (location.hash === '#cartao-capas') $('#gravar-capas').focus({ preventScroll: true });
  }
  $('#buscar').onclick = $('#continuar-busca').onclick = busca;
  $('#parar').onclick = function () { parar = true; this.disabled = true; this.textContent = 'Parando...'; };
  function pares(q) { return cartao.jogos.filter(function (j) { return j[q]; }).map(function (j) { return [j.nome, j[q]]; }); }
  $('#gravar-capas').onclick = function () {
    trabalha(this, 'Gravando...', async function (diz) {
      var p = await monta(), W = function (n, b) { diz('Gravando ' + n + '...'); return Cartao.escreve(cartao, PASTA + n, b); }, pula = menu && menu.v && velho(menu.v);
      await W('FICHAS.DAT', p.f.bytes); await W('TRAPACAS.DAT', p.t.bytes);
      if (!pula && p.e.jogos) { for (var n of ['SALVOS.DAT', 'SALVOS2.DAT']) await Cartao.criaSalvos(cartao, PASTA + n, function (i, t) { diz('Reservando lugar para os save states: ' + Math.round(((n === 'SALVOS.DAT' ? 0 : t) + i) / t * 50) + '%'); }); await W('ESTADOS.DAT', p.e.bytes); }
      await W('CAPAS.DAT', Nucleo.juntaCapas(pares('capa'))); await W('FOTOS.DAT', Nucleo.juntaCapas(pares('foto')));
      if (!await dadosDoCartao()) await W('DADOS.DAT', Nucleo.dadosVazio());
      feito.capas = 'Capas em ' + jogosN(pares('capa').length) + ', fichas em ' + mil(p.f.jogos) + ', trapaças em ' + mil(p.t.jogos) + (pula ? '. O save state ficou como estava, porque o menu é antigo' : ' e ' + mil(p.e.jogos) + ' aceitam save state'); mexeu = false; baixou = false; return true;
    }).then(function (ok) { if (ok) { recado(cartao.direto ? 'Tudo gravado e conferido. Agora, o tema.' : 'Tudo preparado. Você baixa no fim. Agora, o tema.'); trocadas(false); vai('tema'); } });
  };
  $('#gravar-trocas').onclick = function () {
    trabalha(this, 'Gravando...', async function () { await Cartao.escreve(cartao, PASTA + 'CAPAS.DAT', Nucleo.juntaCapas(pares('capa'))); feito.capas = 'Capas: trocadas as que você escolheu'; mexeu = false; baixou = false; return true; }).then(function (ok) { if (ok) { recado(cartao.direto ? 'Capas gravadas e conferidas.' : 'Capas preparadas. Você baixa no fim.'); trocadas(false); } });
  };

  function trocadas(v) { $('#trocadas').hidden = !v; $('#buscar').className = v ? 'leve' : 'botao'; }   // um botao principal por vez

  /* capas: grade e troca */
  var limite = 60, atual = null, nova = null, rodada = 0;
  function pinta(c) { var t = document.createElement('canvas'); t.width = t.height = 80; t.className = 'px'; t.getContext('2d').putImageData(new ImageData(previa(c), 80, 80), 0, 0); return t; }
  function poe(e, c) { e.textContent = ''; if (c) e.appendChild(pinta(c)); else { var s = document.createElement('span'); s.className = 'sem'; s.textContent = 'sem capa'; e.appendChild(s); } }
  function semExt(n) { return n.replace(/\.(pce|png)$/i, ''); }
  function simples(t) { return t.normalize('NFKD').replace(/[\u0300-\u036f]/g, '').toLowerCase(); }
  function grade() {
    var g = $('#grade'), q = simples($('#filtro').value.trim()), so = $('#quais').value; g.textContent = '';
    var l = cartao ? cartao.jogos.filter(function (j) { return (!q || simples(j.nome).indexOf(q) >= 0) && (!so || (so === 'sem') === !j.capa); }) : [];
    l.slice(0, limite).forEach(function (j) {
      var li = document.createElement('li'), b = document.createElement('button'), a = document.createElement('span'), s = document.createElement('span'); b.type = 'button'; b.className = 'hucard'; a.className = 'arte'; poe(a, j.capa);
      s.className = 'nome'; s.textContent = semExt(j.nome); b.appendChild(a); b.appendChild(s); b.setAttribute('aria-label', semExt(j.nome) + (j.capa ? '' : ', sem capa') + ': trocar a capa'); b.onclick = function () { abreTroca(j); }; li.appendChild(b); g.appendChild(li);
    });
    $('#nada').hidden = l.length > 0; $('#mais').hidden = l.length <= limite; $('#mais').textContent = 'Mostrar mais (' + mil(l.length - limite) + ')';
  }
  $('#filtro').oninput = $('#quais').onchange = function () { limite = 60; grade(); }; $('#mais').onclick = function () { limite += 120; grade(); };
  function escolheCapa(c, b) { nova = c; $$('#troca-lista button').forEach(function (x) { x.setAttribute('aria-pressed', x === b); }); poe($('#troca-agora'), c); $('#usar').disabled = false; $('#troca-aviso').textContent = 'É assim que ela aparece no console.'; }
  async function abreTroca(j) {
    atual = j; nova = null; $('#troca-nome').textContent = semExt(j.nome); poe($('#troca-agora'), j.capa); $('#usar').disabled = true; $('#troca-aviso').textContent = ''; $('#troca').showModal();
    var p = Nucleo.limpo(j.nome); $('#troca-busca').value = p.slice(0, 2).join(' '); procura(j);
    var t = $('#troca-estado'); t.textContent = ''; if (j.crc) try { var E = await tabela('estados'); if (atual === j) t.textContent = 'Save state: ' + (j.crc in E.jogos ? 'sim.' : E.sem[j.crc] ? 'não, ' + E.sem[j.crc] + '.' : 'este jogo não está na nossa tabela.'); } catch (e) { /* so informacao */ }
  }
  async function procura() {
    var r = ++rodada, l = $('#troca-lista'), v = $('#troca-vazio'); l.textContent = ''; v.textContent = 'Procurando...';
    try { await acervos(); } catch (e) { v.textContent = explica(e); return; } if (r !== rodada) return;
    var q = Nucleo.limpo($('#troca-busca').value), n = acC.nomes.filter(function (x) { var t = ' ' + Nucleo.limpo(x).join(' '); return q.length && q.every(function (w) { return t.indexOf(' ' + w) >= 0; }); }).slice(0, 9);
    v.textContent = n.length ? '' : 'Nada com esse nome. Tente outra palavra ou use uma imagem do computador.';
    n.forEach(function (x) {
      var b = document.createElement('button'); b.type = 'button'; b.disabled = true; b.title = semExt(x); b.setAttribute('aria-label', semExt(x)); b.setAttribute('aria-pressed', false); b.className = 'vem'; l.appendChild(b);
      doAcervo('Named_Boxarts', x).then(function (c) { b.className = ''; b.disabled = false; b.appendChild(pinta(c)); b.onclick = function () { escolheCapa(c, b); }; }, function () { b.remove(); if (r === rodada && !l.children.length) v.textContent = 'As capas não vieram. Confira a internet.'; });
    });
  }
  var pausa = 0; $('#troca-busca').oninput = function () { clearTimeout(pausa); pausa = setTimeout(procura, 350); };
  $('#troca-arquivo').onclick = function () { $('#imagem').value = ''; $('#imagem').click(); };
  $('#imagem').onchange = function () { var f = this.files[0], j = atual; if (!f) return; $('#troca-aviso').textContent = 'Convertendo a imagem...'; pede({ blob: f }).then(function (c) { if (atual === j) escolheCapa(c, null); }, function () { $('#troca-aviso').textContent = 'Não consegui abrir esta imagem. Use JPG, PNG ou WEBP.'; }); };
  $('#usar').onclick = function () { var k = Nucleo.codigo(atual.nome); cartao.jogos.forEach(function (j) { if (Nucleo.codigo(j.nome) === k) j.capa = nova; }); mexeu = true; $('#troca').close(); trocadas(!!$('[data-estado=fim]').hidden); recado('Capa trocada. Falta gravar no cartão.'); grade(); };
  $('#cancelar').onclick = function () { $('#troca').close(); };

  /* ---- passo 3 e fim ---- */
  $('#gravar-tema').onclick = function () {
    trabalha(this, 'Gravando...', async function () {
      var t = $$('input[name=tema]').findIndex(function (i) { return i.checked; }), s = $('#sons').checked, d = await dadosDoCartao() || Nucleo.dadosVazio(), a = Nucleo.ajustes(d);
      if (a.tema !== t || a.sons !== s || !cartao.arquivos.has((PASTA + 'DADOS.DAT').toLowerCase())) await Cartao.escreve(cartao, PASTA + 'DADOS.DAT', Nucleo.mudaAjustes(d, t, s));
      feito.tema = 'Tema: ' + $('input[name=tema]:checked').value + ', com os sons ' + (s ? 'ligados' : 'desligados'); baixou = false; return true;
    }).then(function (ok) { if (ok) vai('pronto'); });
  };
  /* ---- abrir ao ligar: so copia o instalador para o cartao; quem grava no cartucho e a pessoa, no console ---- */
  function vaiOferta() { vai('pronto'); rota(); setTimeout(function () { $('#oferta').scrollIntoView(); $('#oferta-titulo').focus({ preventScroll: true }); }, 60); }
  function mostraLigar() {                                                         // a caixa do abrir ao ligar, antes de concluir
    var em = menu && menu.v === versoes.versoes[0].v, v2 = !!cartao.sinais.v2, mostra = em && !v2, tem = inst === 'novo', copiou = tem && !!feito.ligar, emdia = tem && !copiou, zip = !cartao.direto, b = zip && cartao.saidas.size > 0;
    var marcou = $('#ligar-risco').checked || !!tinha, atualizou = copiou && !!tinha, decide = mostra && !tem, passos = mostra && copiou, P = '#', Q = tinha ? 'atualizar' : 'ligar-passos';
    $('#oferta').hidden = !mostra; $('#oferta-escolha').hidden = tem || !!tinha; $('#ligar-nao').hidden = tem || !!tinha; $('#gravar-ligar').hidden = tem; $('#ligar-falta').hidden = tem || marcou;
    $('#oferta-titulo').textContent = atualizou ? b ? 'Depois de copiar, atualize o cartucho' : 'Falta atualizar o cartucho' : emdia ? 'O instalador do cartão está em dia' : tem ? 'O instalador está ' + (zip ? 'nos arquivos' : 'no cartão') : inst ? 'Atualizar o instalador do cartão?' : 'Último passo: abrir ao ligar';
    $('#oferta-texto').textContent = atualizou ? b ? 'O instalador novo vai junto nos arquivos. Primeiro, baixe e copie tudo para o cartão, como explicado abaixo. Depois, siga as instruções no console.' : 'O PCE-PLUS que abre ao ligar fica no cartucho, e não muda sozinho. Atualize pelo console:'
      : emdia ? 'Se você já instalou esta versão no cartucho, não falta nada.' : tem ? b ? 'Primeiro, baixe os arquivos e copie para o cartão, como explicado abaixo. Depois, siga as instruções no console.' : 'Falta instalar pelo console. Abra as instruções e deixe à vista, ou tire uma foto delas.'
      : inst ? 'Ele é antigo. O PCE-PLUS do cartucho é atualizado à parte, com o instalador novo.' : 'Instale o PCE-PLUS no cartucho, e ele abre assim que você liga o console. ' + (zip ? 'O instalador vai junto nos arquivos que você baixa' : 'O site copia o instalador agora') + ', e você instala pelo console. Esta parte é nova e só foi testada em dois cartuchos.';
    // quem so copiou o instalador nunca pode pular o teste de seguranca (I + II): por isso os dois caminhos sempre aparecem
    $('#nunca').hidden = !atualizou; $('#oferta-atualiza').hidden = !atualizou || b;
    $('#oferta-link').href = P + (emdia ? 'ligar-passos' : Q); $('#oferta-link').textContent = emdia ? 'Ainda não instalei: ver os passos' : tinha ? 'Veja as instruções de atualização' : 'Veja as instruções de instalação'; $('#oferta-link').className = tem ? 'leve' : ''; $('#oferta-link2').hidden = !emdia;
    document.querySelectorAll('.com-inst').forEach(function (e) { e.hidden = !passos; e.querySelector('a').href = P + Q; });
    if (!ocupado) { $('#gravar-ligar').disabled = !marcou; $('#gravar-ligar').textContent = inst ? 'Atualizar o instalador' : zip ? 'Incluir o instalador' : 'Copiar o instalador'; } $('#ligar-falta').textContent = 'Marque a opção acima para ' + (zip ? 'incluir.' : 'copiar.');
    $('#agora').textContent = decide && !tinha ? 'Para usar sem instalar' : 'Agora'; $('#sem-zip').hidden = b || mostra && atualizou; $('#sem-inst').hidden = !!inst; $('#ligue').hidden = passos; $('#sempre').hidden = !!inst;
    var f = $('#ficou'); f.hidden = mostra || v2 || !menu; f.textContent = (inst ? 'O menu do cartão não é o mais novo, e o do cartucho não muda sozinho. Para atualizar, volte ao ' : 'Para ele abrir ao ligar, atualize antes o menu. Volte ao '); var a = document.createElement('a'); a.href = '#cartao-menu'; a.textContent = 'passo 1'; f.append(a, '.');
    $('#concluir').textContent = decide ? tinha ? 'Concluir sem atualizar' : 'Concluir sem instalar' : 'Concluir'; $('#concluir').className = decide || b ? 'liso' : 'botao';
    $('#baixar-zip').className = decide ? 'leve' : 'botao'; $('#baixar-zip').textContent = decide ? tinha ? 'Baixar sem o instalador novo' : 'Baixar sem o instalador' : 'Baixar os arquivos';
  }
  if (window.comInstalador) {
    $('#ligar-risco').onchange = mostraLigar; $('#so-ligar').onclick = vaiOferta;
    $('#gravar-ligar').onclick = function () {
      trabalha(this, 'Copiando...', async function () {
        await gravaInstalador(await buscaInstalador()); return true;
      }).then(function (ok) { if (ok) { resumo(); $('#oferta-titulo').focus({ preventScroll: true }); $('#oferta').scrollIntoView({ block: 'nearest' }); } else mostraLigar(); });
    };
  }
  function resumo() {
    var u = $('#resumo'), l = [feito.menu, feito.capas, feito.tema, feito.ligar].filter(Boolean), z = !cartao.direto && cartao.saidas.size > 0; u.textContent = ''; recado('');
    $('#pronto-titulo').textContent = !l.length ? 'Nada foi mudado no cartão' : z ? 'Falta baixar e copiar' : 'Pronto, o cartão está atualizado';
    (l.length ? l : ['Você passou pelos passos sem gravar. Volte a um deles quando quiser.']).forEach(function (t) { var li = document.createElement('li'); li.textContent = t; u.appendChild(li); });
    $('#sem-gravar').hidden = !mexeu; $('#com-zip').hidden = !z; $('#sem-zip').hidden = z; $('#sempre').hidden = !!feito.ligar;
    $('#concluir').className = z ? 'liso' : 'botao'; if (window.comInstalador) mostraLigar();
  }
  $('#baixar-zip').onclick = function () {
    trabalha(this, 'Preparando...', async function () {
      var tem = Array.from(cartao.arquivos.keys()).some(function (k) { return k.indexOf('pceplus/') === 0; });   // quem ja tem a pasta recebe os arquivos soltos: trocar a pasta apagaria os save states
      var b = await Cartao.zip(cartao, function (n) { return n.indexOf(PASTA) === 0 ? (tem ? '2 - copie para dentro da pasta PCEPLUS/' + n.slice(PASTA.length) : '1 - copie para o cartao, fora das pastas/' + n) : '1 - copie para o cartao, fora das pastas/' + n; });
      var a = document.createElement('a'); a.href = URL.createObjectURL(b); a.download = 'PCE-PLUS para o cartao.zip'; a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); }, 60000); baixou = true; contaInstalacao(); return true;
    });
  };
  $('#concluir').onclick = function () { location.hash = ''; };
  if (!Cartao.direto) $('#navegador').hidden = false;
  estado('antes'); rota(); mostraConta();
})();

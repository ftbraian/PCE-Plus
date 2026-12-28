// Reportar um problema: mostra a solucao conhecida e monta uma mensagem pronta. Nada e enviado daqui: a pessoa copia ou abre no GitHub.
(function () {
  function $(q) { return document.querySelector(q); }
  function $$(q) { return Array.prototype.slice.call(document.querySelectorAll(q)); }
  var caixa = $('#reportar-form'), texto = $('#rp-texto'), msg = $('#rp-msg'), estado = $('#rp-estado'), qual = '';
  function para(e) { return e.dataset.para.split(' ').indexOf(qual) >= 0; }
  function navegador() {
    var u = navigator.userAgent, n = [['Edg/', 'Edge'], ['OPR/', 'Opera'], ['Firefox/', 'Firefox'], ['Chrome/', 'Chrome'], ['Version/', 'Safari']].filter(function (x) { return u.indexOf(x[0]) >= 0; })[0];
    var s = /Android/.test(u) ? 'Android' : /iPhone|iPad/.test(u) ? 'iPhone ou iPad' : /Windows/.test(u) ? 'Windows' : /Mac OS/.test(u) ? 'Mac' : /Linux/.test(u) ? 'Linux' : '';
    return (n ? n[1] + ' ' + parseInt(u.split(n[0])[1], 10) : '') + (n && s ? ', ' : '') + s;
  }
  function titulo() { return 'PCE-PLUS: ' + $('#reportar-' + qual).textContent.trim(); }
  function corpo() {
    var l = [];
    $$('#rp-campos [data-campo]').forEach(function (c) { var v = c.value.trim(); if (!c.closest('[data-para]').hidden && v) l.push(c.dataset.campo + ': ' + v); });
    return l.join('\n') + (l.length ? '\n\n' : '') + (qual === 'ideia' ? 'Ideia ou assunto' : 'O que aconteceu') + ':\n' + texto.value.trim();
  }
  function monta() { if (qual) msg.value = titulo() + '\n\n' + corpo(); estado.textContent = ''; $('#rp-github').href = 'https://github.com/ftbraian/PCE-Plus/issues/new?title=' + encodeURIComponent(qual ? titulo() : '') + '&body=' + encodeURIComponent(qual ? corpo() : ''); }
  function escolhe(p) {
    qual = p; var i = $('#reportar-form input[value="' + p + '"]'); i.checked = true;
    $$('#reportar-form [data-para]').forEach(function (e) { e.hidden = !para(e); });
    $('#rp-solucao').hidden = p === 'ideia'; $('#rp-campos').hidden = p !== 'ideia';
    $('#rp-pede').textContent = p === 'ideia' ? 'Conte a sua ideia ou o assunto' : 'O que aconteceu? O que você fez antes?'; $('#rp-foto').hidden = p === 'ideia'; monta();
  }
  function pronta() { if (texto.value.trim()) return true; estado.textContent = 'Antes, escreva o que aconteceu.'; texto.focus(); return false; }
  $$('#reportar-form input[name=problema]').forEach(function (i) { i.onchange = function () { escolhe(i.value); }; });
  $('#rp-nao').onclick = function () { $('#rp-campos').hidden = false; $('#rp-titulo').focus({ preventScroll: true }); $('#rp-campos').scrollIntoView({ block: 'start' }); };
  $('#rp-campos').addEventListener('input', monta);
  $('#rp-copiar').onclick = async function () {
    if (!pronta()) return; var ok = false;
    try { await navigator.clipboard.writeText(msg.value); ok = true; } catch (e) { msg.focus(); msg.select(); try { ok = document.execCommand('copy'); } catch (f) { ok = false; } }
    estado.textContent = !ok ? 'Não deu para copiar sozinho. Selecione a mensagem acima e copie.' : qual === 'ideia' ? 'Mensagem copiada. Agora, cole no grupo.' : 'Mensagem copiada. Agora, cole no grupo e ponha a foto junto.';
  };
  $('#rp-github').onclick = function (e) { if (!pronta()) e.preventDefault(); };
  $('#rp-navegador').value = navegador();
  function link() { var p = location.hash.replace('#reportar-', ''), i = location.hash.indexOf('#reportar-') === 0 && $('#reportar-form input[value="' + p + '"]'); if (i) { escolhe(p); $('#reportar').scrollIntoView({ behavior: 'instant' }); } else if (location.hash === '#reportar') $('#reportar').scrollIntoView({ behavior: 'instant' }); }
  caixa.hidden = false; caixa.onsubmit = function (e) { e.preventDefault(); }; addEventListener('hashchange', link); link(); if (document.fonts) document.fonts.ready.then(link);
})();

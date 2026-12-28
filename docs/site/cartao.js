/* O cartao: leitura e gravacao. No Chrome e no Edge grava direto; nos outros navegadores, junta tudo num .zip para baixar.
   So cria ou troca os arquivos que o site pede pelo nome; nunca apaga nada. */
var Cartao = (function () {
  'use strict';
  var PULA = /^(\.|system volume information$|\$recycle\.bin$|found\.\d+$)/i, MB3 = 16 * 384 * 512;
  function novo(nome, direto) { return { nome: nome, direto: direto, jogos: [], arquivos: new Map(), sinais: {}, saidas: new Map(), raiz: null }; }
  function anota(c, partes, item) {
    var n = partes[partes.length - 1], cam = partes.join('/').toLowerCase();
    if (partes.some(function (p) { return PULA.test(p); })) return;
    if (partes.length === 1 || partes[0].toLowerCase() === 'pceplus') c.arquivos.set(cam, item);
    if (/^(tbed\/|os\.pce$)/.test(cam)) c.sinais.v2 = true;
    if (/\.pce$/i.test(n) && !/^!(menu pceplus|instalar\.pce$)/i.test(n) && partes[0].toLowerCase() !== 'pceplus' && partes[0].toLowerCase() !== 'tbed') c.jogos.push({ nome: n, pasta: partes.slice(0, -1).join('/'), cam: partes.join('/'), item: item });
  }
  function ordena(c) { c.jogos.sort(function (a, b) { return a.cam < b.cam ? -1 : a.cam > b.cam ? 1 : 0; }); return c; }
  async function abre(h, conta) {
    var c = novo(h.name.replace(/[\\\/]/g, '') || 'microSD', true); c.raiz = h;
    async function anda(d, pre, fundo) {
      for await (var f of d.values()) {
        if (PULA.test(f.name)) continue;
        if (f.kind === 'file') { anota(c, pre.concat(f.name), f); if (conta && c.jogos.length % 50 === 0) conta(c.jogos.length); }
        else { if (!pre.length && f.name.toLowerCase() === 'tbed') c.sinais.v2 = true; if (fundo < 12) await anda(f, pre.concat(f.name), fundo + 1); }
      }
    }
    await anda(h, [], 0); return ordena(c);
  }
  function daLista(l) {
    var c = novo('', false);
    Array.prototype.forEach.call(l, function (f) { var p = (f.webkitRelativePath || f.name).split('/'); if (p.length > 1) c.nome = p.shift(); anota(c, p, f); }); c.nome = c.nome || 'microSD'; return ordena(c);
  }
  function arquivo(item) { return item.getFile ? item.getFile() : Promise.resolve(item); }
  async function le(c, cam) { var s = c.saidas.get(cam); if (s && s.bytes) return s.bytes; var i = c.arquivos.get(cam.toLowerCase()); return i ? new Uint8Array(await (await arquivo(i)).arrayBuffer()) : null; }
  async function tamanho(c, cam) { var i = c.arquivos.get(cam.toLowerCase()); return i ? (await arquivo(i)).size : c.saidas.has(cam) ? c.saidas.get(cam).tam : -1; }
  async function lugar(c, cam) {
    var p = cam.split('/'), d = c.raiz; if (d.requestPermission && await d.queryPermission({ mode: 'readwrite' }) !== 'granted' && await d.requestPermission({ mode: 'readwrite' }) !== 'granted') throw new DOMException('', 'NotAllowedError');
    for (var i = 0; i < p.length - 1; i++) d = await d.getDirectoryHandle(p[i], { create: true });
    return d.getFileHandle(p[p.length - 1], { create: true });
  }
  function igual(a, b) { if (!a || !b || a.length !== b.length) return false; for (var i = 0; i < a.length; i++) if (a[i] !== b[i]) return false; return true; }
  /* grava, le de volta e compara. Devolve false se ja estava igual */
  async function escreve(c, cam, bytes) {
    if (igual(await le(c, cam), bytes)) return false;
    if (!c.direto) { c.saidas.set(cam, { bytes: bytes, tam: bytes.length }); return true; }
    var h = await lugar(c, cam), w = await h.createWritable();                     // o navegador grava ao lado e so troca no fim: se faltar energia, o antigo continua
    try { await w.write(bytes); await w.close(); } catch (e) { await w.abort().catch(function () {}); throw e; }
    c.arquivos.set(cam.toLowerCase(), h); if (!igual(await le(c, cam), bytes)) throw new Error('CONFERE:' + cam); return true;
  }
  function bloco(marca) { var b = new Uint8Array(MB3); for (var o = 0; o < MB3; o += 384 * 512) for (var i = 0; i < 16; i++) b[o + i] = marca.charCodeAt(i); return b; }
  /* arquivo grande dos save states: 384 lugares vazios. So cria (ou refaz um que ficou com 0 bytes, de uma gravacao interrompida); se ja existe, nunca toca */
  async function criaSalvos(c, cam, anda) {
    if (c.saidas.has(cam) || await tamanho(c, cam) > 0) return false; var b = bloco('PCE-PLUS SALVO 1'), n = 24, tam = n * MB3;
    if (!c.direto) { c.saidas.set(cam, { repete: b, vezes: n, tam: tam }); return true; }
    var h = await lugar(c, cam), f = await h.getFile(); if (f.size) { c.arquivos.set(cam.toLowerCase(), h); return false; } var w = await h.createWritable();
    try { for (var i = 0; i < n; i++) { await w.write(b); anda(i + 1, n); } await w.close(); } catch (e) { await w.abort().catch(function () {}); await limpa(c, cam); throw e; }
    f = await h.getFile(); for (var o = 0; o < tam; o += MB3) if (f.size !== tam || !igual(new Uint8Array(await f.slice(o, o + 16).arrayBuffer()), b.subarray(0, 16))) { await limpa(c, cam); throw new Error('CONFERE:' + cam); }
    c.arquivos.set(cam.toLowerCase(), h); return true;
  }
  async function limpa(c, cam) { try { var p = cam.split('/'), d = await c.raiz.getDirectoryHandle(p[0]); await d.removeEntry(p[1]); } catch (e) { /* cartao fora: nada a fazer */ } }   // so o arquivo vazio que acabou de ser criado aqui

  /* .zip com os arquivos preparados, comprimidos pelo navegador */
  async function zip(c, nomeNoZip) {
    var partes = [], central = [], pos = 0, te = new TextEncoder();
    function cab(assina, n, x, extra) { var L = assina === 0x04034b50, b = new Uint8Array((L ? 30 : 46) + n.length), d = new DataView(b.buffer), o = L ? 4 : 6; d.setUint32(0, assina, true); if (!L) d.setUint16(4, 20, true);
      d.setUint16(o, 20, true); d.setUint16(o + 2, 0x800, true); d.setUint16(o + 4, 8, true); d.setUint16(o + 8, 0x5d99, true); d.setUint32(o + 10, x.crc, true); d.setUint32(o + 14, x.comp, true); d.setUint32(o + 18, x.tam, true); d.setUint16(o + 22, n.length, true); if (!L) d.setUint32(42, extra, true); b.set(n, L ? 30 : 46); return b; }
    for (var e of c.saidas) {
      var s = e[1], n = te.encode(nomeNoZip(e[0])), v = s.repete ? s.vezes : 1, b = s.repete || s.bytes, crc = 0, z = new CompressionStream('deflate-raw'), w = z.writable.getWriter(), sai = new Response(z.readable).blob();
      for (var i = 0; i < v; i++) { crc = Nucleo.crc(b, crc); await w.write(b); } await w.close(); var q = await sai, x = { crc: crc, comp: q.size, tam: s.tam }, l = cab(0x04034b50, n, x);
      central.push(cab(0x02014b50, n, x, pos)); partes.push(l, q); pos += l.length + q.size;
    }
    var t = 0; central.forEach(function (b) { t += b.length; }); var f = new Uint8Array(22), d = new DataView(f.buffer); d.setUint32(0, 0x06054b50, true); d.setUint16(8, central.length, true); d.setUint16(10, central.length, true); d.setUint32(12, t, true); d.setUint32(16, pos, true);
    return new Blob(partes.concat(central, [f]), { type: 'application/zip' });
  }
  return { direto: 'showDirectoryPicker' in window, abre: abre, daLista: daLista, arquivo: arquivo, le: le, tamanho: tamanho, escreve: escreve, criaSalvos: criaSalvos, zip: zip };
})();

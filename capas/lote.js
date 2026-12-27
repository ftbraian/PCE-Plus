/* Roda no jsc do macOS. "conv" le pares BMP/saida; "monta" junta tudo no CAPAS.DAT. A lista vem em um arquivo JSON. */
load(arguments[0] + '/capa.js');
const L = JSON.parse(readFile(arguments[2])), bin = f => new Uint8Array(readFile(f, 'binary'));
if (arguments[1] === 'conv') for (const [e, s] of L) {
  const b = bin(e), d = new DataView(b.buffer), o = d.getUint32(10, true), w = d.getInt32(18, true), H = d.getInt32(22, true), h = Math.abs(H), q = d.getUint16(28, true) >> 3, p = new Uint8Array(w * h * 4), l = (w * q + 3) & ~3;
  if (q < 3) throw new Error('BMP de tipo raro: ' + e);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const i = o + (H > 0 ? h - 1 - y : y) * l + x * q, k = (y * w + x) * 4; p[k] = b[i + 2]; p[k + 1] = b[i + 1]; p[k + 2] = b[i]; p[k + 3] = 255; }
  writeFile(s, converte(p, w, h));
} else { const r = monta(L.jogos, L.capas.map(bin)); writeFile(L.saida, r); print(L.jogos.length + ' jogos, ' + L.capas.length + ' capas, ' + r.length + ' bytes'); }

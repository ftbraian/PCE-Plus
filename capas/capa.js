/* Converte uma imagem para capa do PC Engine: 80x80, blocos de 8x8, 8 paletas de 15 cores, 512 cores possiveis.
   Serve ao site e ao gerador (node). Saida: 3584 bytes = 7 setores:
   0..3199 desenho (100 blocos de 32 bytes), 3200..3455 paletas (8x16 palavras), 3456..3555 paleta de cada bloco (0 a 7). */
const LADO = 80, BL = 10, NP = 8, NC = 15, TAM = 3584;
const n7 = v => Math.max(0, Math.min(7, Math.round(v * 7 / 255))), v8 = n => Math.round(n * 255 / 7);

/* media por area; mantem a proporcao quando a imagem nao e quase quadrada */
function reduz(px, w, h) {
  const r = w / h, s = new Float32Array(LADO * LADO * 3);
  let dw = LADO, dh = LADO;
  if (r > 1.1) dh = Math.round(LADO / r); else if (r < 0.9) dw = Math.round(LADO * r);
  const x0 = (LADO - dw) >> 1, y0 = (LADO - dh) >> 1;
  for (let y = 0; y < dh; y++) for (let x = 0; x < dw; x++) {
    const xa = x * w / dw, xb = (x + 1) * w / dw, ya = y * h / dh, yb = (y + 1) * h / dh; let R = 0, G = 0, B = 0, P = 0;
    for (let j = Math.floor(ya); j < Math.min(h, Math.ceil(yb)); j++) {
      const py = Math.min(j + 1, yb) - Math.max(j, ya);
      for (let i = Math.floor(xa); i < Math.min(w, Math.ceil(xb)); i++) {
        const p = py * (Math.min(i + 1, xb) - Math.max(i, xa)), k = (j * w + i) * 4, a = px[k + 3] / 255;
        R += p * px[k] * a; G += p * px[k + 1] * a; B += p * px[k + 2] * a; P += p;
      }
    }
    const d = ((y + y0) * LADO + x + x0) * 3; s[d] = R / P; s[d + 1] = G / P; s[d + 2] = B / P;
  }
  return s;
}
const dist = (r, g, b, c) => { const x = r - c[0], y = g - c[1], z = b - c[2]; return 3 * x * x + 6 * y * y + z * z; };

/* escolhe ate NC cores (ja nas 512 do console) para um conjunto de pontos com peso */
function cores(pts) {
  if (!pts.length) return [[0, 0, 0]];
  let cx = [pts];                                                  // corte pela mediana e depois ajuste
  while (cx.length < NC) {
    let m = -1, q = 0, e = 0;
    cx.forEach((c, i) => { for (let k = 0; k < 3; k++) { let s = 0, s2 = 0; for (const p of c) { s += p[k]; s2 += p[k] * p[k]; }
      const v = (s2 - s * s / c.length) * [3, 6, 1][k]; if (v > m && c.length > 1) { m = v; q = i; e = k; } } });
    if (m <= 1) break;
    const c = cx[q].slice().sort((a, b) => a[e] - b[e]), t = c.length >> 1; cx.splice(q, 1, c.slice(0, t), c.slice(t));
  }
  let ct = cx.map(c => [0, 1, 2].map(k => c.reduce((s, p) => s + p[k], 0) / c.length));
  for (let v = 0; v < 4; v++) {
    const s = ct.map(() => [0, 0, 0, 0]);
    for (const p of pts) { let m = 1e12, q = 0; for (let i = 0; i < ct.length; i++) { const d = dist(p[0], p[1], p[2], ct[i]); if (d < m) { m = d; q = i; } } const t = s[q]; t[0] += p[0]; t[1] += p[1]; t[2] += p[2]; t[3]++; }
    ct = ct.map((c, i) => s[i][3] ? [s[i][0] / s[i][3], s[i][1] / s[i][3], s[i][2] / s[i][3]] : c);
  }
  const u = new Map(); for (const c of ct) { const n = c.map(n7); u.set(n.join(), n.map(v8)); }
  return [...u.values()];
}
function converte(px, w, h) {
  const im = reduz(px, w, h), bl = [];
  for (let b = 0; b < BL * BL; b++) { const p = []; for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) { const k = (((b / BL | 0) * 8 + y) * LADO + (b % BL) * 8 + x) * 3; p.push([im[k], im[k + 1], im[k + 2]]); } bl.push(p); }
  const med = bl.map(p => [0, 1, 2].map(k => p.reduce((s, q) => s + q[k], 0) / 64));
  const ordem = med.map((m, i) => i).sort((a, b) => (3 * med[a][0] + 6 * med[a][1] + med[a][2]) - (3 * med[b][0] + 6 * med[b][1] + med[b][2]));
  let de = []; ordem.forEach((b, i) => { de[b] = Math.floor(i * NP / 100); });
  let pal, melhor = 1e18, fica;
  for (let v = 0; v < 8; v++) {
    pal = []; for (let g = 0; g < NP; g++) pal.push(cores([].concat(...bl.filter((_, b) => de[b] === g))));
    let tot = 0; const er = [];
    de = bl.map((p, b) => { let m = 1e12, q = 0; for (let g = 0; g < NP; g++) { let e = 0; for (const t of p) { let d = 1e12; for (const c of pal[g]) { const x = dist(t[0], t[1], t[2], c); if (x < d) d = x; } e += d; if (e > m) break; } if (e < m) { m = e; q = g; } } tot += m; er[b] = m; return q; });
    if (tot < melhor) { melhor = tot; fica = [pal, de.slice()]; }
    for (let g = 0; g < NP; g++) if (!de.includes(g)) { const p = er.indexOf(Math.max(...er)); de[p] = g; er[p] = 0; }   // paleta sem uso vai para o pior bloco
  }
  [pal, de] = fica;
  const s = new Uint8Array(TAM), f = Float32Array.from(im), dv = new DataView(s.buffer), F = 0.75;
  for (let y = 0; y < LADO; y++) for (let x = 0; x < LADO; x++) {                  // espalha parte do erro para suavizar
    const k = (y * LADO + x) * 3, b = (y >> 3) * BL + (x >> 3), c = pal[de[b]]; let m = 1e12, q = 0;
    for (let i = 0; i < c.length; i++) { const d = dist(f[k], f[k + 1], f[k + 2], c[i]); if (d < m) { m = d; q = i; } }
    for (let i = 0; i < 3; i++) { const e = Math.max(-40, Math.min(40, f[k + i] - c[q][i])) * F / 16;
      if (x < 79) f[k + 3 + i] += e * 7; if (y < 79) { if (x) f[k + 237 + i] += e * 3; f[k + 240 + i] += e * 5; if (x < 79) f[k + 243 + i] += e; } }
    const o = b * 32 + (y & 7) * 2, t = 7 - (x & 7), n = q + 1;                   // cor 0 fica livre: no console ela e o fundo da tela
    s[o] |= (n & 1) << t; s[o + 1] |= (n >> 1 & 1) << t; s[o + 16] |= (n >> 2 & 1) << t; s[o + 17] |= (n >> 3 & 1) << t;
  }
  pal.forEach((c, g) => c.forEach((v, i) => dv.setUint16(3200 + g * 32 + (i + 1) * 2, n7(v[1]) << 6 | n7(v[0]) << 3 | n7(v[2]), true)));
  de.forEach((g, b) => { s[3456 + b] = g; });
  return s;
}
/* de volta para imagem RGBA 80x80: e a previa exata do console */
function previa(s) {
  const dv = new DataView(s.buffer, s.byteOffset), o = new Uint8ClampedArray(LADO * LADO * 4);
  for (let y = 0; y < LADO; y++) for (let x = 0; x < LADO; x++) {
    const b = (y >> 3) * BL + (x >> 3), k = b * 32 + (y & 7) * 2, t = 7 - (x & 7), n = (s[k] >> t & 1) | (s[k + 1] >> t & 1) << 1 | (s[k + 16] >> t & 1) << 2 | (s[k + 17] >> t & 1) << 3;
    const c = dv.getUint16(3200 + s[3456 + b] * 32 + n * 2, true), d = (y * LADO + x) * 4; o[d] = v8(c >> 3 & 7); o[d + 1] = v8(c >> 6 & 7); o[d + 2] = v8(c & 7); o[d + 3] = 255;
  }
  return o;
}
/* nome do jogo como o menu guarda: sem .pce, so ASCII, ate 55 letras, maiusculas */
function chave(nome) {
  nome = nome.normalize('NFC'); let n = ''; for (let i = 0; i < nome.length; i++) { const c = nome.charCodeAt(i); n += c < 127 && c > 31 ? nome[i] : '?'; }
  return n.replace(/\.pce$/i, '').slice(0, 55).replace(/[a-z]/g, c => c.toUpperCase());
}
function crc32(t) { let c = 0xffffffff; for (let i = 0; i < t.length; i++) { c ^= t.charCodeAt(i); for (let k = 0; k < 8; k++) c = c >>> 1 ^ (c & 1 ? 0xedb88320 : 0); } return ~c >>> 0; }
/* CAPAS.DAT: setor 0 = marca (16), jogos (2), setores da lista (2), capas (2); setor 1 = 1o codigo de cada setor da lista (ate 128);
   lista: codigo (4), numero da capa (2), 0 (2), em ordem; depois as capas, 7 setores cada */
function monta(jogos, capas) {
  const m = new Map(); for (const [n, c] of jogos) { const k = crc32(chave(n)); if (!m.has(k)) m.set(k, c); }
  const l = [...m].sort((a, b) => a[0] - b[0]), ns = Math.max(1, Math.ceil(l.length / 64)); if (ns > 128) throw new Error('jogos demais');
  const s = new Uint8Array(512 * (2 + ns) + capas.length * TAM), d = new DataView(s.buffer);
  s.fill(255, 512, 512 * (2 + ns)); for (let i = 0; i < 16; i++) s[i] = 'PCE-PLUS CAPAS 1'.charCodeAt(i);
  d.setUint16(16, l.length, true); d.setUint16(18, ns, true); d.setUint16(20, capas.length, true);
  l.forEach(([k, c], i) => { const o = 1024 + i * 8; d.setUint32(o, k, true); d.setUint16(o + 4, c, true); d.setUint16(o + 6, 0, true); if (i % 64 === 0) d.setUint32(512 + i / 16, k, true); });
  capas.forEach((c, i) => s.set(c, 512 * (2 + ns) + i * TAM)); return s;
}
if (typeof module !== 'undefined') module.exports = { converte, previa, chave, crc32, monta, TAM };

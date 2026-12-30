/* Alat gambar. Semua gambar tersusun dari bentuk SVG sederhana supaya nanti bisa dipakai lagi di aplikasi HP. */
const acak = s => () => { s |= 0; s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const n2 = n => +(+n).toFixed(2);
const P = (d, f, x = '') => `<path d="${d}" fill="${f}" ${x}/>`;
const C = (x, y, r, f, e = '') => `<circle cx="${n2(x)}" cy="${n2(y)}" r="${n2(r)}" fill="${f}" ${e}/>`;
const E = (x, y, a, b, f, e = '') => `<ellipse cx="${n2(x)}" cy="${n2(y)}" rx="${n2(a)}" ry="${n2(b)}" fill="${f}" ${e}/>`;
const R = (x, y, w, h, f, r = 0, e = '') => `<rect x="${n2(x)}" y="${n2(y)}" width="${n2(w)}" height="${n2(h)}" fill="${f}"${r ? ` rx="${n2(r)}"` : ''} ${e}/>`;
const L = (d, s, w = 1, e = '') => `<path d="${d}" fill="none" stroke="${s}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${e}/>`;
const T = (t, i, e = '') => `<g transform="${t}" ${e}>${i}</g>`;
const K = (o, i) => `<g opacity="${o}">${i}</g>`;
const kali = (n, f) => Array.from({ length: n }, (_, i) => f(i)).join('');

/* Gradasi dan pola dikumpulkan di sini, lalu ditulis sekali ke halaman. */
const DEF = new Map();
const simpan = (k, f) => { if (!DEF.has(k)) DEF.set(k, f('z' + DEF.size)); return `url(#${DEF.get(k)[0]})`; };
const gr = (...c) => simpan('v' + c, id => [id, `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1">${c.map((x, i) => `<stop offset="${n2(i / (c.length - 1))}" stop-color="${x}"/>`).join('')}</linearGradient>`]);
const gh = (...c) => simpan('h' + c, id => [id, `<linearGradient id="${id}">${c.map((x, i) => `<stop offset="${n2(i / (c.length - 1))}" stop-color="${x}"/>`).join('')}</linearGradient>`]);
const gd = (...c) => simpan('d' + c, id => [id, `<linearGradient id="${id}" x1="0" y1="0" x2="1" y2="1">${c.map((x, i) => `<stop offset="${n2(i / (c.length - 1))}" stop-color="${x}"/>`).join('')}</linearGradient>`]);
const gl = (c, o = .9) => simpan('r' + c + o, id => [id, `<radialGradient id="${id}"><stop offset="0" stop-color="${c}" stop-opacity="${o}"/><stop offset="1" stop-color="${c}" stop-opacity="0"/></radialGradient>`]);
const pola = (k, w, h, isi, t = '') => simpan('p' + k, id => [id, `<pattern id="${id}" width="${w}" height="${h}" patternUnits="userSpaceOnUse"${t ? ` patternTransform="${t}"` : ''}>${isi}</pattern>`]);

/* ---------- Benda yang dipakai berulang ---------- */
const awan = (x, y, s = 1, f = '#fff', o = .92) => K(o, T(`translate(${x} ${y}) scale(${s})`, P('M-14 5C-19 5-19-3-13-3C-12-9-4-11 0-6C4-11 13-8 12-2C18-3 19 5 13 5Z', f)));
const palem = (x, y, s, a = '#1d5c46', b = '#2f8560', c = '#6d4a30') => T(`translate(${x} ${y}) scale(${s})`, P('M-3 0C-2-20 2-38 11-54L14.5-52C7-36 4-20 4 0Z', c) + ['M12-54C4-66-10-66-20-57C-8-60 3-58 12-52Z', 'M12-54C6-70-6-78-18-76C-6-72 4-64 12-52Z', 'M12-54C14-72 26-80 38-76C26-73 18-64 13-52Z', 'M12-54C24-66 38-64 46-54C34-58 22-57 13-51Z', 'M12-54C22-56 34-48 38-36C30-46 20-50 12-51Z', 'M12-54C2-56-8-48-12-36C-4-46 4-50 12-51Z'].map((d, i) => P(d, i % 2 ? b : a)).join('') + C(10, -50, 2.4, '#7a4b24') + C(14.5, -49, 2.4, '#96602f'));
const cemara = (x, y, h, f, b = '#4a3527') => { let d = ''; for (let i = 0; i < 4; i++) { const t = y - h + i * h * .19, k = t + h * .36, l = h * .34 * (.42 + .2 * i); d += `M${n2(x)} ${n2(t)}L${n2(x + l)} ${n2(k)}H${n2(x - l)}Z`; } return R(x - h * .03, y - h * .12, h * .06, h * .12, b) + P(d, f); };
const bintang5 = (x, y, r, f, q = .45, n = 5, e = '') => { let d = ''; for (let i = 0; i < n * 2; i++) { const a = i * Math.PI / n - Math.PI / 2, k = i % 2 ? r * q : r; d += `${i ? 'L' : 'M'}${n2(x + Math.cos(a) * k)} ${n2(y + Math.sin(a) * k)}`; } return P(d + 'Z', f, e); };
const kilau = (x, y, r, f, e = '') => P(`M${x} ${n2(y - r)}Q${n2(x + r * .16)} ${n2(y - r * .16)} ${n2(x + r)} ${y}Q${n2(x + r * .16)} ${n2(y + r * .16)} ${x} ${n2(y + r)}Q${n2(x - r * .16)} ${n2(y + r * .16)} ${n2(x - r)} ${y}Q${n2(x - r * .16)} ${n2(y - r * .16)} ${x} ${n2(y - r)}Z`, f, e);
const kembang = (x, y, r, f, t = '#f7c948', n = 5) => kali(n, i => { const a = i * 2 * Math.PI / n - Math.PI / 2; return E(x + Math.cos(a) * r * .56, y + Math.sin(a) * r * .56, r * .5, r * .36, f, `transform="rotate(${n2(a * 180 / Math.PI)} ${n2(x + Math.cos(a) * r * .56)} ${n2(y + Math.sin(a) * r * .56)})"`); }) + C(x, y, r * .27, t);
const hatiD = (x, y, s) => `M${n2(x)} ${n2(y + s * .9)}C${n2(x - s * 1.5)} ${n2(y - s * .1)} ${n2(x - s * .8)} ${n2(y - s * 1.1)} ${n2(x)} ${n2(y - s * .35)}C${n2(x + s * .8)} ${n2(y - s * 1.1)} ${n2(x + s * 1.5)} ${n2(y - s * .1)} ${n2(x)} ${n2(y + s * .9)}Z`;
const burung = (x, y, s, f) => L(`M${x - 5 * s} ${y}Q${x - 2.5 * s} ${y - 3 * s} ${x} ${y}Q${x + 2.5 * s} ${y - 3 * s} ${x + 5 * s} ${y}`, f, .9 * s);
const langitBintang = (n, w, h, s, f = '#fff') => { const r = acak(s); return kali(n, () => C(r() * w, r() * h, .25 + r() * .55, f, `opacity="${n2(.35 + r() * .65)}"`)); };
const balonUdara = (x, y, s, a, b, c = '#8a5a33') => T(`translate(${x} ${y}) scale(${s})`, L('M-6 10L-3 18M6 10L3 18', '#6b4a33', .6) + P('M0-22C13-22 19-12 16-2C13 7 6 11 4 15H-4C-6 11-13 7-16-2C-19-12-13-22 0-22Z', a) + P('M0-22C7-22 10-12 8.5-2C7 7 3 11 2 15H-2C-3 11-7 7-8.5-2C-10-12-7-22 0-22Z', b) + P('M0-22C2.6-22 3.6-12 3-2C2.6 7 1 11 .8 15H-.8C-1 11-2.6 7-3-2C-3.6-12-2.6-22 0-22Z', a) + R(-3.6, 17.4, 7.2, 5, c, 1));
const letus = (x, y, r, a, b, n = 14) => kali(n, i => { const t = i * 2 * Math.PI / n, c = Math.cos(t), s = Math.sin(t); return L(`M${n2(x + c * r * .3)} ${n2(y + s * r * .3)}L${n2(x + c * r)} ${n2(y + s * r)}`, i % 2 ? b : a, r * .06) + C(x + c * r * 1.13, y + s * r * 1.13, r * .055, i % 2 ? a : b); }) + C(x, y, r * .12, '#fff');
const stupa = (x, y, s, f) => T(`translate(${x} ${y}) scale(${s})`, P('M-11 0H11V-3H9C9-14 5-18 2-20L1.2-28H-1.2L-2-20C-5-18-9-14-9-3H-11Z', f));

/* ---------- Orang ---------- */
const orang = (x, y, s, o = {}) => {
  const k = o.k || '#e3a97c', [j, w] = o.r || ['pendek', '#2c1d1a'], b = o.b || '#d8433f', e = o.e || 'titik', m = o.m || 'senyum', t = '#2a1a18', z = j === 'jilbab'; let g = '';
  if (j === 'panjang') g += P('M-16-20C-21 0-19 14-16 24H16C19 14 21 0 16-20C14-36-14-36-16-20Z', w);
  g += P('M-27 46C-27 25-18 18-7 15H7C18 18 27 25 27 46Z', b);
  if (o.g) g += P('M-7 15C-4 22 4 22 7 15L10 16C6 27-6 27-10 16Z', o.g);
  if (z) g += P('M-17-16C-20 4-23 14-22 22C-10 31 10 31 22 22C23 14 20 4 17-16C15-37-15-37-17-16Z', w);
  else g += P('M-5 0H5V14C2 18.5-2 18.5-5 14Z', o.k2 || '#c78558') + C(-13, -12, 2.8, k) + C(13, -12, 2.8, k);
  g += E(0, -14, z ? 11.6 : 13, z ? 13.6 : 15, k);
  g += E(-7.2, -8.4, 2.7, 1.7, '#e65f4f', 'opacity=".42"') + E(7.2, -8.4, 2.7, 1.7, '#e65f4f', 'opacity=".42"');
  if (e === 'titik') g += C(-5, -14, 1.55, t) + C(5, -14, 1.55, t);
  if (e === 'senyum') g += L('M-7.6-13Q-5-16.6-2.4-13M2.4-13Q5-16.6 7.6-13', t, 1.5);
  if (e === 'kedip') g += L('M-7.6-13.6H-2.6', t, 1.6) + C(5, -14, 1.6, t);
  if (e === 'kaget') g += C(-5, -14.5, 2.5, '#fff') + C(5, -14.5, 2.5, '#fff') + C(-5, -14.5, 1.4, t) + C(5, -14.5, 1.4, t);
  if (e !== 'kaget') g += L('M-7.4-18.4Q-5-19.8-2.8-18.8M2.8-18.8Q5-19.8 7.4-18.4', t, .9, 'opacity=".75"'); else g += L('M-7.6-20.6Q-5-22.4-2.6-21M2.6-21Q5-22.4 7.6-20.6', t, .9);
  if (m === 'senyum') g += L('M-4.4-7.2Q0-2.8 4.4-7.2', '#8c2b2b', 1.5);
  if (m === 'lebar' || m === 'lidah') g += P('M-5.6-8.4H5.6C5.2-2.6 2.4-.9 0-.9S-5.2-2.6-5.6-8.4Z', '#7d2424') + P('M-5-8.4H5L4.6-6.3H-4.6Z', '#fff');
  if (m === 'lidah') g += P('M-2.6-3.6C-2.6-1.8 2.6-1.8 2.6-3.6V.4C2.6 3.2-2.6 3.2-2.6 .4Z', '#f07f86');
  if (m === 'o') g += E(0, -5, 2.4, 3, '#7d2424');
  if (j === 'pendek') g += P('M-14-13C-17-31-7-35 2-34C13-34 17-26 14-13C12.6-18 11-22 6-24C0-21-9-22-11.4-19C-12.8-17-13.4-15-14-13Z', w);
  if (j === 'panjang' || j === 'bob') g += P('M-15-6C-19-30-8-35 1-34.6C12-35 19-28 15-6C14-16 10-23 3-26C-3-21-12-20-15-6Z', w);
  if (j === 'bob') g += P('M-15-20C-19-6-17 2-13 5L-11.5-14ZM15-20C19-6 17 2 13 5L11.5-14Z', w);
  if (j === 'cepol') g += C(0, -35, 6.5, w) + P('M-14-13C-17-31-7-34 0-34C8-34 17-31 14-13C12-21 6-25 0-25S-12-21-14-13Z', w);
  if (z) g += P('M0-34.6C-15-34.6-18.6-22-17.4-11C-16 4-9 10 0 11.4C9 10 16 4 17.4-11C18.6-22 15-34.6 0-34.6ZM0-27.4C8.8-27.4 11.6-20 11.4-13C11.2-4.6 6 .4 0 .4S-11.2-4.6-11.4-13C-11.6-20-8.8-27.4 0-27.4Z', w, 'fill-rule="evenodd"') + L('M-10 14C-4 19 6 19 13 12', '#000', 1, 'opacity=".12"');
  if (o.p === 'kacamata') g += C(-5.4, -13.8, 5, '#1f1f29') + C(5.4, -13.8, 5, '#1f1f29') + L('M-1-14.6H1M-10-15L-13.4-17M10-15L13.4-17', '#1f1f29', 1.7) + L('M-7.6-15.6L-5.6-17M3.2-15.6L5.2-17', '#fff', 1, 'opacity=".7"');
  if (o.p === 'mahkota') g += P('M-11-27L-13.4-41L-6-34.6L0-44L6-34.6L13.4-41L11-27Z', '#f5b93a') + C(0, -31, 1.7, '#e0415a') + C(-6.4, -30.6, 1.3, '#2f8fc4') + C(6.4, -30.6, 1.3, '#2f8fc4');
  if (o.p === 'kuping') g += P('M-13-25L-14.6-41L-3-33Z', '#4b3a36') + P('M13-25L14.6-41L3-33Z', '#4b3a36') + P('M-11.6-29L-12.4-37L-6.4-32.6Z', '#f2a0ab') + P('M11.6-29L12.4-37L6.4-32.6Z', '#f2a0ab') + L('M-9-8L-17-9.6M-9-6L-17-5M9-8L17-9.6M9-6L17-5', '#4b3a36', .8);
  if (o.p === 'topi') g += E(0, -24.6, 23, 4.6, '#e2bd80') + P('M-12.6-25C-13-42 13-42 12.6-25Z', '#efcf95') + P('M-12.7-28.6C-4-26 4-26 12.7-28.6L12.6-25C4-23-4-23-12.6-25Z', '#c0392f');
  if (o.p === 'bunga') g += kali(5, i => kembang(-12 + i * 6, -30 - (i === 2 ? 3 : i % 4 ? 1.8 : 0), 4.4, ['#f28aa3', '#fff', '#f7c948', '#fff', '#f28aa3'][i], '#e08a2c'));
  if (o.p === 'pesta') g += P('M-8.6-29L1-52L10-29.6Z', '#2f8fc4') + P('M-5.4-37L5.8-41L7.2-37L-7-32.6Z', '#f7c948') + C(1, -52, 3, '#e84a6a');
  const v = o.k || '#e3a97c';
  if (o.t === 'v') g += T('translate(23 14) rotate(10)', R(-3.4, -4, 7, 22, v, 3.4) + R(-3.8, -16, 3, 14, v, 1.5, 'transform="rotate(-11 -2 -3)"') + R(1.2, -16, 3, 14, v, 1.5, 'transform="rotate(11 3 -3)"'));
  if (o.t === 'pipi') g += T('translate(-15 1) rotate(-14)', R(-3, -6, 6, 20, v, 3)) + T('translate(15 1) rotate(14)', R(-3, -6, 6, 20, v, 3));
  if (o.t === 'hati') g += T('translate(-24 8) rotate(-12)', R(-3, -2, 6.4, 24, v, 3)) + P(hatiD(-25, -4, 5.4), '#e8395c');
  return T(`translate(${x} ${y}) scale(${s})`, g);
};

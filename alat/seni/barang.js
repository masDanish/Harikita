/* Barang di luar halaman: bingkai tambahan, penempel, cap, kartu, tali, alat coret, sampul, strip photobooth. */
const gelombangD = (x, y, r, n) => { let d = ''; const q = [], g = 2 * r * Math.sin(Math.PI / n) * .56; for (let i = 0; i <= n; i++) { const a = i * 2 * Math.PI / n - Math.PI / 2; q.push([x + Math.cos(a) * r, y + Math.sin(a) * r]); } q.forEach(([a, b], i) => d += i ? `A${n2(g)} ${n2(g)} 0 0 1 ${n2(a)} ${n2(b)}` : `M${n2(a)} ${n2(b)}`); return d + 'Z'; };
const banyakD = (x, y, r, n, q = 1, p = -90) => { let d = ''; const m = q === 1 ? n : n * 2; for (let i = 0; i < m; i++) { const a = (p + i * 360 / m) * Math.PI / 180, k = i % 2 && q !== 1 ? r * q : r; d += `${i ? 'L' : 'M'}${n2(x + Math.cos(a) * k)} ${n2(y + Math.sin(a) * k)}`; } return d + 'Z'; };
const bayanganBentuk = D => (x, y, w, h) => P(D(x + w / 2 + .7, y + h / 2 + 1.1, Math.min(w, h) / 2), '#23110f', 'stroke="#23110f" stroke-width="2" stroke-linejoin="round" opacity=".18"');
const bintangD = (x, y, r) => banyakD(x, y, r, 5, .5);
const berbentuk = (D, tebal = 2) => (t, k, x, y, w, h) => { const r = Math.min(w, h) / 2, a = x + w / 2, b = y + h / 2; return P(D(a, b, r), '#fff', `stroke="#fff" stroke-width="${tebal}" stroke-linejoin="round"`) + potong(D(a, b, r), gambar(k, a - r * 1.06, b - r * 1.06, r * 2.12, r * 2.12)); };
const D_KELOPAK = (x, y, r) => gelombangD(x, y, r * .86, 9), D_BINTANG = (x, y, r) => banyakD(x, y + r * .06, r, 5, .6), D_ENAM = (x, y, r) => banyakD(x, y, r * .98, 6), D_AWAN = (x, y, r) => `M${n2(x - r * .62)} ${n2(y + r * .56)}a${n2(r * .36)} ${n2(r * .36)} 0 0 1 ${n2(-r * .02)} ${n2(-r * .72)}a${n2(r * .44)} ${n2(r * .44)} 0 0 1 ${n2(r * .72)} ${n2(-r * .4)}a${n2(r * .4)} ${n2(r * .4)} 0 0 1 ${n2(r * .64)} ${n2(r * .36)}a${n2(r * .38)} ${n2(r * .38)} 0 0 1 ${n2(-r * .08)} ${n2(r * .76)}Z`;
Object.assign(bayangan, { bunga: bayanganBentuk(D_KELOPAK), bintang: bayanganBentuk(D_BINTANG), segienam: bayanganBentuk(D_ENAM), awan: bayanganBentuk(D_AWAN), oval: (x, y, w, h) => E(x + w / 2 + .7, y + h / 2 + 1.1, w * .42, h / 2, '#23110f', 'opacity=".2"'), lakban: () => '' });
Object.assign(BINGKAI, {
  film: (t, k, x, y, w, h) => R(x, y, w, h, '#1a1614') + kali(7, i => R(x + w * (i + .22) / 7, y + 1.1, w / 13, 2.2, '#efe6d8', .5) + R(x + w * (i + .22) / 7, y + h - 3.3, w / 13, 2.2, '#efe6d8', .5)) + gambar(k, x + 1.6, y + 4.6, w - 3.2, h - 9.2),
  bunga: berbentuk(D_KELOPAK), bintang: berbentuk(D_BINTANG), segienam: berbentuk(D_ENAM), awan: berbentuk(D_AWAN),
  oval: (t, k, x, y, w, h) => { const a = x + w / 2, b = y + h / 2, D = (p, q) => `M${n2(a - p)} ${n2(b)}a${n2(p)} ${n2(q)} 0 1 0 ${n2(2 * p)} 0a${n2(p)} ${n2(q)} 0 1 0 ${n2(-2 * p)} 0Z`; return P(D(w * .42, h / 2), '#c9973a') + P(D(w * .42 - 1, h / 2 - 1), '#fff8ea') + potong(D(w * .42 - 2, h / 2 - 2), gambar(k, x, y, w, h)); },
  lakban: (t, k, x, y, w, h) => gambar(k, x, y, w, h) + [[x + 1, y + 1, -45], [x + w - 1, y + 1, 45], [x + 1, y + h - 1, 45], [x + w - 1, y + h - 1, -45]].map(([a, b, r], i) => selotip(t, i % 2, a, b, w * .3, r, 4.4)).join(''),
  klip: (t, k, x, y, w, h) => BINGKAI.putih(t, k, x, y, w, h) + T(`translate(${n2(x + w * .7)} ${n2(y + 2.6)}) rotate(8) scale(.16)`, L('M-8 14V-22A8 8 0 0 1 8-22V20A13 13 0 0 1-18 20V-14', '#8f959d', 4.4)),
});
const NAMABINGKAI = [['putih', 'Tepi putih'], ['polaroid', 'Polaroid'], ['sudut', 'Sudut foto'], ['perangko', 'Perangko'], ['sobek', 'Kertas sobek'], ['jahit', 'Jahitan'], ['emas', 'Garis emas'], ['hitam', 'Tepi hitam'], ['tumpul', 'Sudut tumpul'], ['film', 'Film'], ['bulat', 'Bulat'], ['oval', 'Oval'], ['hati', 'Hati'], ['lengkung', 'Lengkung'], ['bunga', 'Kelopak'], ['bintang', 'Bintang'], ['segienam', 'Segi enam'], ['awan', 'Awan'], ['lakban', 'Selotip sudut'], ['klip', 'Klip kertas']];

/* ---------- Penempel ---------- */
const PENEMPEL = {
  'Paku payung': () => E(36, 52, 14, 4, '#000', 'opacity=".14"') + L('M32 38L36 53', '#8f959d', 3) + P('M20 12C20 6 44 6 44 12L41 26L50 34C50 40 14 40 14 34L23 26Z', '#e4483f') + E(32, 11, 12, 4.4, '#f47a70') + P('M24 14L26 27H30L29 15Z', '#fff', 'opacity=".45"'),
  'Klip kertas': () => T('rotate(18 32 32)', L('M24 44V18A9 9 0 0 1 42 18V46A14 14 0 0 1 14 46V24', '#2f7fb8', 5)),
  'Klip hitam': () => P('M12 26H52L58 50H6Z', '#26232b') + P('M12 26H52L53 31H11Z', '#4a4552') + L('M20 26C18 4 30 4 30 14V26M44 26C46 4 34 4 34 14V26', '#a9afb8', 3.4),
  'Peniti': () => T('rotate(-24 32 32)', L('M8 26H50C60 26 60 40 50 40H14', '#c9973a', 3.6) + P('M4 22H14V44H4A6 11 0 0 1 4 22Z', '#e2b65a') + C(52, 33, 4, 'none', 'stroke="#c9973a" stroke-width="3"')),
  'Sudut foto': () => [[8, 8, 0], [56, 8, 90], [56, 56, 180], [8, 56, 270]].map(([x, y, r], i) => T(`translate(${x} ${y}) rotate(${r})`, P('M0 0H20L0 20Z', ['#b01c42', '#f5b93a', '#2f7a57', '#2f6fa8'][i]) + L('M3 14L14 3', '#fff', 1.4, 'opacity=".7"'))).join('') + R(16, 16, 32, 32, '#efe6d8', 1),
  'Jepit jemuran': () => T('rotate(14 32 32)', P('M22 4H31V60H25L21 44Z', '#e2b47a') + P('M42 4H33V60H39L43 44Z', '#c9935a') + R(18, 24, 28, 5, '#9aa1aa', 2) + C(32, 26.5, 4, '#7c838c')),
  'Segel lilin': () => P(gelombangD(32, 32, 25, 9), '#9a1a3c', 'stroke="#9a1a3c" stroke-width="5" stroke-linejoin="round"') + C(32, 32, 18, '#b92a50') + C(32, 32, 18, 'none', 'stroke="#7d1230" stroke-width="1.6"') + P(hatiD(32, 31, 10), '#7d1230'),
  'Kancing': () => C(33, 34, 25, '#000', 'opacity=".12"') + C(32, 32, 25, '#2f8f86') + C(32, 32, 19, '#3fa89e') + [[26, 26], [38, 26], [26, 38], [38, 38]].map(([x, y]) => C(x, y, 3, '#1d5f59')).join('') + L('M26 26L38 38M38 26L26 38', '#f5c04a', 2.4),
  'Jahitan benang': () => R(8, 18, 48, 28, '#efe6d8', 2) + L('M12 32H52', '#d8343c', 3.4, 'stroke-dasharray="6 5"') + L('M44 54L58 10', '#9aa1aa', 2.4) + L('M58 12C52 2 44 14 50 30', '#d8343c', 1.4),
  'Isi staples': () => T('rotate(-12 32 32)', R(8, 14, 48, 38, '#fbf6ea', 1) + R(8, 14, 48, 3, '#e6dcc8') + L('M18 26V22H34V26', '#8f959d', 2.8) + L('M14 36H48M14 43H40', '#cfc4b2', 2)),
  'Simpul pita': () => P('M32 30C20 12 6 16 8 28S24 36 32 32C40 36 54 40 56 28S44 12 32 30Z', '#e4486b') + P('M30 34L18 58L28 52L32 38L36 52L46 58L34 34Z', '#c92f54') + C(32, 31, 6, '#f77a9a'),
  'Magnet': () => T('rotate(40 32 32)', P('M10 12H24V34A8 8 0 0 0 40 34V12H54V34A22 22 0 0 1 10 34Z', '#d8343c') + R(10, 8, 14, 12, '#e6eaee') + R(40, 8, 14, 12, '#e6eaee')),
};

/* ---------- Cap ---------- */
const cap = (c, isi) => `<g fill="none" stroke="${c}" stroke-width="2" stroke-linejoin="round" stroke-linecap="round" opacity=".88">${isi}</g>`;
const tc = (x, y, s, u, c, f = 'Gabarito') => tulisan(x, y, s, f, u, c, 'm', 'stroke="none"');
const CAP = {
  'Cap pos': c => C(32, 40, 25, 'none') + C(32, 40, 20, 'none', 'stroke-width="1"') + tc(32, 39, 'Sanur', 10, c) + tc(32, 49, '12.06.26', 6, c, 'Courier Prime') + kali(4, i => `<path d="M60 ${28 + i * 7}q5-4 9 0t9 0"/>`),
  'Visa': c => T('rotate(-6 40 40)', R(6, 18, 68, 44, 'none', 6) + R(10, 22, 60, 36, 'none', 3, 'stroke-width="1"') + tc(40, 37, 'Diizinkan masuk', 7.4, c) + tc(40, 50, 'Singapura', 11, c)),
  'Segitiga': c => `<path d="M40 8L74 68H6Z"/><path d="M40 18L65 62H15Z" stroke-width="1"/>` + tc(40, 46, 'Bromo', 9, c) + tc(40, 56, '2.329 m', 6.6, c, 'Courier Prime'),
  'Oval': c => E(40, 40, 36, 24, 'none') + E(40, 40, 31, 19, 'none', 'stroke-width="1"') + tc(40, 39, 'Labuan Bajo', 10, c) + tc(40, 50, 'Juni 2026', 6.4, c, 'Courier Prime'),
  'Gelombang': c => kali(5, i => `<path d="M4 ${20 + i * 10}q9-7 18 0t18 0t18 0t18 0"/>`),
  'Lencana': c => `<path d="${gelombangD(40, 40, 30, 14)}"/>` + C(40, 40, 24, 'none', 'stroke-width="1"') + bintang5(40, 32, 9, c, .45, 5, 'stroke="none"') + tc(40, 54, 'Terbaik', 9, c),
  'Tiket': c => T('rotate(5 40 40)', '<path d="M6 22H74V34A6 6 0 0 0 74 46V58H6V46A6 6 0 0 0 6 34Z"/><path d="M56 24V56" stroke-width="1" stroke-dasharray="3 3"/>' + tc(31, 38, 'Sekali jalan', 7.6, c) + tc(31, 50, 'Gambir', 9.6, c)),
  'Segi enam': c => `<path d="${banyakD(40, 40, 33, 6)}"/><path d="M18 50L33 28L42 40L48 33L62 50Z"/>` + tc(40, 62, 'Dieng', 9, c),
  'Hati': c => `<path d="${hatiD(40, 38, 33)}"/>` + tc(40, 38, 'Kita', 11, c) + tc(40, 49, 'di sini', 8, c),
  'Gapura': c => '<path d="M14 70V32C14 20 30 16 40 6C50 16 66 20 66 32V70Z"/><path d="M20 66V34C20 25 33 21 40 14C47 21 60 25 60 34V66Z" stroke-width="1"/>' + tc(40, 48, 'Ubud', 11, c) + tc(40, 58, 'Bali', 7.4, c),
  'Taman nasional': c => '<path d="M12 12H68V38C68 56 52 66 40 72C28 66 12 56 12 38Z"/>' + cemara(40, 48, 32, c, c).replace(/fill="/g, 'stroke="none" fill="') + tc(40, 59, 'Baluran', 8, c),
  'Tanggal putar': c => R(6, 26, 68, 28, 'none', 2) + `<path d="M28 26V54M50 26V54" stroke-width="1"/>` + tc(17, 45, '12', 13, c, 'Courier Prime') + tc(39, 45, 'JUN', 10.6, c, 'Courier Prime') + tc(62, 45, '26', 13, c, 'Courier Prime'),
};

/* ---------- Kartu, label, amplop ---------- */
const KARTU = {
  'Kartu catatan': () => R(8, 18, 64, 44, '#fffdf6', 2) + L('M12 28H68', '#e98a93', 1) + kali(4, i => L(`M12 ${35 + i * 7}H68`, '#b9d3e6', .8)) + tulisan(14, 26, 'Sarapan', 'Gochi Hand', 9, '#4a3f45', 'a') + tulisan(14, 41, 'nasi pecel, teh', 'Gochi Hand', 7, '#4a3f45', 'a'),
  'Label bagasi': () => L('M40 16C40 4 54 2 58 8', '#a8432f', 1.6) + P('M24 14H56L64 26V72H16V26Z', '#e2bd80') + C(40, 22, 4, '#fffaf0', 'stroke="#a87b3e" stroke-width="2"') + R(22, 34, 36, 24, '#fff8e8', 2) + tulisan(40, 45, 'Denpasar', 'Gabarito', 7.4, '#5a3a1e') + L('M26 51H54', '#cbb58f', 1),
  'Amplop': () => R(6, 20, 68, 44, '#d9b98a', 2) + P('M6 20L40 46L74 20Z', '#c9a471') + P(gelombangD(40, 44, 7, 8), '#9a1a3c') + P(hatiD(40, 44, 3.4), '#e9b8c5'),
  'Kantong bening': () => R(16, 14, 40, 40, '#fffdf6', 2) + `<use href="#ad-pantai" x="19" y="17" width="34" height="30"/>` + R(10, 30, 60, 40, '#bcd9e6', 2, 'opacity=".55"') + L('M10 30H70', '#7fa9bd', 1.4) + L('M14 36L30 66', '#fff', 2, 'opacity=".6"'),
  'Nota belanja': () => P('M14 6H66V70l-4.3-3.4-4.3 3.4-4.4-3.4-4.3 3.4-4.4-3.4-4.3 3.4-4.4-3.4-4.3 3.4-4.4-3.4-4.3 3.4-4.4-3.4L14 70Z', '#fff') + tulisan(40, 16, 'Warung Bu Ani', 'Courier Prime', 5, '#3a3338') + kali(3, i => tulisan(18, 27 + i * 7.4, ['Soto', 'Es teh', 'Kerupuk'][i], 'Courier Prime', 4.8, '#3a3338', 'a') + tulisan(62, 27 + i * 7.4, ['36.000', '10.000', '4.000'][i], 'Courier Prime', 4.8, '#3a3338', 'k')) + L('M18 46.6H62', '#3a3338', .6, 'stroke-dasharray="1.6 1.4"') + tulisan(18, 55, 'Total', 'Courier Prime', 5.4, '#3a3338', 'a') + tulisan(62, 55, '50.000', 'Courier Prime', 5.4, '#3a3338', 'k'),
  'Karcis': () => T('rotate(-8 40 40)', P('M6 26H74V34a5 5 0 0 0 0 10V54H6V44a5 5 0 0 0 0-10Z', '#f2708a') + L('M56 28V52', '#fff', 1, 'stroke-dasharray="2 2.4"') + tulisan(31, 38, 'Satu orang', 'Gabarito', 7.4, '#fff') + tulisan(31, 48, 'Bianglala', 'Gabarito', 9, '#fff') + tulisan(65, 43, 'A7', 'Gabarito', 8, '#fff')),
  'Kertas sobek': () => P(sobekan(10, 22, 60, 38, 7, 2), '#fbf1da') + tulisan(40, 40, 'jangan lupa', 'Shadows Into Light', 10, '#4a3a2a') + tulisan(40, 52, 'beli bakpia', 'Shadows Into Light', 10, '#4a3a2a'),
  'Stiker toples': () => P('M8 24Q40 12 72 24V56Q40 68 8 56Z', '#fff8e8', 'stroke="#2f7a57" stroke-width="2"') + P('M12 28Q40 17 68 28V52Q40 63 12 52Z', 'none', 'stroke="#2f7a57" stroke-width=".8"') + tulisan(40, 40, 'Pasir Sanur', 'Lobster', 10, '#2f7a57') + tulisan(40, 50, '12 Juni 2026', 'Courier Prime', 5.6, '#2f7a57'),
};

/* ---------- Tali, pita, renda: bidang 160 x 26 ---------- */
const TALI = {
  'Tali rami': () => L('M0 13Q40 9 80 13T160 13', '#d9b98a', 5) + L('M0 13Q40 9 80 13T160 13', '#a87f4a', 5, 'stroke-dasharray="1.4 3.4" stroke-linecap="butt"'),
  'Pita satin': () => R(0, 7, 160, 12, '#d8345c') + R(0, 8.6, 160, 1.2, '#f7a3b8') + R(0, 16.2, 160, 1.2, '#f7a3b8'),
  'Renda': () => R(0, 3, 160, 10, '#fff') + kali(17, i => C(i * 10, 13, 6, '#fff') + C(i * 10, 14, 2, '#e8b9c4') + C(i * 10 + 5, 7, 1.4, '#e8b9c4')),
  'Bendera kecil': () => L('M0 4Q80 12 160 4', '#6b5a4c', 1.2) + kali(10, i => { const x = 8 + i * 16, y = 4 + 8 * 2 * (x / 160) * (1 - x / 160); return P(`M${x - 6} ${n2(y)}H${x + 6}L${x} ${n2(y + 14)}Z`, ['#e84a6a', '#ffcf5c', '#5cc0b8', '#8c6fd0'][i % 4]); }),
  'Lampu kecil': () => L('M0 5Q80 14 160 5', '#3a4a3f', 1.2) + kali(10, i => { const x = 8 + i * 16, y = 5 + 9 * 2 * (x / 160) * (1 - x / 160); return R(x - 1.6, y, 3.2, 3, '#3a4a3f', .6) + E(x, y + 7, 3.2, 4.6, ['#ffcf3f', '#ff7a6a', '#6fd0e0', '#9be08a'][i % 4]); }),
  'Pita kotak': () => R(0, 6, 160, 14, '#fff') + kali(27, i => R(i * 6, 6, 3, 14, '#4f86c6', 0, 'opacity=".55"')) + [6, 13].map(y => R(0, y, 160, 3.5, '#4f86c6', 0, 'opacity=".55"')).join(''),
  'Daun rambat': () => L('M0 13Q20 6 40 13T80 13T120 13T160 13', '#5f8f5a', 1.6) + kali(16, i => T(`translate(${5 + i * 10} ${n2(13 + (i % 2 ? 1.4 : -1.4))}) rotate(${i % 2 ? 58 : -58})`, P('M0 0C4-3 9-3 12 0C9 3 4 3 0 0Z', i % 3 ? '#6fae66' : '#8cc47f'))),
  'Manik-manik': () => L('M0 13H160', '#b9a28a', 1) + kali(16, i => i % 4 === 3 ? P(bintangD(5 + i * 10, 13, 5.6), '#f5b93a') : C(5 + i * 10, 13, i % 2 ? 3.4 : 4.6, ['#e84a6a', '#5cc0b8', '#8c6fd0'][i % 3]) + C(3.8 + i * 10, 11.8, 1, '#fff', 'opacity=".7"')),
  'Benang silang': () => R(0, 5, 160, 16, '#efe0c8') + kali(16, i => L(`M${2 + i * 10} 9l6 8M${8 + i * 10} 9l-6 8`, i % 2 ? '#d8343c' : '#2f6fa8', 1.8)),
  'Bunga gantung': () => L('M0 5Q80 12 160 5', '#7a9a6a', 1.2) + kali(10, i => { const x = 8 + i * 16, y = 12 + 7 * 2 * (x / 160) * (1 - x / 160); return kali(5, j => { const a = j * 1.2566 - 1.57; return C(x + Math.cos(a) * 3.2, y + Math.sin(a) * 3.2, 2.6, ['#f28aa3', '#ffd166', '#9b8cf0'][i % 3]); }) + C(x, y, 1.9, '#fff7d6'); }),
  'Lonceng': () => L('M0 5H160', '#c0392b', 2) + kali(10, i => { const x = 8 + i * 16; return P(`M${x - 5} 18C${x - 3} 15 ${x - 4} 8 ${x} 7S${x + 3} 15 ${x + 5} 18Z`, '#f5b93a') + C(x, 19.6, 1.8, '#8a5a12'); }),
  'Pompom': () => L('M0 5H160', '#c9b7a4', 2) + kali(12, i => L(`M${8 + i * 13} 5V11`, '#c9b7a4', 1.2) + C(8 + i * 13, 16, 5.6, ['#f9a8c6', '#ffe08a', '#a9dcd0'][i % 3])),
};

/* ---------- Alat coret: bidang 120 x 44 ---------- */
const CORET = {
  'Pena': () => L('M8 28C20 4 30 6 30 22S42 36 50 20S66 8 72 24S94 34 112 16', '#23305a', 2),
  'Spidol': () => L('M10 26C30 12 40 34 60 20S96 14 112 26', '#d8343c', 6),
  'Stabilo': () => L('M10 24H110', '#ffe34a', 18, 'stroke-linecap="butt" opacity=".8"') + tulisan(60, 28, 'paling enak', 'Gochi Hand', 17, '#33262a'),
  'Krayon': () => kali(5, i => L(`M10 ${16 + i * 3.4}C34 ${8 + i * 3.6} 54 ${34 + i * 1.4} 78 ${18 + i * 3}S104 ${16 + i * 3} 112 ${22 + i * 2.6}`, '#3f9b6a', 2, `opacity="${n2(.5 + i % 3 * .2)}" stroke-dasharray="${9 + i * 3} 1.4"`)),
  'Cat air': () => E(34, 24, 24, 15, '#5fb8d8', 'opacity=".45"') + E(60, 20, 26, 14, '#5fa8e8', 'opacity=".4"') + E(86, 25, 24, 13, '#8c9ff0', 'opacity=".42"') + E(56, 26, 12, 6, '#3f8fd0', 'opacity=".25"'),
  'Pena putih': () => R(6, 4, 108, 36, '#2a2430', 6) + L('M16 26q6-12 12 0t12 0t12 0', '#fff', 2.2) + kilau(74, 20, 9, '#fff') + bintang5(98, 22, 8, 'none', .45, 5, 'stroke="#fff" stroke-width="2" stroke-linejoin="round"'),
  'Glitter': () => { const r = acak(8); return kali(90, () => { const x = 10 + r() * 100, y = 22 + (r() - .5) * 20 * Math.sin((x - 10) / 100 * Math.PI) + 5 * Math.sin(x / 12); return C(x, y, .6 + r() * 1.5, ['#f5b93a', '#ffe08a', '#e08aa8', '#fff3c4'][r() * 4 | 0]); }); },
  'Panah dan coretan': () => L('M10 30C24 6 42 12 40 26M40 26l-7-5M40 26l6-7', '#b01c42', 2.8) + L('M62 32H88M64 37H86', '#b01c42', 2.4) + C(104, 22, 9, 'none', 'stroke="#b01c42" stroke-width="2.6"') + C(104, 22, 11.4, 'none', 'stroke="#b01c42" stroke-width="1.2"') + L('M64 12l5 8 5-8 5 8 5-8', '#b01c42', 2.2),
};

/* ---------- Kertas kedua tiap tema ---------- */
const kertas2 = t => { const [a, b, j] = t.sl[1]; return R(0, 0, 100, H, a) + T('scale(2.4)', R(0, 0, 42, 59, j === 'polos' ? a : motif(a, b, j), 0, 'opacity=".75"')); };

/* ---------- 12 gaya sampul ---------- */
const punggung = c => R(0, 0, 7, H, c) + R(7, 0, .8, H, '#000', 0, 'opacity=".18"');
const SAMPUL = [
  ['Foto penuh', t => gambar(t.ad[0], 0, 0, 100, H) + R(0, 92, 100, 50, '#000', 0, 'opacity=".34"') + tulisan(54, 114, t.judul, t.h[0], pas(t.judul, t.h[0], 80, 20), '#fff') + tulisan(54, 126, 'Juni 2026', 'Figtree', 5.4, '#fff') + punggung('#2a1a20')],
  ['Label kertas', t => LT[t.latar]() + catatan(20, 44, 66, 46, '#fffaf0') + R(23, 47, 60, 40, 'none', 0, `stroke="${t.k.a}" stroke-width=".7"`) + tulisan(53, 68, t.judul, t.h[0], pas(t.judul, t.h[0], 54, 15), '#3a2420') + tulisan(53, 79, 'Buku kenangan', 'Figtree', 5, '#6b5a5f') + punggung(t.k.b)],
  ['Jendela bulat', t => R(0, 0, 100, H, t.k.a) + C(54.6, 57.4, 33, '#000', 'opacity=".25"') + C(54, 56, 33, '#fff') + potong(lingkarD(54, 56, 31), gambar(t.ad[0], 23, 25, 62, 62)) + tulisan(54, 112, t.judul, t.h[0], pas(t.judul, t.h[0], 82, 18), '#fff') + punggung('#00000040')],
  ['Kain dan huruf emas', t => R(0, 0, 100, H, '#3d1523') + R(0, 0, 100, H, pola('kain', 1.6, 1.6, L('M0 .4H1.6M.4 0V1.6', '#5a2334', .3))) + R(15, 12, 76, H - 24, 'none', 1, 'stroke="#e0b25a" stroke-width=".9"') + R(17, 14, 72, H - 28, 'none', 1, 'stroke="#e0b25a" stroke-width=".3"') + tulisan(53, 70, t.judul, 'Playfair Display', pas(t.judul, 'Playfair Display', 64, 17), '#f0cb7a') + L('M40 80H66', '#e0b25a', .8) + tulisan(53, 90, '2026', 'Playfair Display', 8, '#f0cb7a') + punggung('#2a0d18')],
  ['Paspor', t => R(0, 0, 100, H, '#14504a', 4) + tulisan(53, 26, 'Paspor kenangan', 'Gabarito', 8, '#f0cb7a') + C(53, 66, 20, 'none', 'stroke="#f0cb7a" stroke-width="1.4"') + E(53, 66, 8, 20, 'none', 'stroke="#f0cb7a" stroke-width="1"') + L('M33 66H73M36 56H70M36 76H70', '#f0cb7a', 1) + tulisan(53, 108, t.judul, 'Gabarito', pas(t.judul, 'Gabarito', 70, 11), '#f0cb7a') + R(42, 118, 22, 8, 'none', 1.4, 'stroke="#f0cb7a" stroke-width="1"') + C(53, 122, 2, '#f0cb7a') + punggung('#0f3d38')],
  ['Koper', t => LT.koper() + stiker('eiffel', 36, 34, 26, -10) + stiker('kubah', 66, 44, 26, 8) + stiker('balon', 40, 92, 28, 6) + stiker('stupa', 68, 100, 28, -8) + catatan(24, 58, 56, 20, '#fbf0da', -4) + T('rotate(-4 52 68)', tulisan(52, 72, t.judul, 'Lobster', pas(t.judul, 'Lobster', 50, 13), '#8a4f28'))],
  ['Peta', t => LT.jalan() + catatan(16, 50, 72, 34, '#fffdf6', 2) + T('rotate(2 52 67)', tulisan(52, 70, t.judul, t.h[0], pas(t.judul, t.h[0], 62, 17), t.k.a === '#ffffff' ? '#333' : t.k.a)) + stiker('rambu', 82, 100, 26, 6) + stiker('mudik', 26, 104, 26, -6) + punggung('#2f6fa8')],
  ['Kolase polaroid', t => R(0, 0, 100, H, t.k.d === '#ffffff' ? '#ffd84f' : t.k.d) + foto(t, t.ad[0], 12, 12, 44, 46, -7, 'polaroid') + foto(t, t.ad[1], 48, 18, 44, 46, 6, 'polaroid') + foto(t, t.ad[2], 14, 62, 42, 44, 5, 'polaroid') + foto(t, t.ad[3], 50, 60, 44, 46, -5, 'polaroid') + catatan(18, 108, 72, 22, '#fffdf6', -1) + tulisan(54, 123.4, t.judul, t.h[0], pas(t.judul, t.h[0], 62, 14), '#3a2420') + punggung(t.k.a)],
  ['Judul raksasa', t => R(0, 0, 100, H, t.k.b === '#ffffff' ? '#2f6fa8' : t.k.b) + T('translate(66 128) rotate(-90)', tulisan(0, 0, t.judul, t.h[0], pas(t.judul, t.h[0], 116, 56), '#fff', 'a')) + stiker(t.s[0], 84, 22, 24, 8) + tulisan(92, 132, '2026', 'Figtree', 5.4, '#fff', 'k') + punggung('#00000038')],
  ['Stiker bertebaran', t => { const r = acak(5), q = Object.keys(S); return R(0, 0, 100, H, '#fdf3f0') + kali(30, i => stiker(q[(i * 17 + 3) % q.length], 16 + (i % 5) * 19 + (r() - .5) * 6, 12 + (i / 5 | 0) * 23.4 + (r() - .5) * 6, 21, (r() - .5) * 44)) + catatan(19, 54, 70, 30, '#fff') + tulisan(54, 74, t.judul, t.h[0], pas(t.judul, t.h[0], 60, 17), '#9a1a3c') + punggung('#9a1a3c'); }],
  ['Tiket besar', t => R(0, 0, 100, H, '#f5b93a') + T('translate(54 70) rotate(-90)', P('M-56-30H56V-9A9 9 0 0 0 56 9V30H-56V9A9 9 0 0 0-56-9Z', '#fff8e8') + L('M28-27V27', '#c98a1e', 1, 'stroke-dasharray="2.6 2.6"') + tulisan(-14, 3, t.judul, t.h[0], pas(t.judul, t.h[0], 72, 20), '#9a1a3c') + tulisan(-14, 16, 'berlaku selamanya', 'Figtree', 6, '#7a5a3a') + kali(12, i => R(35 + i * 1.4, -18, [.6, 1, .4][i * 5 % 3], 36, '#3a2420'))) + punggung('#c98a1e')],
  ['Kraft diikat tali', t => R(0, 0, 100, H, '#caa679') + kali(60, i => L(`M${(i * 37) % 100} ${(i * 53) % 141}l2 .6`, i % 2 ? '#b18a5c' : '#dcbd92', .3)) + L('M0 104H100M50 0V141', '#f3ead6', 1.8) + L('M0 104H100M50 0V141', '#a8432f', 1.8, 'stroke-dasharray="2 2" stroke-linecap="butt"') + foto(t, t.ad[0], 24, 16, 52, 46, -2, 'putih') + catatan(18, 68, 64, 22, '#fbf6ea', 1.5) + tulisan(50, 84, t.judul, t.h[0], pas(t.judul, t.h[0], 54, 15), '#4a3018') + P('M50 104C40 90 28 94 32 102S46 108 50 104C54 108 64 110 68 102S60 90 50 104Z', 'none', 'stroke="#a8432f" stroke-width="2"') + L('M50 104L40 122M50 104L60 122', '#a8432f', 2)],
];
const JILID = {
  'Ring spiral': () => R(14, 6, 44, 52, '#f2708a', 3) + kali(8, i => L(`M10 ${11 + i * 6}H20`, '#6b6f78', 2.4) + C(20, 11 + i * 6, 1.4, '#7a2440')),
  'Tiga ring': () => R(12, 6, 46, 52, '#5fa8c8', 3) + [16, 32, 48].map(y => C(16, y, 5, 'none', 'stroke="#6b6f78" stroke-width="2.6"')).join(''),
  'Jahit benang': () => R(12, 6, 46, 52, '#e2bd80', 1) + L('M20 8V56', '#a8432f', 2.2, 'stroke-dasharray="5 4"') + L('M20 14H12M20 32H12M20 50H12', '#a8432f', 2),
  'Ikat pita': () => R(12, 6, 46, 52, '#7fc4a8', 2) + P('M18 30C8 20 2 26 6 32S14 36 18 32C24 38 32 38 32 30S26 22 18 30Z', '#d8345c') + L('M18 32L12 46M18 32L26 46', '#d8345c', 2.6),
  'Paku kuningan': () => R(12, 6, 46, 52, '#c98fd0', 2) + [14, 32, 50].map(y => C(20, y, 3.6, '#e2b65a') + C(19, y - 1, 1.1, '#fff', 'opacity=".7"')).join(''),
  'Punggung kain': () => R(12, 6, 46, 52, '#f5c86a', 2) + R(12, 6, 12, 52, '#9a1a3c', 2) + L('M15 12V52M20 12V52', '#c95a78', 1, 'stroke-dasharray="2 2"'),
};
const UKURAN = [['A4 tegak', 21, 29.7], ['A4 mendatar', 29.7, 21], ['Persegi', 21, 21], ['Saku A5', 14.8, 21], ['Layar HP', 14, 24.9]];

/* ---------- Mesin ---------- */
const MESIN = {
  instan: () => P('M8 20L14 12H50L56 20V46H8Z', '#fff7ea') + P('M8 40H56V50A4 4 0 0 1 52 54H12A4 4 0 0 1 8 50Z', '#e4483f') + R(8, 36, 48, 4, '#f5b93a') + C(34, 27, 11, '#2a2430') + C(34, 27, 6.4, '#4f86b8') + C(32, 25, 2, '#fff') + R(12, 18, 8, 6, '#ffe39a', 1.4) + R(18, 50, 28, 13, '#fff', 1, 'stroke="#e6dccf"') + R(21, 52, 22, 8, '#9ad0e0'),
  sekali: () => R(4, 18, 56, 34, '#f5b93a', 5) + R(4, 18, 56, 10, '#2f7a57', 5) + R(14, 12, 14, 8, '#2f7a57', 2) + C(34, 37, 10, '#2a2430') + C(34, 37, 5, '#6b7a8a') + R(46, 20, 10, 7, '#fffbe8', 1.4) + tulisan(15, 40, '24', 'Gabarito', 11, '#7a3a12'),
  gunting: () => L('M22 44L46 8M42 44L18 8', '#9aa1aa', 5) + C(18, 50, 8, 'none', 'stroke="#e4483f" stroke-width="5"') + C(46, 50, 8, 'none', 'stroke="#e4483f" stroke-width="5"') + C(32, 29, 2.4, '#5b616a') + L('M4 26q10-8 18 0', '#b01c42', 1.8, 'stroke-dasharray="3 3"'),
  otomatis: () => R(6, 8, 52, 48, '#d9ecf5', 4) + orang(32, 38, .78, { r: ['bob', '#3a221b'], b: '#f28aa3', e: 'senyum', m: 'lebar' }).replace('<g ', '<g stroke="#fff" stroke-width="7" stroke-linejoin="round" ') + orang(32, 38, .78, { r: ['bob', '#3a221b'], b: '#f28aa3', e: 'senyum', m: 'lebar' }) + kilau(52, 14, 6, '#f5b93a'),
  label: () => P('M8 24C8 14 18 10 28 10H40C52 10 58 20 58 30S52 52 40 52H20C12 52 8 44 8 36Z', '#2f7fb8') + C(34, 30, 13, '#fff') + tulisan(34, 34.6, 'Aa', 'Gabarito', 13, '#2f7fb8') + T('rotate(-6 30 56)', R(2, 50, 44, 11, '#1f1d24', 1) + tulisan(24, 58.6, 'Pulang', 'Gabarito', 8.6, '#fff')),
  tiket: () => R(8, 14, 48, 26, '#5b4a8c', 4) + R(14, 34, 36, 5, '#2c2348', 1.4) + P('M18 36H46V60l-3.5-2.6L39 60l-3.5-2.6L32 60l-3.5-2.6L25 60l-3.5-2.6L18 60Z', '#fff8e8') + L('M22 44H42M22 49H36', '#b8a890', 2) + C(48, 21, 3, '#7be08a') + R(14, 19, 18, 5, '#8c7cc0', 2),
  cap: () => P('M24 6C24 0 40 0 40 6C40 14 36 18 36 26H28C28 18 24 14 24 6Z', '#a8582c') + R(12, 26, 40, 12, '#c9743a', 3) + R(12, 38, 40, 5, '#5b2a4a', 1) + E(32, 56, 24, 5, '#b01c42', 'opacity=".25"') + tulisan(32, 59, 'Solo', 'Gabarito', 11, '#b01c42'),
  kapsul: () => C(32, 24, 20, '#cfe8f2') + [[24, 30, '#e84a6a'], [36, 32, '#ffcf3f'], [30, 20, '#5cc0b8'], [42, 24, '#8c6fd0'], [22, 20, '#f59a2f']].map(([x, y, c]) => C(x, y, 5.4, c) + P(`M${x - 5.4} ${y}a5.4 5.4 0 0 0 10.8 0Z`, '#fff', 'opacity=".75"')).join('') + P('M12 40H52L56 60H8Z', '#e4483f') + C(32, 50, 6, '#f5b93a') + L('M28 50H36', '#8a4b12', 2) + R(24, 1, 16, 5, '#e4483f', 2),
  kaset: () => R(4, 14, 56, 38, '#e8743a', 4) + R(9, 18, 46, 20, '#fff6e2', 2) + C(22, 30, 6, '#3a2a22') + C(42, 30, 6, '#3a2a22') + C(22, 30, 2.4, '#fff') + C(42, 30, 2.4, '#fff') + P('M16 52L20 43H44L48 52Z', '#b85320') + tulisan(32, 24.6, 'Ombak Sanur', 'Gochi Hand', 6.6, '#6b3a1e'),
};

/* ---------- Filter dan strip photobooth ---------- */
const FILTER = [['asli', 'Asli', null], ['hangat', 'Hangat', '1.08 .06 0 0 .03 .02 1 .02 0 .015 0 0 .86 0 0'], ['dingin', 'Dingin', '.9 0 .04 0 0 0 1 .04 0 .01 .02 .05 1.1 0 .04'], ['cerah', 'Cerah', '1.14 0 0 0 .03 0 1.14 0 0 .03 0 0 1.14 0 .03'], ['pudar', 'Pudar', '.8 .05 .02 0 .1 .03 .8 .03 0 .1 .03 .05 .76 0 .12'], ['film', 'Film 90-an', '1.05 .08 -.04 0 .02 -.02 1.02 .06 0 .01 .02 .06 .82 0 .08'], ['bw', 'Hitam putih', '.34 .62 .12 0 -.02 .34 .62 .12 0 -.02 .34 .62 .12 0 -.02'], ['sepia', 'Sepia', '.42 .72 .18 0 0 .35 .64 .16 0 0 .26 .5 .13 0 0'], ['merah', 'Merah muda', '1.04 .08 .06 0 .06 .02 .88 .06 0 .04 .06 .06 .94 0 .07'], ['kontras', 'Kontras', '1.34 0 0 0 -.15 0 1.34 0 0 -.15 0 0 1.34 0 -.15'], ['senja', 'Senja', '1.1 .1 0 0 .04 .02 .86 .04 0 .02 .04 .06 .9 0 .08'], ['malam', 'Malam', '.72 .06 .08 0 -.02 .02 .74 .12 0 -.01 .08 .14 1.02 0 .06']];
const BENTUK = { strip4: ['Strip 4 foto', 50, 150], strip3: ['Strip 3 foto', 50, 150], kotak: ['Kotak 2 × 2', 100, 148], enam: ['Kartu 6 foto', 100, 148], polaroid: ['Polaroid', 100, 122] };
const strip = (t, b = 'strip4', fl = 'asli', kota = t.judul) => {
  const [, w, h] = BENTUK[b], [a, m, j] = t.sl[0], kaki = b === 'polaroid' ? 22 : 24, sl = t.k.q, f = fl === 'asli' ? '' : `filter="url(#fl-${fl})"`;
  const q = { strip4: [0, 1, 2, 3].map(i => [5, 5 + i * 30.4, 40, 28.4]), strip3: [0, 1, 2].map(i => [5, 5 + i * 40.6, 40, 38.4]), kotak: [0, 1, 2, 3].map(i => [6 + i % 2 * 45, 6 + (i >> 1) * 58.6, 43, 56]), enam: [0, 1, 2, 3, 1, 0].map((_, i) => [6 + i % 2 * 45, 6 + (i >> 1) * 39, 43, 37]), polaroid: [[6, 6, 88, 90]] }[b];
  return `<svg class="strip" viewBox="0 0 ${w} ${h}" role="img" aria-label="${BENTUK[b][0]} tema ${lolos(t.nama)}">` + R(0, 0, w, h, a) + (j === 'polos' ? '' : T('scale(1.9)', R(0, 0, w / 1.9, h / 1.9, motif(a, m, j), 0, 'opacity=".6"'))) + q.map(([x, y, p, l], i) => R(x - 1.1, y - 1.1, p + 2.2, l + 2.2, '#fff', .8) + `<use href="#ad-pose${[1, 2, 3, 4, 2, 1][b === 'polaroid' ? 3 : i]}" x="${x}" y="${n2(y)}" width="${p}" height="${n2(l)}" ${f}/>`).join('') + R(w * .08, h - kaki + 3.2, w * .84, kaki - 6.4, sl, 3) + tulisan(w / 2, h - kaki + 11.2, kota, t.h[0], pas(kota, t.h[0], w * .74, w > 60 ? 9.4 : 8.6), /^#f|^#9b/i.test(t.k.i) && !/^#[012345]/.test(sl) ? '#4a2430' : t.k.i) + tulisan(w / 2, h - 5.4, '12 Juni 2026', 'Figtree', w > 60 ? 3.6 : 3, /^#[012345]/.test(sl) ? '#fff' : '#6b5a5f') + stiker(t.s[0], w * .9, h - kaki + 1, w > 60 ? 17 : 13, 10) + stiker(t.s[1], w * .12, 7, w > 60 ? 15 : 11, -10) + '</svg>';
};
const filterDef = () => FILTER.slice(1).map(([i, , m]) => `<filter id="fl-${i}" color-interpolation-filters="sRGB" x="0" y="0" width="1" height="1"><feColorMatrix values="${m} 0 0 0 1 0"/></filter>`).join('');

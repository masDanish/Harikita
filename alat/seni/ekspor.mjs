/* Menulis semua gambar ke assets/seni/seni.json. Jalankan: node alat/seni/ekspor.mjs */
import fs from 'fs'; import path from 'path'; import { fileURLToPath } from 'url';
const sini = path.dirname(fileURLToPath(import.meta.url));
globalThis.document = { createElement: () => ({ getContext: () => ({ measureText: s => ({ width: String(s).length * 50 }) }) }) };
const js = ['dasar.js', 'adegan.js', 'stiker.js', 'kertas.js', 'tema.js', 'halaman.js', 'barang.js', 'stiker2.js', 'tambahan.js'].map(f => fs.readFileSync(path.join(sini, f), 'utf8')).join('\n');
const o = {}; new Function('o', js + '\nObject.assign(o,{S,LT,A,POSE,TEMA,DEF,CAPX,KARTUX,KATAX,PROP,HIASX,PENEMPEL,TALI,MESIN,NAMASTIKER,KELOMPOK,FILTER,TEBAL,UKUR});')(o);
const rapi = s => s.replace(/\s+\/>/g, '/>').replace(/ +>/g, '>').replace(/ transform=""/g, '').replace(/'([^']+)',Figtree,sans-serif/g, '$1').replace(/>\s+</g, '><');
const urut = Object.values(o.KELOMPOK).flatMap(d => d.split(',').map(x => x.split(':')[0]));
/* Stiker tambahan tiap tema, supaya laci stikernya selalu berisi paling sedikit empat. */
const LAGI = 'bintanglaut ombak sandal|gurita lumba kepiting|boots awan teropong|burunghantu siput boots|teh kupu siput|gajah kaktus camar|gitar senter cokelat|bungamatahari lebah kepik|keris joglo topeng|komodo kaktus kendi|topeng monyet kelapa|kendi cabai durian|ayam kendi daun|topeng gong keris|permen balonpesta martabak|nasigoreng cabai cendol|torii sushi lampion|kamera boba headphone|mawar buku foto|camar pulau topi|unta kaktus dompet|salju beruang termometer|liberty burger headphone|kuda peta awan|globe koper pin|keretacepat koper kopi|mobil peta kacamata|pinisi camar teropong|bigben torii|foto tulip pin|buku kompas bungakering|foto kacamata buku|pinisi teropong kelapa|pin foto balonkata|kamera mawar bintang|buku bintang toga|awan donat kupu|mikrofon mesintik topi|foto tiket kilat|kaset motor gitar|headphone kilat roket|mikrofon bulan kaset|bintang awan teropong|pelangi kucing bunga|mawar hati kue|balonkata kacamata boba|mahkota permen pita|masjid surat klepon|bulan lentera koper|balonpesta bintang kado'.split('|');
o.TEMA.forEach((t, i) => { t.s = [...new Set([...t.s, ...LAGI[i].split(' ')])]; const x = t.s.filter(k => !o.S[k]); if (x.length || t.s.length < 4) throw new Error('stiker tema ' + t.nama + ': ' + x); });
const h = {
  stiker: Object.fromEntries(urut.map(k => [k, [o.NAMASTIKER[k][0], o.NAMASTIKER[k][1], rapi(o.S[k]())]])),
  kertas: Object.fromEntries(Object.entries(o.LT).map(([k, f]) => [k, rapi(f())])),
  adegan: Object.fromEntries([...Object.entries(o.A), ...o.POSE.map((p, i) => ['pose' + (i + 1), () => p(['#f3c9d3', '#bfe0ea', '#f7dfa3', '#cfe6c4'][i])])].map(([k, f]) => [k, rapi(f())])),
  cap: Object.fromEntries(Object.entries(o.CAPX).map(([k, s]) => [k, rapi(s)])),
  kartu: Object.fromEntries(Object.entries(o.KARTUX).map(([k, [w, t, s]]) => [k, [w, t, rapi(s)]])),
  kata: o.KATAX, prop: Object.fromEntries(Object.entries(o.PROP).map(([k, [n, x, y, l, f]]) => [k, [n, x, y, l, rapi(f())]])),
  hias: Object.fromEntries(Object.entries(o.HIASX).map(([k, [w, t, s]]) => [k, [w, t, rapi(s)]])),
  tempel: Object.fromEntries(Object.entries(o.PENEMPEL).map(([k, f]) => [k, rapi(f())])), tali: Object.fromEntries(Object.entries(o.TALI).map(([k, f]) => [k, rapi(f())])),
  mesin: Object.fromEntries(Object.entries(o.MESIN).map(([k, f]) => [k, rapi(f())])),
  tema: o.TEMA, filter: o.FILTER.map(([i, n, m]) => [i, n, m ? (m + ' 0 0 0 1 0').split(' ').map(Number) : null]), tebal: o.TEBAL, ukur: o.UKUR,
};
h.def = Object.fromEntries([...o.DEF.values()].map(([k, s]) => [k, rapi(s)]));
const t = JSON.stringify(h); if (/NaN|undefined/.test(t)) throw new Error('ada gambar rusak: ' + t.match(/.{80}(NaN|undefined).{40}/)[0]);
fs.writeFileSync(path.join(sini, '../../assets/seni/seni.json'), t);
console.log(Object.entries(h).map(([k, v]) => `${k} ${Array.isArray(v) ? v.length : Object.keys(v).length}`).join(', '), '|', (t.length / 1024).toFixed(0), 'KB');

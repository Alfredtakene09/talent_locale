// Dessine les propositions d'icônes (grille Android de 108, partie visible 18-90).
// Usage : node design/icones/generer.mjs <dossier de sortie>
import { readFileSync, writeFileSync } from 'node:fs';
const out = process.argv[2];
const logo = 'data:image/png;base64,' + readFileSync(new URL('./fredev-logo.png', import.meta.url)).toString('base64');
const star = (cx, cy, r, fill) => {
  const p = [];
  for (let i = 0; i < 10; i++) {
    const a = -Math.PI / 2 + (i * Math.PI) / 5, q = i % 2 ? r * 0.45 : r;
    p.push(`${(cx + q * Math.cos(a)).toFixed(2)},${(cy + q * Math.sin(a)).toFixed(2)}`);
  }
  return `<polygon points="${p.join(' ')}" fill="${fill}" stroke="${fill}" stroke-width="${r * 0.16}" stroke-linejoin="round"/>`;
};
const gold = '#FFC93C';
export const badge = `<circle cx="69.5" cy="70.5" r="13.4" fill="#7E61F5"/><circle cx="69.5" cy="70.5" r="11.6" fill="#fff"/><image href="${logo}" x="59.6" y="66.3" width="19.8" height="8.4"/>`;
export const options = {
  1: ['Repère', `<path d="M51 74C43 63 34 56 34 46a17 17 0 0 1 34 0c0 10-9 17-17 28z" fill="#fff"/>${star(51, 46, 10.5, gold)}`],
  2: ['Personne étoile', `<circle cx="49" cy="47" r="9.5" fill="#fff"/><path d="M31 73c0-10.500 8-15 18-15s18 4.500 18 15a3 3 0 0 1-3 3H34a3 3 0 0 1-3-3z" fill="#fff"/>${star(66, 38, 8, gold)}`],
  3: ['Mégaphone', `<g transform="rotate(-14 50 52)"><path d="M33 47h10l19-10v32L43 59H33a4 4 0 0 1-4-4v-4a4 4 0 0 1 4-4z" fill="#fff"/><path d="M36 61h7l3 11h-7z" fill="#fff"/></g>${star(69, 39, 6.500, gold)}`],
  4: ['T étoile', `<path d="M33 43h31a3.500 3.500 0 0 1 0 8h-11v23a4 4 0 0 1-9 0V51H33a3.500 3.500 0 0 1 0-8z" fill="#fff"/>${star(65.5, 34.5, 6.500, gold)}`],
  5: ['TL étoile', `<path d="M30 37H47.500M38.750 37V72M57 37V54H69" fill="none" stroke="#fff" stroke-width="6.500" stroke-linecap="round" stroke-linejoin="round"/>${star(68.500, 41, 6.800, gold)}`],
};
const bg = '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset=".15" stop-color="#6366F1"/><stop offset=".85" stop-color="#8B5CF6"/></linearGradient></defs><rect width="108" height="108" fill="url(#g)"/>';
const icon = (k, size, radius) => `<svg width="${size}" height="${size}" viewBox="18 18 72 72" style="border-radius:${radius}">${bg}${options[k][1]}${badge}</svg>`;
writeFileSync(`${out}/planche.html`, `<meta charset="utf-8"><body style="margin:0;background:#fff;font:500 26px Segoe UI,sans-serif;color:#111827"><div style="display:grid;grid-template-columns:repeat(5,300px);gap:20px;padding:30px;text-align:center">${Object.keys(options).map((k) => `<div>${icon(k, 260, '26%')}<div style="margin:16px 0 20px">${k}. ${options[k][0]}</div><div style="display:flex;gap:24px;justify-content:center;align-items:center">${icon(k, 96, '50%')}${icon(k, 56, '26%')}</div></div>`).join('')}</div>`);

// Icône retenue : fichiers lus par « navigateur --screenshot » (voir README).
const chosen = 5;
// Taille fixe en pixels : une fenêtre sans affichage fait au moins 500 px.
const page = (px, view, inner, radius = '0') =>
  `<body style="margin:0;background:transparent"><svg style="display:block;border-radius:${radius}" width="${px}" height="${px}" viewBox="${view}">${inner}</svg>`;
writeFileSync(`${out}/premier-plan-432.html`, page(432, '0 0 108 108', options[chosen][1] + badge));
for (const px of [48, 72, 96, 144, 192]) {
  writeFileSync(`${out}/complete-${px}.html`, page(px, '18 18 72 72', bg + options[chosen][1] + badge, '20%'));
}

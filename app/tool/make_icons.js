// Renders the app icon and launch images into assets/icon, from one drawing of a small floor
// plan. Needs Node with Playwright: node tool/make_icons.js assets/icon
// Then: dart run flutter_launcher_icons && dart run flutter_native_splash:create
const { chromium } = require('playwright');
const out = process.argv[2];

// A 3x3 plan, 600 units wide, centred on (0,0). Three rooms; the victim and one suspect share one.
const plan = `
  <g>
    <rect x="-300" y="-300" width="400" height="200" fill="#B2DDA8"/>
    <path d="M100 -300 H300 V300 H100 V100 H-100 V-100 H100 Z" fill="#A5D0F0"/>
    <path d="M-300 -100 H-100 V100 H100 V300 H-300 Z" fill="#F6B7C5"/>
    <g stroke="#15171B" stroke-width="32" stroke-linecap="square" fill="none">
      <rect x="-300" y="-300" width="600" height="600"/>
      <path d="M-300 -100 H100 V-300"/>
      <path d="M-100 -100 V100 H100 V300"/>
    </g>
    <circle cx="200" cy="-200" r="66" fill="#1F5FB8" stroke="#fff" stroke-width="12"/>
    <circle cx="-200" cy="0" r="62" fill="#fff" stroke="#15171B" stroke-width="20"/>
    <circle cx="0" cy="200" r="66" fill="#BE2F74" stroke="#fff" stroke-width="12"/>
  </g>`;

const svg = (size, scale, bg) => `<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="${-size / 2} ${-size / 2} ${size} ${size}">
  ${bg ? `<rect x="${-size / 2}" y="${-size / 2}" width="${size}" height="${size}" fill="${bg}"/>` : ''}
  <g transform="scale(${scale})">${plan}</g></svg>`;

(async () => {
  const b = await chromium.launch();
  for (const [name, size, scale, bg] of [
    ['icon', 1024, 1.05, '#FFD21F'],        // full-bleed, for iOS and old Android
    ['foreground', 1024, 1.1, null],        // adaptive icon foreground, inset by the generator
    ['splash', 512, 0.62, null],            // centred on the launch screen
    ['splash_android12', 1152, 0.84, null], // must fit a 768 px circle
  ]) {
    const p = await b.newPage({ viewport: { width: size, height: size }, deviceScaleFactor: 1 });
    await p.setContent(`<style>*{margin:0}html,body{background:transparent}</style>${svg(size, scale, bg)}`);
    await p.screenshot({ path: `${out}/${name}.png`, omitBackground: !bg });
    await p.close();
  }
  await b.close();
})();

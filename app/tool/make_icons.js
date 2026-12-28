// Renders the app icon and launch images into assets/icon, from one drawing of a small floor
// plan. Needs Node with Playwright: node tool/make_icons.js assets/icon
// Then: dart run flutter_launcher_icons && dart run flutter_native_splash:create
const { chromium } = require('playwright');
const out = process.argv[2];

// A 3x3 plan, 600 units wide, centred on (0,0). Three rooms; the victim and one suspect share one.
const plan = `
  <g>
    <rect x="-300" y="-300" width="600" height="600" rx="64" fill="#2A2230"/>
    <clipPath id="c"><rect x="-282" y="-282" width="564" height="564" rx="48"/></clipPath>
    <g clip-path="url(#c)">
      <rect x="-300" y="-300" width="400" height="200" fill="#CDDFBE"/>
      <rect x="100" y="-300" width="200" height="600" fill="#BFD7E8"/>
      <rect x="-100" y="-100" width="200" height="200" fill="#BFD7E8"/>
      <rect x="-300" y="-100" width="200" height="400" fill="#E8C8CF"/>
      <rect x="-100" y="100" width="200" height="200" fill="#E8C8CF"/>
    </g>
    <g stroke="#2A2230" stroke-width="26" stroke-linecap="round" fill="none">
      <path d="M-290 -100 H100 V-290"/>
      <path d="M-100 -100 V100 H100 V290"/>
    </g>
    <circle cx="200" cy="-200" r="66" fill="#2A74A8" stroke="#fff" stroke-width="10"/>
    <circle cx="-200" cy="0" r="66" fill="#4B4756" stroke="#fff" stroke-width="10" stroke-dasharray="20 14"/>
    <circle cx="0" cy="200" r="84" fill="#E3B55A"/>
    <circle cx="0" cy="200" r="66" fill="#C2402F" stroke="#fff" stroke-width="10"/>
  </g>`;

const svg = (size, scale, bg) => `<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="${-size / 2} ${-size / 2} ${size} ${size}">
  ${bg ? `<rect x="${-size / 2}" y="${-size / 2}" width="${size}" height="${size}" fill="${bg}"/>` : ''}
  <g transform="scale(${scale})">${plan}</g></svg>`;

(async () => {
  const b = await chromium.launch();
  for (const [name, size, scale, bg] of [
    ['icon', 1024, 1.12, '#1C1824'],        // full-bleed, for iOS and old Android
    ['foreground', 1024, 1.2, null],        // adaptive icon foreground, inset by the generator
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

// Renders the pictures of the repository's README from the screenshots of the app:
// the banner (docs/vitrine.png) and the gallery (docs/captures/*.png).
//
//   node tool/make_showcase.js <folder of screenshots> <output folder>
//
// The screenshots come from test/screenshots_test.dart; tool/update_showcase.sh runs both steps.
// Needs Node with Playwright.
const fs = require('fs');
const os = require('os');
const path = require('path');
const { chromium } = require('playwright');

const [shots, out] = process.argv.slice(2).map((p) => path.resolve(p));
if (!shots || !out) {
  console.error('usage: node tool/make_showcase.js <folder of screenshots> <output folder>');
  process.exit(2);
}
const assets = path.resolve(__dirname, '..', 'assets');
const url = (file) => 'file://' + file;
const shot = (name) => url(path.join(shots, name + '.png'));

// The gallery: file name in docs/captures, screenshot it comes from, width in CSS pixels.
const gallery = [
  ['accueil', 'pixel-home', 412],
  ['enquete', 'pixel-game', 412],
  ['temoignage', 'pixel-game-clue', 412],
  ['liste', 'pixel-game-list', 412],
  ['notes', 'pixel-notes', 412],
  ['accusation', 'pixel-accusation', 412],
  ['verdict', 'pixel-solved', 412],
  ['nuit', 'night-game', 412],
  ['tablette', 'tablet-game', 1180],
];
// The three screens of the banner, left to right.
const banner = ['pixel-home', 'pixel-game-clue', 'pixel-solved'];

const fonts = `
  @font-face { font-family: Franklin; font-weight: 800;
    src: url(${url(path.join(assets, 'fonts/LibreFranklin-ExtraBold.ttf'))}); }
  @font-face { font-family: Franklin; font-weight: 400;
    src: url(${url(path.join(assets, 'fonts/LibreFranklin-Regular.ttf'))}); }`;

const bannerHtml = `<!doctype html><meta charset="utf-8"><style>${fonts}
  * { margin: 0; box-sizing: border-box; }
  body { width: 1280px; height: 600px; overflow: hidden; background: #FFD21F; position: relative;
    font: 400 26px/1.4 Franklin; color: #15171B; }
  .text { position: absolute; left: 72px; bottom: 64px; width: 460px; }
  h1 { font-weight: 800; font-size: 92px; line-height: .95; letter-spacing: -2.5px; }
  p { margin-top: 22px; }
  .phone { position: absolute; top: 56px; width: 220px; border-radius: 22px;
    border: 6px solid #15171B; display: block; }
</style>
<div class="text">
  <h1>Sans<br>Alibi</h1>
  <p>Une maison, une victime, un seul coupable. 30 affaires, puis d’autres à volonté, sur Android et iPhone.</p>
</div>
<img class="phone" style="left: 540px" src="${shot(banner[0])}">
<img class="phone" style="left: 780px" src="${shot(banner[1])}">
<img class="phone" style="left: 1020px" src="${shot(banner[2])}">`;

const captureHtml = (name, width) => `<!doctype html><style>
  * { margin: 0; } html, body { background: transparent; }
  img { display: block; width: ${width}px; border: 1px solid #868B95; border-radius: ${width > 600 ? 16 : 24}px; }
</style><img src="${shot(name)}">`;

(async () => {
  for (const name of new Set([...banner, ...gallery.map((g) => g[1])])) {
    if (!fs.existsSync(path.join(shots, name + '.png'))) {
      console.error(`missing screenshot: ${name}.png in ${shots}`);
      process.exit(1);
    }
  }
  fs.mkdirSync(path.join(out, 'captures'), { recursive: true });
  const work = fs.mkdtempSync(path.join(os.tmpdir(), 'showcase-'));
  const browser = await chromium.launch();
  const render = async (html, file, viewport, scale, element) => {
    const page = await browser.newPage({ viewport, deviceScaleFactor: scale });
    const source = path.join(work, 'page.html');
    fs.writeFileSync(source, html);
    await page.goto(url(source));
    await page.evaluate(() => document.fonts.ready);
    const target = element ? page.locator(element) : page;
    await target.screenshot({ path: file, omitBackground: Boolean(element) });
    await page.close();
  };
  await render(bannerHtml, path.join(out, 'vitrine.png'), { width: 1280, height: 600 }, 1.5);
  for (const [file, name, width] of gallery) {
    const scale = width > 600 ? 1 : 1.25;
    await render(captureHtml(name, width), path.join(out, 'captures', file + '.png'),
      { width, height: 1000 }, scale, 'img');
  }
  await browser.close();
  fs.rmSync(work, { recursive: true });
  console.log(`wrote ${path.join(out, 'vitrine.png')} and ${gallery.length} captures`);
})();

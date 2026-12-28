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
  ['accusation', 'pixel-accusation', 412],
  ['tablette', 'tablet-game', 1180],
];
// The three screens of the banner, left to right.
const banner = ['pixel-home', 'pixel-game-clue', 'pixel-solved'];

const fonts = `
  @font-face { font-family: Playfair; font-weight: 800;
    src: url(${url(path.join(assets, 'fonts/PlayfairDisplay-ExtraBold.ttf'))}); }
  @font-face { font-family: Inter; font-weight: 500;
    src: url(${url(path.join(assets, 'fonts/Inter-Medium.ttf'))}); }
  @font-face { font-family: Inter; font-weight: 600;
    src: url(${url(path.join(assets, 'fonts/Inter-SemiBold.ttf'))}); }`;

const bannerHtml = `<!doctype html><meta charset="utf-8"><style>${fonts}
  * { margin: 0; box-sizing: border-box; }
  body { width: 1280px; height: 600px; overflow: hidden; background: #15121B; position: relative;
    font-family: Inter; color: #F4EDDF; }
  body::before { content: ''; position: absolute; inset: 0;
    background: radial-gradient(620px 420px at 78% 46%, rgba(227, 181, 90, .20), transparent 70%),
      radial-gradient(520px 380px at 8% 108%, rgba(191, 215, 232, .10), transparent 70%); }
  .text { position: absolute; left: 76px; top: 112px; width: 500px; }
  .icon { width: 92px; height: 92px; border-radius: 22px; display: block;
    box-shadow: 0 10px 30px rgba(0, 0, 0, .45); }
  h1 { font-family: Playfair; font-weight: 800; font-size: 88px; line-height: 1; margin-top: 30px;
    letter-spacing: -1px; }
  p { font-size: 25px; line-height: 1.35; font-weight: 500; color: #A9A1B8; margin-top: 18px; }
  ul { list-style: none; padding: 0; margin-top: 34px; display: flex; flex-wrap: wrap; gap: 10px; }
  li { font-size: 16px; font-weight: 600; color: #E3B55A; border: 1.5px solid rgba(227, 181, 90, .45);
    border-radius: 999px; padding: 8px 16px; }
  .phone { position: absolute; width: 208px; border-radius: 26px; border: 5px solid #2B2637;
    box-shadow: 0 24px 50px rgba(0, 0, 0, .55); display: block; }
</style>
<div class="text">
  <img class="icon" src="${url(path.join(assets, 'icon/icon.png'))}">
  <h1>Sans Alibi</h1>
  <p>Une maison, une victime,<br>un seul coupable.</p>
  <ul><li>30 affaires</li><li>Android et iPhone</li><li>Hors ligne, sans publicité</li></ul>
</div>
<img class="phone" style="left: 588px; top: 96px; transform: rotate(-4deg)" src="${shot(banner[0])}">
<img class="phone" style="left: 812px; top: 58px" src="${shot(banner[1])}">
<img class="phone" style="left: 1036px; top: 96px; transform: rotate(4deg)" src="${shot(banner[2])}">`;

const captureHtml = (name, width) => `<!doctype html><style>
  * { margin: 0; } html, body { background: transparent; }
  img { display: block; width: ${width}px; border-radius: ${width > 600 ? 22 : 30}px; }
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

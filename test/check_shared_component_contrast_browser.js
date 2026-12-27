// Shared Chulapa components (navbar, hero, previous/next links, footer and table
// headers) choose their own text colors, so every skin must reach 4.5:1 on
// them. Explicit colors set by a third-party skin are kept for identity and
// recorded in skin-contrast-identity.json as floors that must not degrade.
const sass = require("./browser/node_modules/sass"),
  fs = require("fs");
const { chromium } = require("./browser/node_modules/playwright");
const assert = require("node:assert/strict");
const identity = require("./skin-contrast-identity.json");
const root = require("path").resolve(__dirname, "..");
const floors = identity.sharedComponentExceptions ?? {};
const report = process.argv.includes("--report");

const markup = `
<nav class="navbar navbar-expand navbar-chulapa"><a id="nav-brand" class="navbar-brand" href="#home">Brand</a>
  <div class="navbar-nav"><a id="nav-link" class="nav-link" href="#about">About</a></div></nav>
<header class="d-flex align-items-center hero-chulapa"><div class="container-lg py-4">
  <h1 id="hero-title">Hero title</h1><hr><p id="hero-subtitle" class="chulapa-subtitle">Subtitle</p>
</div></header>
<main class="container-lg">
  <table class="table"><thead><tr><th id="table-head">Header</th></tr></thead><tbody><tr><td>Cell</td></tr></tbody></table>
  <nav aria-label="Adjacent pages" class="container-lg chulapa-pagination chulapa-post-nav">
    <ul class="col-lg-8 offset-lg-2 pagination chulapa-pagination-round px-0">
      <li class="page-item text-left"><a id="post-nav" class="page-link border-0" href="#prev" rel="prev">
        <span class="chulapa-post-nav-arrow" aria-hidden="true"></span><span class="chulapa-post-nav-title">Previous post</span></a></li>
    </ul>
  </nav>
</main>
<footer class="footer-chulapa text-center mt-0 pt-3"><div class="container">
  <p id="footer-text">Footer text</p>
  <p class="small"><span id="footer-attribution">Powered by <a id="footer-link" href="#chulapa">Chulapa</a></span></p>
</div></footer>`;

// [id, states] pairs. Static text has no interaction state.
const targets = [
  ["nav-brand", ["normal"]],
  ["nav-link", ["normal", "hover"]],
  ["hero-title", ["normal"]],
  ["hero-subtitle", ["normal"]],
  ["table-head", ["normal"]],
  ["post-nav", ["normal", "hover"]],
  ["footer-text", ["normal"]],
  ["footer-link", ["normal", "hover", "focus"]],
];

(async () => {
  const browser = await chromium.launch({
    executablePath: process.env.CHULAPA_CHROMIUM,
    headless: true,
    args: ["--no-sandbox"],
  });
  const page = await browser.newPage();
  await page.route("**/*", (r) => r.abort());
  let failures = [];
  let checked = 0;
  let below = 0;
  try {
    for (const f of fs
      .readdirSync(root + "/_sass/skins")
      .filter((f) => f.endsWith(".scss") && f !== "dark-bg.scss")) {
      const skin = f.slice(0, -5);
      const css = sass
        .compileString(
          `@import "skins/${skin}"; @import "bootstrap/bootstrap"; @import "chulapa-master";`,
          { loadPaths: [root + "/_sass"], logger: { warn() {}, debug() {} } },
        )
        .css.replace(/^@import[^\n]+$/gm, "")
        // Measure the settled state, not a transition frame.
        .concat("*{transition:none!important}");
      for (const width of [390, 1280]) {
        await page.setViewportSize({ width, height: 900 });
        await page.setContent(`<style>${css}</style>${markup}`);
        for (const [id, states] of targets) {
          const el = page.locator(`#${id}`);
          for (const state of states) {
            await page.mouse.move(0, 0);
            await page.evaluate(() => document.activeElement?.blur());
            if (state === "hover") await el.hover();
            if (state === "focus") await el.focus();
            const ratio = await el.evaluate((node) => {
              const channels = (v) => v.match(/[\d.]+/g).map(Number);
              const lum = (c) =>
                c
                  .slice(0, 3)
                  .map((x) => x / 255)
                  .map((x) => (x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4))
                  .reduce((s, x, i) => s + x * [0.2126, 0.7152, 0.0722][i], 0);
              // Composite translucent layers from the page up to the element.
              const chain = [];
              for (let n = node; n; n = n.parentElement) chain.unshift(n);
              let bg = [255, 255, 255];
              for (const n of chain) {
                const [r, g, b, a = 1] = channels(getComputedStyle(n).backgroundColor);
                bg = [r, g, b].map((x, i) => x * a + bg[i] * (1 - a));
              }
              const [r, g, b, a = 1] = channels(getComputedStyle(node).color);
              const fg = [r, g, b].map((x, i) => x * a + bg[i] * (1 - a));
              const l1 = lum(fg), l2 = lum(bg);
              return (Math.max(l1, l2) + 0.05) / (Math.min(l1, l2) + 0.05);
            });
            checked++;
            const key = `${skin}/${id}/${state}`;
            const floor = floors[key];
            const minimum = floor ?? 4.5;
            if (ratio < 4.5) below++;
            if (report && ratio < 4.5) console.log(`${key}@${width}: ${ratio.toFixed(4)}`);
            if (ratio + 1e-6 < minimum) failures.push(`${key}@${width}: ${ratio.toFixed(2)}; minimum ${minimum}`);
          }
        }
      }
    }
    if (!report) assert.deepEqual(failures, [], failures.join("\n"));
    console.log(
      `${checked} shared component states checked; ${below} below 4.5:1, all at or above their recorded third-party floors.`,
    );
  } finally {
    await browser.close();
  }
})().catch((error) => {
  console.error(error.message ?? error);
  process.exitCode = 1;
});

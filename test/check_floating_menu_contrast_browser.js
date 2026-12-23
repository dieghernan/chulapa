// The floating menu belongs to Chulapa, so in every skin its links must reach
// 4.5:1 over the hover fill, by mouse and by keyboard, and its button's icon and
// border must reach 3:1 against the button.
const sass = require("./browser/node_modules/sass"),
  fs = require("fs");
const { chromium } = require("./browser/node_modules/playwright");
const assert = require("node:assert/strict");
const root = require("path").resolve(__dirname, "..");

const markup = `
<div class="navbar-chulapa-fab">
  <button type="button" id="button" class="navbar-chulapa-fab-button navbar-toggler p-1 m-0 text-center d-flex" aria-expanded="true">
    <span id="icon" class="navbar-toggler-icon m-auto">&nbsp;</span></button>
  <div class="navbar-chulapa-fab-background">&nbsp;</div>
  <nav class="navbar-chulapa-fab-nav"><ul class="navbar-nav text-center py-1">
    <li class="nav-item"><a id="brand" class="nav-link px-3 navbar-brand" href="#brand">Brand</a></li>
    <li class="nav-item"><a id="link" class="nav-link px-3 py-1" href="#link">Link</a></li>
    <li class="nav-item"><a id="current" class="nav-link px-3 py-1 active font-weight-bold" href="#current">Current</a></li>
    <li class="nav-item dropdown show"><button type="button" id="group" class="nav-link dropdown-toggle px-3 py-1">Group</button>
      <div class="dropdown-menu show position-static"><a id="child" class="dropdown-item nav-link d-block px-3 small" href="#child">Child</a>
      <a id="child-current" class="dropdown-item nav-link d-block px-3 small active font-weight-bold" href="#child2">Current child</a></div></li>
    <li class="nav-item dropdown chulapa-theme-selector"><button type="button" id="theme" class="nav-link dropdown-toggle chulapa-theme-toggle">Theme</button></li>
  </ul></nav>
</div>`;
const links = ["brand", "link", "current", "group", "child", "child-current", "theme"];

(async () => {
  const browser = await chromium.launch({
    executablePath: process.env.CHULAPA_CHROMIUM,
    headless: true,
    args: ["--no-sandbox"],
  });
  const failures = [];
  let checked = 0;
  const check = (key, ratio, minimum) => {
    checked++;
    if (!(ratio >= minimum)) failures.push(`${key}: ${ratio.toFixed(2)}; minimum ${minimum}`);
  };
  try {
    const skins = fs
      .readdirSync(root + "/_sass/skins")
      .filter((f) => f.endsWith(".scss") && f !== "dark-bg.scss");
    const checkSkin = async (page, file) => {
      const skin = file.slice(0, -5);
      const css = sass
        .compileString(
          `@import "skins/${skin}"; @import "bootstrap/bootstrap"; @import "chulapa-master";`,
          { loadPaths: [root + "/_sass"], logger: { warn() {}, debug() {} } },
        )
        .css.replace(/^@import[^\n]+$/gm, "")
        .concat("*,*::before,*::after{transition:none!important}");
      await page.setContent(`<style>${css}</style>${markup}`);
      await page.evaluate(() => {
        const parse = (v) => v.match(/[\d.]+/g).map(Number);
        const over = ([r, g, b, a = 1], bg) => [r, g, b].map((x, i) => x * a + bg[i] * (1 - a));
        const lum = (c) =>
          c
            .map((x) => x / 255)
            .map((x) => (x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4))
            .reduce((s, x, i) => s + x * [0.2126, 0.7152, 0.0722][i], 0);
        window.contrast = (fg, bg) => {
          const base = over(parse(bg), [255, 255, 255]);
          const [a, b] = [lum(over(parse(fg), base)), lum(base)];
          return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
        };
      });
      const button = await page.evaluate(() => {
        const style = getComputedStyle(document.getElementById("button"));
        const bars = getComputedStyle(document.getElementById("icon"), "::before");
        return {
          width: parseFloat(style.borderTopWidth),
          style: style.borderTopStyle,
          border: contrast(style.borderTopColor, style.backgroundColor),
          icon: contrast(bars.backgroundColor, style.backgroundColor),
        };
      });
      assert.ok(button.width >= 1 && button.style !== "none", `${skin}: no button border`);
      check(`${skin}/button-border`, button.border, 3);
      check(`${skin}/button-icon`, button.icon, 3);
      for (const id of links) {
        for (const state of ["hover", "keyboard focus"]) {
          await page.mouse.move(0, 0);
          await page.evaluate(() => document.activeElement?.blur());
          const link = page.locator(`#${id}`);
          if (state === "hover") await link.hover();
          else {
            // Keyboard modality makes :focus-visible match a scripted focus.
            await page.keyboard.press("Shift");
            await link.focus();
          }
          const result = await link.evaluate((node) => {
            const style = getComputedStyle(node);
            const fill = style.backgroundImage.match(/rgba?\([^)]*\)/g)?.pop();
            return { fill, x: style.backgroundPositionX, ratio: fill ? contrast(style.color, fill) : 0 };
          });
          assert.equal(result.x, "100%", `${skin}/${id}/${state}: the fill did not sweep in`);
          check(`${skin}/${id}/${state}`, result.ratio, 4.5);
        }
      }
    };
    await Promise.all(
      Array.from({ length: 4 }, async () => {
        const context = await browser.newContext({ viewport: { width: 390, height: 900 } });
        const page = await context.newPage();
        await page.route("**/*", (r) => r.abort());
        while (skins.length) await checkSkin(page, skins.shift());
      }),
    );
    assert.deepEqual(failures, [], failures.join("\n"));
    console.log(`${checked} floating menu states checked in every skin.`);
  } finally {
    await browser.close();
  }
})().catch((error) => {
  console.error(error.message ?? error);
  process.exitCode = 1;
});

// Hero and splash headers with a photo put white text over the photo and a
// light overlay. On a white photo, the text halo alone must keep 90% of the
// pixels next to the glyphs at 3:1 or more (large text) for the title and the
// subtitle, at 390px and 1280px, in every skin. Measurement ported from
// dieghernan/chulapa2#220.
const sass = require("./browser/node_modules/sass"),
  fs = require("fs");
const { chromium } = require("./browser/node_modules/playwright");
const root = require("path").resolve(__dirname, "..");
const report = process.argv.includes("--report");

// A white PNG, so the overlay is the only thing darkening the photo.
const white = "data:image/svg+xml," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="9"><rect width="16" height="9" fill="#fff"/></svg>');
const header = (type) => `
<header class="d-flex align-items-center ${type}-chulapa-image" style="background-image: linear-gradient(rgba(0, 0, 0, 0.15), rgba(0, 0, 0, 0.7)), url('${white}')">
  <div class="container-lg py-4">
    <h1 id="${type}-title" class="p-name">A title over a light photo</h1>
    <hr class="my-3">
    <p id="${type}-subtitle" class="chulapa-subtitle p-summary">A subtitle over a light photo</p>
  </div>
</header>`;

async function haloContrast(page, id) {
  const node = page.locator(`#${id}`);
  const box = await node.boundingBox();
  const capture = async (style) => {
    await node.evaluate((element, css) => element.setAttribute("style", css), style);
    return (await page.screenshot({ clip: box, animations: "disabled" })).toString("base64");
  };
  const behind = await capture("color: transparent !important; text-shadow: none !important");
  const glyphs = await capture("color: red !important; text-shadow: none !important");
  const halo = await capture("color: transparent !important");
  await node.evaluate((element) => element.removeAttribute("style"));
  return page.evaluate(async ([behind, glyphs, halo]) => {
    const read = async (data) => {
      const bitmap = await createImageBitmap(await (await fetch(`data:image/png;base64,${data}`)).blob());
      const context = new OffscreenCanvas(bitmap.width, bitmap.height).getContext("2d");
      context.drawImage(bitmap, 0, 0);
      return { width: bitmap.width, height: bitmap.height, data: context.getImageData(0, 0, bitmap.width, bitmap.height).data };
    };
    const [a, b, c] = await Promise.all([behind, glyphs, halo].map(read));
    const { width, height } = a;
    const isGlyph = new Uint8Array(width * height);
    for (let p = 0; p < width * height; p++) {
      const i = p * 4;
      isGlyph[p] = Math.abs(b.data[i] - a.data[i]) + Math.abs(b.data[i + 1] - a.data[i + 1]) + Math.abs(b.data[i + 2] - a.data[i + 2]) > 60;
    }
    const channel = (value) => {
      value /= 255;
      return value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4;
    };
    const radius = 3;
    const ratios = [];
    for (let y = 0; y < height; y++) {
      for (let x = 0; x < width; x++) {
        if (isGlyph[y * width + x]) continue;
        let near = false;
        for (let dy = -radius; dy <= radius && !near; dy++) {
          for (let dx = -radius; dx <= radius && !near; dx++) {
            const yy = y + dy, xx = x + dx;
            near = yy >= 0 && yy < height && xx >= 0 && xx < width && isGlyph[yy * width + xx] === 1;
          }
        }
        if (!near) continue;
        const i = (y * width + x) * 4;
        const luminance = 0.2126 * channel(c.data[i]) + 0.7152 * channel(c.data[i + 1]) + 0.0722 * channel(c.data[i + 2]);
        ratios.push(1.05 / (luminance + 0.05));
      }
    }
    ratios.sort((first, second) => first - second);
    return ratios[Math.floor(ratios.length * 0.1)];
  }, [behind, glyphs, halo]);
}

(async () => {
  const browser = await chromium.launch({ executablePath: process.env.CHULAPA_CHROMIUM, headless: true, args: ["--no-sandbox"] });
  const page = await browser.newPage({ deviceScaleFactor: 1 });
  await page.route(/^https?:/, (route) => route.abort());
  const failures = [];
  let checked = 0;
  try {
    const skins = fs.readdirSync(root + "/_sass/skins").filter((f) => f.endsWith(".scss") && f !== "dark-bg.scss").map((f) => f.slice(0, -5));
    for (const skin of skins) {
      const css = sass.compileString(`@import "skins/${skin}"; @import "bootstrap/bootstrap"; @import "chulapa-master";`, {
        loadPaths: [root + "/_sass"], logger: { warn() {}, debug() {} },
      }).css.replace(/^@import[^\n]+$/gm, "");
      for (const width of [390, 1280]) {
        await page.setViewportSize({ width, height: 900 });
        // One header per page: the splash fills the viewport.
        for (const type of ["hero", "splash"]) {
          await page.setContent(`<!doctype html><html><head><style>${css}</style></head><body>${header(type)}</body></html>`);
          for (const id of [`${type}-title`, `${type}-subtitle`]) {
            const ratio = await haloContrast(page, id);
            checked++;
            if (report) console.log(`${skin} ${width}px ${id}: ${ratio.toFixed(2)}`);
            if (!(ratio >= 3)) failures.push(`${skin} ${width}px ${id}: ${ratio.toFixed(2)}:1`);
          }
        }
      }
    }
  } finally {
    await browser.close();
  }
  if (failures.length) {
    console.error(`Photo header text below 3:1 on a white photo:\n${failures.join("\n")}`);
    process.exit(1);
  }
  console.log(`Photo header halo passed: ${checked} title and subtitle measurements at 3:1 or more on a white photo.`);
})();

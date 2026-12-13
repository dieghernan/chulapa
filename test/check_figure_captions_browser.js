// Run after check_figure_captions.rb OUTPUT: node test/check_figure_captions_browser.js OUTPUT
// Each caption starts at its image's left edge, takes the image's width (or a
// readable minimum under a narrow image) and sits below it, at 390, 1280 and
// 1920 pixels. Nothing overflows the column.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {chromium} = require('playwright');
const root = path.resolve(process.argv[2]);
(async () => {
  const browser = await chromium.launch({headless: true, ...(process.env.CHULAPA_BROWSER_EXECUTABLE ? {executablePath: process.env.CHULAPA_BROWSER_EXECUTABLE} : {})});
  try {
    const page = await browser.newPage();
    await page.route('**/*', route => {
      const url = new URL(route.request().url());
      const file = url.hostname === 'fixture.localhost' && path.join(root, url.pathname);
      return file && fs.existsSync(file) && fs.statSync(file).isFile() ? route.fulfill({path: file}) : route.abort();
    });
    for (const width of [390, 1280, 1920]) {
      await page.setViewportSize({width, height: 900});
      await page.goto('http://fixture.localhost/captions.html');
      const figures = await page.evaluate(() => {
        const column = document.querySelector('.e-content').getBoundingClientRect();
        return [...document.querySelectorAll('.e-content figure.chulapa-figure')].map(figure => {
          const box = node => node.getBoundingClientRect();
          const [image, caption, outer] = [box(figure.querySelector('img')), box(figure.querySelector('figcaption')), box(figure)];
          return {
            alt: figure.querySelector('img').alt,
            natural: figure.querySelector('img').naturalWidth,
            image: {left: image.left, width: image.width, bottom: image.bottom},
            caption: {left: caption.left, width: caption.width, top: caption.top},
            figure: {left: outer.left, right: outer.right, width: outer.width},
            column: {left: column.left, right: column.right, width: column.width},
            fontSize: parseFloat(getComputedStyle(figure).fontSize)
          };
        });
      });
      assert.equal(figures.length, 4, `${width}px figures`);
      for (const figure of figures) {
        const label = `${width}px ${figure.alt}`;
        const box = Math.min(figure.natural, figure.column.width * 0.95);
        assert.ok(Math.abs(figure.caption.left - figure.figure.left) <= 1, `${label}: caption starts at the figure`);
        assert.ok(Math.abs(figure.image.left - figure.figure.left) <= 1, `${label}: image starts at the figure`);
        assert.ok(figure.figure.width <= figure.column.width * 0.95 + 1, `${label}: figure wider than 95%`);
        assert.ok(figure.figure.left >= figure.column.left - 1 && figure.figure.right <= figure.column.right + 1, `${label}: figure overflows`);
        const minimum = Math.min(20 * figure.fontSize, figure.column.width * 0.95);
        if (figure.natural >= minimum) {
          assert.ok(Math.abs(figure.image.width - box) <= 1, `${label}: image ${figure.image.width} of ${box}`);
          assert.ok(Math.abs(figure.caption.width - figure.image.width) <= 1, `${label}: caption ${figure.caption.width} of image ${figure.image.width}`);
          assert.ok(Math.abs((figure.figure.left + figure.figure.right) / 2 - (figure.column.left + figure.column.right) / 2) <= 1, `${label}: centered`);
        } else {
          assert.equal(figure.image.width, figure.natural, `${label}: narrow image keeps its width`);
          assert.ok(Math.abs(figure.caption.width - minimum) <= 1, `${label}: readable caption ${figure.caption.width} of ${minimum}`);
        }
        const gap = figure.caption.top - figure.image.bottom;
        // Bootstrap's .figure-img leaves half a spacer below the image.
        assert.ok(Math.abs(gap - figure.fontSize / 2) <= 1, `${label}: caption gap ${gap}`);
      }
    }
  } finally {
    await browser.close();
  }
  console.log('Figure captions align with their images at 390, 1280 and 1920 pixels.');
})().catch(error => { console.error(error); process.exit(1); });

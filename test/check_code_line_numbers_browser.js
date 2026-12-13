// Run after build_code_line_numbers_fixtures.rb OUTPUT: node test/check_code_line_numbers_browser.js OUTPUT
// Rouge numbers lines with a table of two pre elements inside the code block,
// and marks lines with .hll. Check that the content table styles do not apply,
// that numbers sit beside their lines, that marks span the line and that the
// copy button leaves the numbers out.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {chromium} = require('playwright');
const root = path.resolve(process.argv[2]);
// Jekyll's highlight tag takes mark_lines from Jekyll 4.
const marking = Number(fs.readFileSync(path.join(root, 'jekyll-version.txt'), 'utf8').split('.')[0]) >= 4;
const code = 'def greet(name):\n    message = f"Hello, {name}"\n    print(message)\n    return message\n\ngreet("world")';
(async () => {
  const browser = await chromium.launch({headless: true, ...(process.env.CHULAPA_BROWSER_EXECUTABLE ? {executablePath: process.env.CHULAPA_BROWSER_EXECUTABLE} : {})});
  try {
    const page = await browser.newPage();
    await page.addInitScript(() => {
      window.copied = [];
      Object.defineProperty(navigator, 'clipboard', {value: {writeText: async text => { window.copied.push(text); }}});
    });
    await page.route('**/*', route => {
      const url = new URL(route.request().url());
      const file = url.hostname === 'fixture.localhost' && path.join(root, url.pathname);
      return file && fs.existsSync(file) && fs.statSync(file).isFile() ? route.fulfill({path: file}) : route.abort();
    });
    for (const fixture of ['default', 'monokai', 'kramdown']) {
      for (const width of [390, 1280]) {
        await page.setViewportSize({width, height: 900});
        await page.goto(`http://fixture.localhost/${fixture}/code.html`);
        const blocks = await page.evaluate(() => {
          const style = node => node && getComputedStyle(node);
          const fenced = document.querySelector('.e-content .highlighter-rouge pre.highlight');
          return [...document.querySelectorAll('.e-content figure.highlight, .e-content .highlighter-rouge')].map(block => {
            const table = block.querySelector('.rouge-table');
            const gutter = block.querySelector('.gutter, .rouge-gutter');
            const cell = block.querySelector('.rouge-table .code, .rouge-table .rouge-code');
            const outer = block.querySelector('pre');
            const result = {
              blockWidth: block.getBoundingClientRect().width,
              overflow: block.scrollWidth - block.clientWidth,
              fencedFont: style(fenced).fontSize,
              marks: [...block.querySelectorAll('.hll')].map(mark => ({
                display: style(mark).display,
                width: mark.getBoundingClientRect().width,
                // The content width of the pre that holds the mark.
                line: (pre => pre.clientWidth - parseFloat(style(pre).paddingLeft) - parseFloat(style(pre).paddingRight))(mark.closest('pre')),
                background: style(mark).backgroundColor,
                pre: style(outer).backgroundColor
              }))
            };
            if (table) {
              const [numbers, lines] = [gutter.querySelector('pre'), cell.querySelector('pre')];
              Object.assign(result, {
                fonts: [style(numbers).fontSize, style(lines).fontSize],
                cellPadding: [style(gutter).paddingTop, style(gutter).paddingLeft, style(cell).paddingTop, style(cell).paddingRight],
                borders: [style(gutter).borderTopWidth, style(cell).borderTopWidth, style(gutter).borderRightWidth],
                prePadding: [style(numbers).padding, style(lines).padding],
                tops: [numbers.getBoundingClientRect().top, lines.getBoundingClientRect().top],
                numbers: numbers.textContent.trim().split('\n'),
                selectable: style(gutter).userSelect
              });
            }
            return result;
          });
        });
        const label = `${fixture} ${width}px`;
        assert.equal(blocks.length, 4, label);
        blocks.forEach((block, index) => {
          const name = `${label} block ${index}`;
          assert.ok(block.overflow <= 1, `${name} overflows`);
          if (block.fonts) {
            assert.deepEqual(block.fonts, [block.fencedFont, block.fencedFont], `${name} font size`);
            assert.deepEqual(block.cellPadding, ['0px', '0px', '0px', '0px'], `${name} cell padding`);
            assert.deepEqual(block.borders.slice(0, 2), ['0px', '0px'], `${name} table borders`);
            assert.equal(block.borders[2], '1px', `${name} gutter rule`);
            assert.deepEqual(block.prePadding, ['0px', '0px'], `${name} nested pre padding`);
            assert.equal(block.tops[0], block.tops[1], `${name} numbers beside lines`);
            assert.deepEqual(block.numbers, ['1', '2', '3', '4', '5', '6'], `${name} numbers`);
            assert.equal(block.selectable, 'none', `${name} selectable numbers`);
          }
          assert.equal(block.marks.length, marking && [2, 3].includes(index) ? 2 : 0, `${name} marks`);
          block.marks.forEach(mark => {
            assert.equal(mark.display, 'block', `${name} mark display`);
            assert.ok(mark.width >= mark.line - 1, `${name} mark spans ${mark.width} of ${mark.line}`);
            assert.notEqual(mark.background, 'rgba(0, 0, 0, 0)', `${name} mark color`);
            assert.notEqual(mark.background, mark.pre, `${name} mark visible`);
          });
        });
        if (marking && fixture === 'default') assert.equal(blocks[2].marks[0].background, 'rgb(255, 255, 204)', 'palette mark color kept');
        await page.evaluate(() => { window.copied = []; });
        for (const button of await page.locator('.btn-chulapa-copy-code').all()) await button.click();
        const copied = await page.evaluate(() => window.copied);
        assert.equal(copied.length, 4, `${label} copy buttons`);
        copied.forEach((text, index) => assert.equal(text.replace(/\r/g, '').trim(), code, `${label} copy ${index}`));
      }
    }
  } finally {
    await browser.close();
  }
  console.log('Code line numbers, marked lines and copy passed.');
})().catch(error => { console.error(error); process.exit(1); });

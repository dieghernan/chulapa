// Offline browser checks of built templates and the maintained JavaScript assets.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const http = require('node:http');
const {chromium} = require('playwright');
const fixtureRoot = path.resolve(process.argv[2]);
const root = path.resolve(__dirname, '..');
const scripts = new Map([
  ['https://cdn.jsdelivr.net/npm/jquery@3.5.1/dist/jquery.slim.min.js', require.resolve('jquery/dist/jquery.slim.min.js')],
  ['https://cdn.jsdelivr.net/npm/popper.js@1.16.1/dist/umd/popper.min.js', require.resolve('popper.js/dist/umd/popper.min.js')],
  ['https://cdn.jsdelivr.net/npm/bootstrap@4.6.2/dist/js/bootstrap.min.js', require.resolve('bootstrap/dist/js/bootstrap.min.js')],
  ['https://cdn.jsdelivr.net/npm/lunr@2.3.9/lunr.min.js', require.resolve('lunr/lunr.min.js')],
  ['https://cdn.jsdelivr.net/npm/fuse.js@7.5.0/dist/fuse.min.mjs', path.join(path.dirname(require.resolve('fuse.js')), 'fuse.min.mjs')],
  ['https://cdn.jsdelivr.net/npm/minisearch@7.2.0/dist/umd/index.js', path.join(path.dirname(require.resolve('minisearch')), '../umd/index.js')]
]);
let current;
async function checkClipboardTooltips(browser) {
  const bundleURL = 'https://cdn.jsdelivr.net/npm/bootstrap@4.6.2/dist/js/bootstrap.bundle.min.js';
  const bundle = fs.readFileSync(require.resolve('bootstrap/dist/js/bootstrap.bundle.min.js'));
  const bundleIntegrity = 'sha384-' + require('node:crypto').createHash('sha384').update(bundle).digest('base64');
  const scriptTags = fs.readFileSync(path.join(root, '_includes/components/scripts.html'), 'utf8').split(/\r?\n/).map(line => line.trim());
  const popperTag = scriptTags.find(line => line.startsWith('<script src="https://cdn.jsdelivr.net/npm/popper.js@'));
  const bootstrapTag = scriptTags.find(line => line.startsWith('<script src="https://cdn.jsdelivr.net/npm/bootstrap@'));
  assert.ok(popperTag && bootstrapTag, 'Separate Popper and Bootstrap script tags must exist');
  for (const prefix of ['', '/project']) for (const width of [390, 1280]) {
    current = path.join(fixtureRoot, `${prefix ? 'subdir' : 'root'}-fusejs`);
    for (const mode of ['separate', 'missing-popper', 'bundle']) {
      const page = await browser.newPage({viewport: {width, height: 844}});
      const errors = [];
      page.on('pageerror', error => errors.push(error.message));
      await page.route('**/*', route => {
        const url = route.request().url();
        if (url.startsWith('http://127.0.0.1:8770')) {
          if (mode !== 'bundle' || !route.request().isNavigationRequest()) return route.continue();
          const fixture = url.endsWith('/demo/classic-navbar.html') ? 'demo/classic-navbar.html' : 'video.html';
          const source = fs.readFileSync(path.join(current, fixture), 'utf8');
          assert.ok(source.includes(popperTag) && source.includes(bootstrapTag), 'Fixture must contain the expected script tags');
          const html = source.replace(popperTag, '')
            .replace(bootstrapTag,
              `<script src="${bundleURL}" integrity="${bundleIntegrity}" crossorigin="anonymous"></script>`);
          return route.fulfill({contentType: 'text/html', body: html});
        }
        if (url === bundleURL) return route.fulfill({body: bundle, contentType: 'text/javascript', headers: {'access-control-allow-origin': '*'}});
        if (mode === 'missing-popper' && url.includes('/popper.js@')) return route.abort();
        return scripts.has(url)
          ? route.fulfill({path: scripts.get(url), contentType: 'text/javascript', headers: {'access-control-allow-origin': '*'}})
          : route.abort();
      });
      await page.addInitScript(() => Object.defineProperty(navigator, 'clipboard', {value: {
        writeText: async text => {
          if (window.rejectCopy) throw new Error('Clipboard permission denied');
          window.copied = text;
        }
      }}));
      try {
        await page.goto(`http://127.0.0.1:8770${prefix}/video.html`);
        assert.equal(await page.evaluate(() => window.jQuery.fn.tooltip.Constructor.VERSION), '4.6.2');
        if (mode === 'bundle') assert.equal(await page.evaluate(() => typeof window.Popper), 'undefined');
        const button = page.locator('.btn-chulapa-copy-code');
        for (const failure of [false, true]) {
          await page.evaluate(value => { window.rejectCopy = value; }, failure);
          await button.focus();
          await page.keyboard.press(failure ? 'Space' : 'Enter');
          const message = failure ? 'Unable to copy code' : 'Copied!';
          await page.waitForFunction(expected => document.querySelector('.btn-chulapa-copy-code').getAttribute('aria-label') === expected, message);
          if (!failure) assert.equal(await page.evaluate(() => window.copied.trim()), "puts 'hello'");
          if (mode === 'missing-popper') {
            assert.equal(await page.locator('.tooltip').count(), 0);
          } else {
            await page.locator('.tooltip.show').waitFor();
            assert.equal(await page.locator('.tooltip.show .tooltip-inner').textContent(), message);
          }
          await page.waitForFunction(() => document.querySelector('.btn-chulapa-copy-code').getAttribute('aria-label') === 'Copy code to clipboard' && !document.querySelector('.tooltip.show'));
          assert.equal(await button.isEnabled(), true);
        }
        assert.deepEqual(errors, [], `${prefix || '/'}/${width}/${mode}: tooltip errors`);
        if (!prefix && width === 390 && mode !== 'separate') {
          await page.goto('http://127.0.0.1:8770/demo/classic-navbar.html');
          const toggle = page.getByRole('button', {name: 'Toggle navigation', exact: true});
          await toggle.focus();
          await page.keyboard.press('Enter');
          await page.waitForFunction(() => document.querySelector('button.navbar-toggler').getAttribute('aria-expanded') === 'true');
          assert.equal(await page.getByRole('link', {name: 'Search', exact: true}).isVisible(), true);
          assert.deepEqual(errors, [], `Classic navbar demo with ${mode}`);
        }
      } finally { await page.close(); }
      console.log(`Clipboard tooltips passed: ${prefix || '/'}, ${width}px, ${mode}`);
    }
  }
}
const server = http.createServer((request, response) => {
  const pathname = decodeURIComponent(new URL(request.url, 'http://localhost').pathname).replace(/^\/project(?=\/)/, '');
  const file = path.resolve(current, '.' + pathname);
  if (!file.startsWith(current + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) { response.writeHead(404); response.end(); return; }
  const types = {'.js': 'text/javascript', '.json': 'application/json', '.css': 'text/css', '.html': 'text/html', '.xml': 'application/xml', '.svg': 'image/svg+xml', '.otf': 'font/otf'};
  response.setHeader('Content-Type', types[path.extname(file)] || 'application/octet-stream');
  response.end(fs.readFileSync(file));
});
(async () => {
  await new Promise(resolve => server.listen(8770, '127.0.0.1', resolve));
  const browser = await chromium.launch({headless: true, ...(process.env.CHULAPA_BROWSER_EXECUTABLE ? {executablePath: process.env.CHULAPA_BROWSER_EXECUTABLE} : {})});
  try {
    for (const engine of ['lunr', 'fusejs', 'minisearch']) for (const prefix of ['', '/project']) {
      current = path.join(fixtureRoot, `${prefix ? 'subdir' : 'root'}-${engine}`);
      const page = await browser.newPage();
      console.log(`Checking ${engine} at ${prefix || '/'}`);
      const errors = [];
      page.on('pageerror', error => errors.push(error.message));
      // Engines are served unchanged, so their SRI hashes must match the pinned npm copies.
      const loads = [];
      let blockEngine = false;
      await page.route('**/*', route => {
        const url = route.request().url();
        if (url.startsWith('http://127.0.0.1:8770')) {
          if (url.includes('/assets/search.json')) loads.push(url);
          return route.continue();
        }
        const searchEngine = /\/(lunr|fuse\.js|minisearch)@/.test(url);
        if (!scripts.has(url) || (blockEngine && searchEngine)) return route.abort();
        if (searchEngine) loads.push(url);
        return route.fulfill({contentType: 'text/javascript', headers: {'access-control-allow-origin': '*'}, body: fs.readFileSync(scripts.get(url))});
      });
      const results = async query => {
        await page.evaluate(() => { document.getElementById('resultscount').textContent = ''; });
        await page.fill('#search', query);
        await page.press('#search', 'Enter');
        await page.waitForFunction(() => /found$/.test(document.getElementById('resultscount').textContent));
        return page.locator('#results article h2').allTextContents();
      };
      await page.goto(`http://127.0.0.1:8770${prefix}/search.html`);
      assert.deepEqual(errors, [], `Initialization errors for ${engine}`);
      await page.click('#navi-toggle');
      assert.equal(await page.locator('#navi-toggle').getAttribute('aria-expanded'), 'true');
      await page.waitForFunction(() => document.getElementById('navi-menu').contains(document.activeElement), null, {timeout: 5000});
      await page.keyboard.press('Escape');
      assert.equal(await page.locator('#navi-toggle').getAttribute('aria-expanded'), 'false');
      await page.waitForFunction(() => getComputedStyle(document.getElementById('navi-menu')).visibility === 'hidden');
      await page.fill('#search', 'alpha');
      await page.waitForSelector('#results article');
      assert.equal(await page.locator('#results h2 mark.bg-warning').first().textContent(), 'Alpha');
      assert.equal(await page.locator('#results article h2.h5').count(), await page.locator('#results article').count());
      assert.equal(await page.locator('#resultscount').getAttribute('role'), 'status');
      assert.match(await page.locator('#resultscount').textContent(), /^\d+ results? found$/);
      assert.equal(await page.locator('#results .col-4 a').first().getAttribute('aria-label'), 'Alpha article 0');
      for (const width of [320, 390, 1280]) {
        await page.setViewportSize({width, height: 844});
        assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true, `${engine}: search overflow at ${width}`);
      }
      if (engine === 'fusejs' && !prefix) await page.screenshot({path: path.join(fixtureRoot, 'search-1280.png')});
      assert.ok((await page.locator('#results a').first().getAttribute('href')).includes(prefix + '/2024/'));
      await page.fill('#search', 'beta');
      await page.press('#search', 'Enter');
      await page.waitForFunction(() => document.querySelector('#results').textContent.includes('beta'));
      assert.equal(new URL(page.url()).searchParams.get('q'), 'beta');
      // The index and the engine load once, on first use.
      assert.equal(loads.length, 2, `${engine}: ${loads}`);
      await page.fill('#search', 'alpha');
      await page.fill('#search', '');
      await page.waitForTimeout(200);
      assert.equal(await page.locator('#results').textContent(), '');
      assert.equal(await page.locator('#resultscount').textContent(), '');
      await page.fill('#search', 'zzzzzzzzzzzzzzzzzzzz');
      await page.press('#search', 'Enter');
      assert.equal(await page.locator('#resultscount').textContent(), '0 results found');
      assert.equal(await page.locator('#results p.h6').textContent(), 'No results found');
      assert.equal(await page.locator('#results h1, #results h2, #results h3, #results h4, #results h5, #results h6').count(), 0);
      assert.deepEqual(errors, []);
      // Matching shared by the engines: the title ranks first, a typo and a
      // word from another field still match, and typed wildcards do nothing.
      assert.equal((await results('gamna'))[0].startsWith('Gamma article'), true, `${engine}: typo`);
      assert.equal((await results('alpha uniquetag'))[0], 'Alpha article 0', `${engine}: several fields`);
      assert.equal((await results('**')).length, 0, `${engine}: wildcard`);
      if (engine !== 'lunr') {
        assert.deepEqual(await results('pagina busqueda'), ['Accented página'], `${engine}: accents`);
        assert.equal(await page.locator('#results h2 mark').textContent(), 'página');
        assert.deepEqual(await results('alpha gamma'), [], `${engine}: every word must match`);
      }
      // A one-letter query shows nothing.
      await page.fill('#search', 'a');
      await page.waitForTimeout(250);
      assert.equal(await page.locator('#results').textContent(), '');
      // ?q= reruns a search, and a failed engine load reports and then retries.
      blockEngine = true;
      await page.goto(`http://127.0.0.1:8770${prefix}/search.html?q=alpha`);
      await page.waitForFunction(() => document.getElementById('resultscount').textContent === 'Search is not available right now.');
      assert.equal(await page.locator('#search').inputValue(), 'alpha');
      assert.equal(await page.locator('#results p.h6').textContent(), 'Search is not available right now.');
      blockEngine = false;
      // Fuse.js too: it is fetched again instead of re-imported from a failed module.
      assert.equal((await results('alpha'))[0], 'Alpha article 0');
      assert.deepEqual(errors, []);
      // Validate the optional simple-search template using its captured SDK options.
      await page.addInitScript(() => { window.SimpleJekyllSearch = options => { window.simpleSearchOptions = options; }; });
      for (const [url, store] of [
        ['/simple-search.html', '/assets/js/simplesearch/simplesearch-store.json'],
        ['/demo/search_simple.html', '/assets/demo-simplesearch.json']
      ]) {
        const base = `http://127.0.0.1:8770${prefix}`;
        await page.goto(base + url);
        const indexURL = await page.evaluate(() => window.simpleSearchOptions.json);
        assert.equal(indexURL, base + store);
        await page.evaluate(() => {
          document.getElementById('results-container').innerHTML = window.simpleSearchOptions.searchResultTemplate
            .replaceAll('{url}', '/example.html').replaceAll('{title}', 'Example title')
            .replaceAll('{excerpt}', 'Example excerpt').replaceAll('{img}', ':url(/preview.svg)');
        });
        assert.equal(await page.getByRole('search').count(), 1);
        assert.equal(await page.locator('#results-container article h2.h5').textContent(), 'Example title');
        const previewLink = page.locator('#results-container .col-4 > a');
        assert.equal(await previewLink.textContent(), 'Example title');
        assert.equal(await previewLink.locator('.chulapa-overlay-img').count(), 1);
        if (url.startsWith('/demo/')) {
          const response = await page.request.get(indexURL);
          assert.ok(response.ok() && Array.isArray(await response.json()), `${url}: index unavailable`);
          await page.click('#navi-toggle');
          assert.equal(await page.locator('#navi-toggle').getAttribute('aria-expanded'), 'true');
          await page.keyboard.press('Escape');
          assert.equal(await page.locator('#navi-toggle').getAttribute('aria-expanded'), 'false');
        }
      }
      // Copy the maintained documentation pages, not synthetic substitutes.
      for (const demo of ['lunr', 'fusejs', 'minisearch']) {
        await page.goto(`http://127.0.0.1:8770${prefix}/demo/search_${demo}.html`);
        await page.fill('#search', 'alpha');
        await page.press('#search', 'Enter');
        await page.waitForSelector('#results article');
        assert.ok((await page.locator('#results').textContent()).includes('Alpha article 0'));
        await page.click('#navi-toggle');
        assert.equal(await page.locator('#navi-toggle').getAttribute('aria-expanded'), 'true');
        await page.keyboard.press('Escape');
        assert.deepEqual(errors, [], `Documentation demo ${demo}, site provider ${engine}`);
      }
      // The 404 page's inline box shows the first results as you type, keeps
      // the address the visitor followed and sends Enter to the search page.
      await page.goto(`http://127.0.0.1:8770${prefix}/404.html?q=gamma`);
      await page.waitForTimeout(300);
      assert.equal(await page.locator('#search').inputValue(), '');
      assert.equal(await page.locator('#results').textContent(), '');
      await page.fill('#search', 'alpha');
      await page.waitForSelector('#results article');
      assert.ok((await page.locator('#results').textContent()).includes('Alpha article 0'));
      assert.equal(await page.locator('.chulapa-search-all').isHidden(), true);
      await page.fill('#search', 'article');
      await page.waitForFunction(() => !document.querySelector('.chulapa-search-all').hidden);
      assert.equal(await page.locator('#results article').count(), 8);
      assert.match(await page.locator('#resultscount').textContent(), /^1[0-9] results found$/);
      assert.equal(await page.locator('.chulapa-search-all a').getAttribute('href'), `http://127.0.0.1:8770${prefix}/search?q=article`);
      assert.equal(page.url(), `http://127.0.0.1:8770${prefix}/404.html?q=gamma`);
      assert.deepEqual(errors, [], `Documentation 404 with ${engine}`);
      await Promise.all([page.waitForURL(`http://127.0.0.1:8770${prefix}/search?q=article`), page.press('#search', 'Enter')]);

      await page.goto(`http://127.0.0.1:8770${prefix}/multiple-searches.html`);
      const boxes = page.locator('[data-chulapa-search]');
      assert.equal(await boxes.count(), 2);
      const ids = await boxes.locator('[id]').evaluateAll(nodes => nodes.map(node => node.id));
      assert.deepEqual(ids, ['search', 'resultscount', 'results', 'search-2', 'resultscount-2', 'results-2']);
      const firstBox = boxes.nth(0);
      const secondBox = boxes.nth(1);
      const firstInput = firstBox.getByRole('searchbox', {name: 'Search', exact: true});
      const secondInput = secondBox.getByRole('searchbox', {name: 'Search', exact: true});
      await firstInput.fill('alpha');
      await firstBox.getByRole('link', {name: 'Alpha article 0', exact: true}).first().waitFor();
      await secondInput.fill('gamma');
      await secondBox.getByRole('link', {name: 'Gamma article 1', exact: true}).first().waitFor();
      assert.equal(await firstBox.getByRole('status').textContent(), '1 result found');
      assert.equal(await secondBox.getByRole('status').textContent(), '11 results found');
      await secondInput.clear();
      assert.equal(await secondBox.getByRole('status').textContent(), '');
      assert.equal(await secondBox.locator('[data-search-results]').textContent(), '');
      assert.equal(await firstBox.getByRole('status').textContent(), '1 result found');
      assert.deepEqual(errors, [], `Multiple inline search boxes with ${engine}`);
      await page.close();
    }
    current = path.join(fixtureRoot, 'root-fusejs');
    const withoutScripts = await browser.newPage({javaScriptEnabled: false});
    try {
      await withoutScripts.route(/^https?:\/\/(?!127\.0\.0\.1:8770\/)/, route => route.abort());
      await withoutScripts.goto('http://127.0.0.1:8770/video.html');
      assert.equal(await withoutScripts.locator('.ch_ytdefer_btn:visible').count(), 0);
      assert.equal(await withoutScripts.getByRole('link', {name: 'Watch this video on YouTube'}).count(), 2);
    } finally { await withoutScripts.close(); }
    const page = await browser.newPage();
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    // Block all CDNs: native copying and video activation must still work.
    const external = [];
    await page.route('**/*', route => {
      if (route.request().url().startsWith('http://127.0.0.1:8770')) return route.continue();
      external.push(route.request().url());
      return route.abort();
    });
    await page.addInitScript(() => Object.defineProperty(navigator, 'clipboard', {value: {writeText: async text => {window.copied = text;}}}));
    await page.goto('http://127.0.0.1:8770/video.html');
    const videoMetadata = await page.locator('script[type="application/ld+json"]').evaluateAll(nodes => nodes.map(node => JSON.parse(node.textContent)).filter(item => item['@type'] === 'VideoObject'));
    assert.equal(videoMetadata.length, 2);
    assert.deepEqual(videoMetadata.map(item => item.name), ['First video', 'Second video']);

    await page.click('.btn-chulapa-copy-code');
    assert.equal(await page.evaluate(() => window.copied.trim()), "puts 'hello'");
    assert.equal(await page.locator('.btn-chulapa-copy-code').getAttribute('aria-label'), 'Copied!');
    assert.equal(await page.locator('iframe').count(), 0);
    assert.ok(!external.some(url => url.includes('player_api') || url.includes('iframe_api')));
    await page.locator('.ch_ytdefer_btn').first().waitFor();
    assert.equal(await page.locator('.ch_ytdefer_btn').first().getAttribute('aria-label'), 'Play First video');
    assert.equal(await page.locator('.ch_ytdefer_btn').nth(1).getAttribute('aria-label'), 'Play Second video');
    await page.locator('.ch_ytdefer_btn').first().focus();
    await page.keyboard.press('Enter');
    await page.waitForSelector('iframe');
    assert.equal(await page.locator('iframe').getAttribute('src'), 'https://www.youtube-nocookie.com/embed/first-video?autoplay=1');
    assert.equal(await page.locator('iframe').getAttribute('title'), 'First video');
    await page.locator('.ch_ytdefer').first().dispatchEvent('click');
    assert.equal(await page.locator('iframe').count(), 1);
    // A legacy/custom override may still supply a whitespace-only data-title.
    await page.locator('.ch_ytdefer').nth(1).evaluate(container => container.setAttribute('data-title', ' \n\t '));
    await page.locator('.ch_ytdefer_btn').nth(1).focus();
    await page.keyboard.press('Enter');
    assert.equal(await page.locator('.ch_ytdefer').nth(1).locator('iframe').getAttribute('title'), 'YouTube video');
    assert.equal(await page.locator('iframe').count(), 2);
    const afterPlayback = await page.locator('script[type="application/ld+json"]').evaluateAll(nodes => nodes.map(node => JSON.parse(node.textContent)).filter(item => item['@type'] === 'VideoObject'));
    assert.deepEqual(afterPlayback, videoMetadata, 'Playback must preserve video structured data');

    assert.deepEqual(errors, []);
    // The legacy clipboard entry point must reuse existing buttons and handle code outside main.
    await page.evaluate(() => { const pre = document.createElement('pre'); pre.innerHTML = '<code>outside main</code>'; document.body.append(pre); });
    await page.addScriptTag({url: 'http://127.0.0.1:8770/assets/js/clipboard/chulapa_clipboard.js'});
    assert.equal(await page.locator('.btn-chulapa-copy-code').count(), 2);
    assert.equal(await page.locator('[id^="clipboard_btn"]').evaluateAll(nodes => new Set(nodes.map(n => n.id)).size), 2);
    await page.locator('.btn-chulapa-copy-code').last().click();
    assert.equal(await page.evaluate(() => window.copied), 'outside main');
    // Standalone legacy includes also work without a theme script or content wrapper.
    const standalone = await browser.newPage();
    await standalone.route('**/standalone.html', route => route.fulfill({contentType: 'text/html', body: '<body id="body"><main id="maincontent"><h2 id="standalone-heading">Heading</h2><pre><code>standalone</code></pre></main></body>'}));
    await standalone.addInitScript(() => Object.defineProperty(navigator, 'clipboard', {value: {writeText: async text => {window.copied = text;}}}));
    await standalone.goto('http://127.0.0.1:8770/standalone.html');
    await standalone.addScriptTag({url: 'http://127.0.0.1:8770/assets/js/clipboard/chulapa_clipboard.js'});
    await standalone.waitForSelector('.btn-chulapa-copy-code');
    assert.equal(await standalone.locator('script[data-clipboard-only][src$="chulapa_script.min.js"]').count(), 1);
    await standalone.locator('.btn-chulapa-copy-code').click();
    assert.equal(await standalone.evaluate(() => window.copied), 'standalone');
    assert.equal(await standalone.locator('.chulapa-header-link').count(), 0, 'Legacy entry point only initializes clipboard behavior');
    await standalone.close();
    // Normalize positions for both engines; preserve HTML attributes and entities.
    await page.addScriptTag({url: 'http://127.0.0.1:8770/assets/js/chulapa_search.js'});
    const highlights = await page.evaluate(() => {
      const highlight = (value, indices, lengths) => ChulapaSearch.highlight([{item: {title: value}, matches: [{key: 'title', value, indices}]}], 'mark', 2, lengths)[0].title;
      return [highlight('ab', [[0, 1]], false), highlight('ab', [[0, 2]], true), highlight('<b class="ab">ab</b>', [[10, 11], [14, 15]], false), highlight('&amp;', [[1, 3]], false), ChulapaSearch.highlight([{item: {title: 'Metadata-only match'}, matches: []}], 'mark', 2, true)[0].title];
    });
    assert.equal(highlights[0], '<span class="mark">ab</span>');
    assert.equal(highlights[1], highlights[0]);
    assert.equal(highlights[2], '<b class="ab"><span class="mark">ab</span></b>');
    assert.equal(highlights[3], '&amp;');
    assert.equal(highlights[4], 'Metadata-only match');
    // Cusdis must ignore other senders and invalid resize values.
    const commentPageTitle = 'Title <map> & "quotes"';
    await page.evaluate(title => {
      const thread = document.createElement('div');
      thread.id = 'cusdis_thread';
      thread.dataset.pageTitle = title;
      document.body.append(thread);
    }, commentPageTitle);
    await page.addScriptTag({url: 'http://127.0.0.1:8770/assets/js/cusdis/chulapa_cusdis.js'});
    assert.equal(await page.locator('#cusdis_thread iframe').getAttribute('title'), 'Comments');
    const iframeTitle = await page.frameLocator('#cusdis_thread iframe').locator('body').evaluate(body => body.ownerDocument.defaultView.__DATA__.pageTitle);
    assert.equal(iframeTitle, commentPageTitle);
    const sizes = await page.evaluate(() => {
      const frame = document.querySelector('#cusdis_thread iframe');
      function send(source, data) { window.dispatchEvent(new MessageEvent('message', {source, data: JSON.stringify({from: 'cusdis', event: 'resize', data})})); return frame.style.height; }
      return [send(window, 9999), send(frame.contentWindow, '9999'), send(frame.contentWindow, -5), send(frame.contentWindow, 300)];
    });
    assert.deepEqual(sizes, ['', '', '', '300px']);
    assert.deepEqual(errors, []);
    const noJS = await browser.newContext({javaScriptEnabled: false});
    const noJSPage = await noJS.newPage();
    await noJSPage.route('https://**/*', route => route.abort());
    await noJSPage.goto('http://127.0.0.1:8770/video.html');
    assert.equal(await noJSPage.locator('noscript a[href^="https://www.youtube.com/watch"]').count(), 2);
    assert.equal(await noJSPage.locator('iframe').count(), 0);
    await noJS.close();
    // Bad or unavailable sitemaps retain a valid home link including baseurl.
    await page.close();
    current = path.join(fixtureRoot, 'subdir-fusejs');
    const missing = await browser.newPage();
    await missing.route('**/sitemap.xml', route => route.fulfill({contentType: 'application/xml', body: '<urlset></urlset>'}));
    await missing.route('https://**/*', route => route.abort());
    await missing.goto('http://127.0.0.1:8770/project/404.html');
    await missing.waitForSelector('#four-oh-four-suggestion a');
    assert.equal(await missing.locator('#four-oh-four-suggestion a').getAttribute('href'), 'http://127.0.0.1:8770/project/');
    await missing.unroute('**/sitemap.xml');
    await missing.route('**/sitemap.xml', route => route.abort());
    await missing.reload();
    await missing.waitForSelector('#four-oh-four-suggestion a');
    assert.equal(await missing.locator('#four-oh-four-suggestion a').getAttribute('href'), 'http://127.0.0.1:8770/project/');
    await missing.close();
    await checkClipboardTooltips(browser);
    console.log('JavaScript browser regressions passed: search engines, clipboard, YouTube, Cusdis and 404 fallbacks.');
  } finally { await browser.close(); server.close(); }
})().catch(error => {server.close(); console.error(error); process.exitCode = 1;});

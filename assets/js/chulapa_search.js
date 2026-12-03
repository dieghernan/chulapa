// Local search for the minisearch, fusejs and lunr providers, ported from
// chulapa2's site search. Every [data-chulapa-search] box loads the JSON
// index and its engine on first use. Each engine returns the matching
// documents and, per field, the [start, end) ranges where the query matched;
// the results mark them. highlight, renderEntries and bindInput remain for
// search pages that copied an older adapter.
window.ChulapaSearch = (function () {
  // Older adapters: marks Fuse.js-style match indices in a copy of each item.
  function highlight(results, className, termLength, positionsAreLengths) {
    return results.map(({item, matches = []}) => {
      const output = {...item};
      for (const match of matches) {
        const text = String(match.value);
        let content = "", next = 0;
        const ranges = match.indices.map(([start, end]) => [start, positionsAreLengths ? start + end : end + 1])
          .sort((a, b) => a[0] - b[0]);
        for (const [start, end] of ranges) {
          if (start < next || end - start < Math.max(2, Math.floor(termLength / 2))) continue;
          // Leave author-supplied HTML tags and encoded entities intact.
          const before = text.slice(0, start);
          if (before.lastIndexOf("<") > before.lastIndexOf(">") || /[<>]/.test(text.slice(start, end))) continue;
          if (before.lastIndexOf("&") > before.lastIndexOf(";") && /^&[^;\s]*$/.test(before.slice(before.lastIndexOf("&")))) continue;
          if (/&[^;\s]*$/.test(text.slice(start, end))) continue;
          content += text.slice(next, start) + `<span class="${className}">` + text.slice(start, end) + "</span>";
          next = end;
        }
        content += text.slice(next);
        const keys = match.key.split(".");
        const target = keys.slice(0, -1).reduce((value, key) => value[key], output);
        target[keys[keys.length - 1]] = content;
      }
      return output;
    });
  }

  function message(text) {
    const paragraph = document.createElement("p");
    paragraph.className = "h6 text-center";
    paragraph.textContent = text;
    return paragraph;
  }

  // Renders entries whose title and excerpt are HTML. total counts every
  // result when only the first ones are shown; note says so under them.
  function renderEntries(container, entries, total = entries.length, note = true, status = document.getElementById("resultscount")) {
    const fragment = document.createDocumentFragment();
    if (!entries.length) fragment.append(message("No results found"));
    for (const item of entries) {
      const article = document.createElement("article");
      article.className = "my-2 text-left";
      article.innerHTML = `<div class="row"><div class="col"><h2 class="h5 chulapa-links-hover-only" itemprop="headline"><a rel="permalink"></a></h2></div></div>
        <div class="row mt-2"><div class="col">
          <div class="small border-left pl-3"></div>
        </div></div><hr>`;
      const title = article.querySelector("h2 a");
      title.href = item.url;
      title.innerHTML = item.title;
      article.querySelector(".border-left").innerHTML = (item.excerpt || "").trim();
      if (item.img) {
        const column = document.createElement("div");
        column.className = "col-4 col-md-3";
        const link = document.createElement("a");
        link.href = item.url;
        link.rel = "permalink";
        // Marks belong to the visible title, not its accessible name.
        link.setAttribute("aria-label", title.textContent);
        const image = document.createElement("div");
        image.className = "rounded-lg chulapa-overlay-img chulapa-gradient chulapa-min-h-10";
        image.style.backgroundImage = `url(${JSON.stringify(item.img)})`;
        link.append(image);
        column.append(link);
        article.querySelector(".row").append(column);
      }
      fragment.append(article);
    }
    if (note && total > entries.length) {
      const more = message(`Showing the first ${entries.length} of ${total} results. Add words to narrow the search.`);
      more.className = "small text-center";
      fragment.append(more);
    }
    container.replaceChildren(fragment);
    if (status) status.textContent = `${total} ${total === 1 ? "result" : "results"} found`;
  }

  function bindInput(input, render) {
    let timer;
    function update() {
      if (!input.value) {
        const status = document.getElementById("resultscount");
        if (status) status.textContent = "";
      }
      render();
    }
    input.addEventListener("input", () => {
      clearTimeout(timer);
      if (!input.value) update();
      else timer = setTimeout(update, 150);
    });
    if (input.form) input.form.addEventListener("submit", event => {
      event.preventDefault();
      clearTimeout(timer);
      update();
    });
  }

  const escapeHtml = text => text.replace(/[&<>"']/g, character => `&#${character.charCodeAt(0)};`);
  const escapeRegExp = text => text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

  // Wraps the [start, end) ranges of text in <mark>, merging overlaps.
  function mark(text, ranges = []) {
    const sorted = ranges.filter(([start, end]) => end > start).sort((a, b) => a[0] - b[0]);
    let html = "";
    let at = 0;
    for (const [start, end] of sorted) {
      if (end <= at) continue;
      const from = Math.max(start, at);
      html += `${escapeHtml(text.slice(at, from))}<mark class="bg-warning text-dark p-0">${escapeHtml(text.slice(from, end))}</mark>`;
      at = end;
    }
    return html + escapeHtml(text.slice(at));
  }

  // A stretch of text around the first match, cut at word boundaries.
  function snippet(text, ranges = [], size = 180) {
    if (text.length <= size) return mark(text, ranges);
    const first = ranges.length > 0 ? Math.min(...ranges.map(([start]) => start)) : 0;
    let start = Math.max(0, first - Math.round(size / 3));
    if (start > 0) start = text.indexOf(" ", start) + 1 || start;
    let end = Math.min(text.length, start + size);
    if (end < text.length) end = text.lastIndexOf(" ", end) > start ? text.lastIndexOf(" ", end) : end;
    const shifted = ranges
      .filter(([from, to]) => to > start && from < end)
      .map(([from, to]) => [Math.max(from, start) - start, Math.min(to, end) - start]);
    return `${start > 0 ? "… " : ""}${mark(text.slice(start, end), shifted)}${end < text.length ? " …" : ""}`;
  }

  // Folds case and diacritics, so "busqueda" finds "Búsqueda". Each folded
  // character keeps the position of its original, to mark the original text.
  function fold(text) {
    let folded = "";
    const at = [];
    for (let index = 0; index < text.length; index += 1) {
      for (const character of text[index].normalize("NFD").replace(/\p{M}/gu, "").toLowerCase()) {
        folded += character;
        at.push(index);
      }
    }
    at.push(text.length);
    return {folded, at};
  }

  // All engines weigh the fields alike: the title first, then tags and
  // categories, then the subtitle and excerpt, then the text.
  const fields = [["title", 2], ["tags", 1.5], ["categories", 1.5], ["subtitle", 1.2], ["excerpt", 1.2], ["content", 1]];

  function loadScript(url, integrity) {
    return new Promise((resolve, reject) => {
      const script = document.createElement("script");
      Object.assign(script, {src: url, integrity, crossOrigin: "anonymous", onload: resolve, onerror: reject});
      document.head.append(script);
    });
  }

  // MiniSearch requires every word and ranks with BM25+. The word being typed
  // matches as a prefix, and words of five letters or more allow a typo. It
  // reports which indexed words matched, which are marked wherever they
  // appear as whole words.
  async function miniSearchEngine(url, integrity, documents) {
    if (!window.MiniSearch) await loadScript(url, integrity);
    const {MiniSearch} = window;
    const byUrl = new Map(documents.map(item => [item.url, item]));
    const index = new MiniSearch({
      idField: "url",
      fields: fields.map(([name]) => name),
      extractField: (item, name) => [].concat(item[name] ?? "").join(" "),
      processTerm: term => fold(term).folded,
      searchOptions: {
        boost: Object.fromEntries(fields),
        combineWith: "AND",
        fuzzy: term => (term.length >= 5 ? 0.2 : false)
      }
    });
    index.addAll(documents);
    return query => {
      const typing = !/\s$/.test(query);
      const results = index.search(query, {prefix: (term, position, terms) => typing && position === terms.length - 1});
      return results.map(({id, terms}) => {
        const item = byUrl.get(id);
        const words = terms.map(term => new RegExp(`(?<![\\p{L}\\p{N}])${escapeRegExp(term)}(?![\\p{L}\\p{N}])`, "gu"));
        const ranges = {};
        for (const [name] of fields) {
          if (typeof item[name] !== "string" || !item[name]) continue;
          const {folded, at} = fold(item[name]);
          ranges[name] = words.flatMap(word => [...folded.matchAll(word)]
            .map(found => [at[found.index], at[found.index + found[0].length - 1] + 1]));
        }
        return {item, ranges};
      });
    };
  }

  // Fuse.js token search matches each word on its own, allowing typos, and
  // requires every word. Rarer words weigh more. Its typo-tolerant matches
  // can cover stray pieces of other words, such as "als" in "also" for
  // "stalls", so a mark needs three quarters of a query word that shares its
  // first two letters with it, or the whole word when it has three letters
  // or fewer.
  function keepFuseRange(text, [start, end], words) {
    const fragment = fold(text.slice(start, end)).folded;
    return words.some(word => end - start >= (word.length <= 3 ? word.length : Math.ceil(word.length * 0.75))
      && fragment.includes(word.slice(0, 2)));
  }

  // Fuse.js ships only as an ES module. A failed import() stays failed for
  // the page, so the module is fetched with its integrity checked, then
  // imported from a blob: each retry makes a new request.
  async function importChecked(url, integrity) {
    const response = await fetch(url, {integrity});
    if (!response.ok) throw new Error(`${url}: ${response.status}`);
    const source = URL.createObjectURL(new Blob([await response.text()], {type: "text/javascript"}));
    try {
      return await import(source);
    } finally {
      URL.revokeObjectURL(source);
    }
  }

  async function fuseEngine(url, integrity, documents) {
    const {default: Fuse} = await importChecked(url, integrity);
    const fuse = new Fuse(documents, {
      keys: fields.map(([name, weight]) => ({name, weight})),
      useTokenSearch: true,
      tokenMatch: "all",
      includeMatches: true,
      ignoreLocation: true,
      ignoreDiacritics: true,
      minMatchCharLength: 2,
      threshold: 0.35
    });
    return query => {
      const words = fold(query).folded.split(/\s+/).filter(Boolean);
      return fuse.search(query).map(({item, matches = []}) => {
        const ranges = {};
        for (const {key, value, indices} of matches) {
          const kept = indices.map(([start, end]) => [start, end + 1]).filter(range => keepFuseRange(value, range, words));
          ranges[key] = (ranges[key] ?? []).concat(kept);
        }
        return {item, ranges};
      });
    };
  }

  // Lunr, kept for existing sites, matches any word. The word being typed
  // matches as a prefix and words of five letters or more allow a typo. Lunr
  // reports the position of each match.
  async function lunrEngine(url, integrity, documents) {
    if (!window.lunr) await loadScript(url, integrity);
    const {lunr} = window;
    const index = lunr(function () {
      this.ref("id");
      for (const [name, boost] of fields) this.field(name, {boost});
      // Lunr's trimmer drops accented letters at the end of words.
      this.pipeline.remove(lunr.trimmer);
      this.metadataWhitelist = ["position"];
      documents.forEach((item, id) => this.add({...item, id}));
    });
    return query => {
      const typing = !/\s$/.test(query);
      // Lunr reads * as a wildcard; a typed one would match every document.
      const terms = query.toLowerCase().split(lunr.tokenizer.separator)
        .map(term => term.replace(/\*/g, "")).filter(Boolean);
      const results = index.query(builder => terms.forEach((term, position) => {
        builder.term(term, {boost: 100});
        if (typing && position === terms.length - 1) {
          builder.term(term, {usePipeline: false, wildcard: lunr.Query.wildcard.TRAILING, boost: 10});
        }
        if (term.length >= 5) builder.term(term, {usePipeline: false, editDistance: 1, boost: 1});
      }));
      return results.filter(result => result.score > 0.5).map(({ref, matchData}) => {
        const item = documents[ref];
        const ranges = {};
        for (const byField of Object.values(matchData.metadata)) {
          for (const [name, {position}] of Object.entries(byField)) {
            if (typeof item[name] !== "string" || !Array.isArray(position)) continue;
            ranges[name] = (ranges[name] ?? []).concat(position.map(([start, length]) => [start, start + length]));
          }
        }
        return {item, ranges};
      });
    };
  }

  // The index and the engine load once per box; a failed load is forgotten,
  // so the next keystroke tries again.
  const engines = new WeakMap();
  function loadEngine(box) {
    if (!engines.has(box)) {
      const loading = (async () => {
        const response = await fetch(box.dataset.index);
        if (!response.ok) throw new Error(`Search index: ${response.status}`);
        const documents = await response.json();
        const {chulapaSearch: provider, engine, integrity} = box.dataset;
        if (provider === "minisearch") return miniSearchEngine(engine, integrity, documents);
        if (provider === "fusejs") return fuseEngine(engine, integrity, documents);
        return lunrEngine(engine, integrity, documents);
      })().catch(error => {
        engines.delete(box);
        throw error;
      });
      engines.set(box, loading);
    }
    return engines.get(box);
  }

  // The search page shows up to 50 results; an inline box shows the first 8
  // and links to the search page for the rest.
  function render(box, container, status, query, results) {
    const page = box.dataset.mode !== "inline";
    const limit = page ? 50 : 8;
    const entries = results.slice(0, limit).map(({item, ranges}) => {
      // The text where the query matched, or the subtitle or excerpt.
      const field = ["content", "subtitle", "excerpt"].find(name => ranges[name]?.length && item[name])
        ?? ["subtitle", "excerpt", "content"].find(name => item[name]);
      return {
        url: item.url,
        img: item.img,
        title: mark(item.title, ranges.title),
        excerpt: field ? snippet(item[field], ranges[field]) : ""
      };
    });
    renderEntries(container, entries, results.length, page, status);
    showAll(box, query, results.length > limit);
  }

  function showAll(box, query, more) {
    const all = box.querySelector(".chulapa-search-all");
    if (!all) return;
    const link = all.querySelector("a");
    const target = new URL(link.href);
    target.search = query ? new URLSearchParams({q: query}).toString() : "";
    link.href = target.href;
    all.hidden = !more;
  }

  function init(box) {
    const input = box.querySelector("input[type=search]");
    const container = box.querySelector("[data-search-results], #results");
    const status = box.querySelector("[role=status]");
    if (!input || !container) return;
    const form = box.querySelector("form");
    // Only the search page keeps the query in ?q=. An inline box, such as
    // the one on a 404 page, leaves the address the visitor followed.
    const searchPage = box.dataset.mode !== "inline";
    let timer;
    const run = async () => {
      clearTimeout(timer);
      const query = input.value.trim();
      if (searchPage) {
        const address = new URL(window.location.href);
        if (query) address.searchParams.set("q", query);
        else address.searchParams.delete("q");
        window.history.replaceState(window.history.state, "", address);
      }
      // A single letter would match most of the site.
      if (query.length < 2) {
        container.textContent = "";
        if (status) status.textContent = "";
        showAll(box, "", false);
        return;
      }
      try {
        const search = await loadEngine(box);
        // The engine gets the text as typed: a trailing space ends the last word.
        if (input.value.trim() === query) render(box, container, status, query, search(input.value));
      } catch (error) {
        const text = "Search is not available right now.";
        container.replaceChildren(message(text));
        if (status) status.textContent = text;
        console.error(error);
      }
    };
    input.addEventListener("focus", () => loadEngine(box).catch(() => {}), {once: true});
    input.addEventListener("input", () => {
      clearTimeout(timer);
      if (!input.value) run();
      else timer = setTimeout(run, 150);
    });
    // The search page searches on Enter; Enter in an inline box opens the
    // search page with the query.
    if (searchPage) {
      form?.addEventListener("submit", event => {
        event.preventDefault();
        run();
      });
    }
    const query = searchPage && new URLSearchParams(window.location.search).get("q");
    if (query) {
      input.value = query;
      run();
    }
  }

  const boxes = () => document.querySelectorAll("[data-chulapa-search]");
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", () => boxes().forEach(init));
  else boxes().forEach(init);

  return {highlight, renderEntries, bindInput, mark, snippet, fold};
})();

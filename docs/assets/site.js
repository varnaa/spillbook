// Spillbook website. Sound, the live page and the small working models. No dependencies.
// The lines the front page types by itself, one for each theme change. Change the words here, nowhere else.
const TYPES_ITSELF = [
  "I'll find my way one day.",
  "I'll find my place someday,",
  "to tell my story when it's said and done, at the end of it.",
  'This is the way I choose my life to be.',
];

(() => {
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
  document.documentElement.classList.add('js');
  const here = document.currentScript.src.replace(/site\.js.*$/, '');
  const calm = matchMedia('(prefers-reduced-motion: reduce)');

  // ---- Sound: the same rules as the app's Natural typing feel ----
  const sound = (() => {
    let ctx, muted = false, volume = 0.5, speed = 0, previous = -9, last, epoch = 0, ringing = [];
    const packs = {}, slug = n => n.toLowerCase().replace(/[^a-z0-9]+/g, '-');
    // An mp3 can start with a few silent milliseconds. Skip them so a key answers at once.
    const onset = b => {
      const d = b.getChannelData(0); let peak = 0;
      for (const v of d) peak = Math.max(peak, Math.abs(v));
      const i = d.findIndex(v => Math.abs(v) > peak * 0.03);
      return Math.max(0, i / b.sampleRate - 0.002);
    };
    const wake = () => {
      ctx = ctx || new (window.AudioContext || window.webkitAudioContext)();
      if (ctx.state !== 'running') ctx.resume();
    };
    const load = name => packs[name] = packs[name] || new Promise((ok, no) => {
      const s = document.createElement('script');
      s.src = here + 'sounds/' + slug(name) + '.js'; s.onerror = no;
      s.onload = async () => {
        const raw = window.SPILL_PACKS[name], clips = {};
        await Promise.all(Object.entries(raw.files).map(async ([f, b64]) => {
          const bytes = Uint8Array.from(atob(b64), c => c.charCodeAt(0));
          const buffer = await new Promise((y, n) => ctx.decodeAudioData(bytes.buffer, y, n));
          clips[f] = { f, buffer, at: onset(buffer) };
        }));
        ok({ events: raw.events, clips });
      };
      document.head.append(s);
    });
    async function play(name, key, down = true, code = 65) {
      wake();
      const now = performance.now() / 1000, mine = epoch;
      if (down) {
        const gap = now - previous; previous = now;
        const target = Math.min(1, Math.max(0, (0.26 - gap) / 0.19));
        speed = target === 0 ? speed * Math.exp(0.26 - gap) : speed + (target - speed) * (target > speed ? 0.28 : 0.15);
      }
      const level = 1 - 0.75 * speed;
      if (muted || !volume) return level;
      const gain = (down ? 0.83 : 0.32) * level * (0.9 + Math.random() * 0.1);
      load(name).then(pack => {
        if (mine !== epoch || performance.now() / 1000 - now > 0.6) return;
        const files = (pack.events[key] || pack.events.default)[down ? 'down' : 'up'] || [];
        const pool = files.length > 1 ? files.filter(f => f !== last) : files;
        const clip = pack.clips[pool[Math.floor(Math.random() * pool.length)]];
        if (!clip) return;
        last = clip.f;
        if (down) { ringing.forEach(g => g.gain.setTargetAtTime(g.gain.value * 0.35, ctx.currentTime, 0.012)); ringing = []; }
        const src = ctx.createBufferSource(), g = ctx.createGain();
        src.buffer = clip.buffer;
        src.playbackRate.value = 1 + (code % 11 - 5) * 0.004 + (Math.random() - 0.5) * 0.024;
        g.gain.value = volume * gain;
        src.connect(g).connect(ctx.destination); src.start(0, clip.at); ringing.push(g);
        document.dispatchEvent(new CustomEvent('spill:sound', { detail: { pack: name, key, down, file: clip.f, gain: volume * gain } }));
      }).catch(() => {});
      return level;
    }
    const hush = () => { epoch++; ringing.forEach(g => g.gain.setTargetAtTime(0, ctx.currentTime, 0.01)); ringing = []; };
    return { play, hush, get epoch() { return epoch; }, set muted(v) { muted = v; }, get muted() { return muted; }, set volume(v) { volume = v; } };
  })();
  const kind = k => k === ' ' ? 'space' : k === 'Enter' || k === '\n' ? 'enter' : k === 'Backspace' || k === 'Delete' ? 'backspace' : 'default';
  const wait = ms => new Promise(r => setTimeout(r, ms));

  // ---- Keys that spill off the page ----
  function spill(canvas, host) {
    const c = canvas.getContext('2d'), keys = []; let W, H, running = false;
    const skins = [['#15803D', '#4ADE80', '#0A0F1E'], ['#B5123A', '#FB5777', '#0A0F1E'], ['#17264A', '#3B5BA9', '#FFFFFF']];
    const size = () => {
      if (!host.clientWidth) return;
      const d = Math.min(2, devicePixelRatio || 1), oldH = H, oldW = W; W = host.clientWidth; H = host.clientHeight;
      canvas.width = W * d; canvas.height = H * d; c.setTransform(d, 0, 0, d, 0, 0);
      if (oldH) keys.forEach(k => { k.y += H - oldH; k.x *= W / oldW; k.still = 0; });
      draw();
    };
    const box = (x, y, w, h, r) => { c.beginPath(); c.roundRect ? c.roundRect(x, y, w, h, r) : c.rect(x, y, w, h); c.fill(); };
    function draw() {
      c.clearRect(0, 0, W, H);
      for (const k of keys) {
        const s = k.s, [side, top, on] = k.skin;
        c.save(); c.translate(k.x, k.y); c.rotate(k.a);
        c.fillStyle = side; box(-s / 2, -s / 2, s, s, s * 0.26);
        c.fillStyle = top; box(-s * 0.37, -s * 0.42, s * 0.74, s * 0.7, s * 0.18);
        c.fillStyle = on; c.font = `${s * 0.46}px "Courier Prime",monospace`; c.textAlign = 'center'; c.textBaseline = 'middle';
        c.fillText(k.ch, 0, -s * 0.05); c.restore();
      }
    }
    function step() {
      let moving = 0;
      for (const k of keys) { k.vy += 0.55; k.x += k.vx; k.y += k.vy; k.a += k.va; k.vx *= 0.992; k.va *= 0.985; }
      for (let n = 0; n < 5; n++) {
        for (let i = 0; i < keys.length; i++) {
          const a = keys[i];
          for (let j = i + 1; j < keys.length; j++) {
            const b = keys[j], dx = b.x - a.x, dy = b.y - a.y, min = a.r + b.r, q = dx * dx + dy * dy;
            if (q >= min * min || !q) continue;
            const d = Math.sqrt(q), nx = dx / d, ny = dy / d, o = (min - d) / 2;
            a.x -= nx * o; a.y -= ny * o; b.x += nx * o; b.y += ny * o;
            const v = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny;
            if (v < 0) { a.vx += v * nx * 0.6; a.vy += v * ny * 0.6; b.vx -= v * nx * 0.6; b.vy -= v * ny * 0.6; }
          }
          const f = H - a.r - 3;
          if (a.y > f) { a.y = f; if (a.vy > 0) a.vy *= -0.28; if (Math.abs(a.vy) < 1.2) a.vy = 0; a.vx *= 0.93; a.va = a.va * 0.8 + a.vx * 0.004; }
          if (a.x < a.r) { a.x = a.r; a.vx = Math.abs(a.vx) * 0.4; }
          if (a.x > W - a.r) { a.x = W - a.r; a.vx = -Math.abs(a.vx) * 0.4; }
        }
      }
      for (const k of keys) { k.still = Math.hypot(k.x - k.px, k.y - k.py) < 0.35 ? k.still + 1 : 0; k.px = k.x; k.py = k.y; if (k.still < 20) moving++; else { k.vx = k.vy = k.va = 0; } }
      return moving;
    }
    function loop() { const m = step(); draw(); if (m) requestAnimationFrame(loop); else running = false; }
    function start() {
      if (calm.matches) { for (let i = 0; i < 400 && step(); i++); return draw(); }
      if (!running) { running = true; requestAnimationFrame(loop); }
    }
    let n = 0;
    function add(ch, x, y) {
      const s = W < 600 ? 34 : 50;
      keys.push({ ch: { ' ': '␣', Enter: '↵', '\n': '↵', Backspace: '⌫', Delete: '⌦' }[ch] || ch, x, y, px: x, py: y, s, r: s * 0.53, skin: skins[n++ % 3], vx: (Math.random() - 0.5) * 9, vy: -5 - Math.random() * 3, a: (Math.random() - 0.5) * 0.6, va: (Math.random() - 0.5) * 0.22, still: 0 });
      const most = Math.round(W < 600 ? 26 : W / 23);
      if (keys.length > most) { keys.splice(0, keys.length - most); keys.forEach(k => k.still = 0); }
      start();
    }
    new ResizeObserver(size).observe(host); size();
    if (document.fonts) document.fonts.load('20px "Courier Prime"').then(draw);
    return { add, get width() { return W; } };
  }

  // ---- The live page ----
  const THEMES = window.SPILL_THEMES || [];
  const paper = $('#paper');
  if (paper) {
    const host = $('.desk'), sheet = $('.sheet'), pack = $('#pack'), mute = $('#mute'), meter = $('#meter'), say = $('#level'), demo = $('#demo');
    const pile = spill($('#pile'), host);
    const caret = typed => {
      const cs = getComputedStyle(paper), m = document.createElement('div');
      for (const p of ['font', 'padding', 'lineHeight', 'letterSpacing', 'boxSizing']) m.style[p] = cs[p];
      m.style.cssText += ';position:absolute;visibility:hidden;white-space:pre-wrap;overflow-wrap:break-word;width:' + paper.clientWidth + 'px';
      m.textContent = typed || paper.value.slice(0, paper.selectionEnd);
      const s = document.createElement('span'); s.textContent = '\u200b'; m.append(s); document.body.append(m);
      const p = paper.getBoundingClientRect(), h = host.getBoundingClientRect();
      const at = { x: p.left - h.left + s.offsetLeft, y: Math.min(p.height - 20, Math.max(0, s.offsetTop - paper.scrollTop)) + p.top - h.top };
      m.remove(); return at;
    };
    const strike = async (k, code) => {
      const at = caret(); pile.add(k, at.x, at.y);
      show(await sound.play(pack.value, kind(k), true, code));
    };
    const show = level => {
      meter.style.transform = `scaleX(${level})`; say.textContent = Math.round(level * 100) + '%';
      clearTimeout(show.t); show.t = setTimeout(() => { meter.style.transform = ''; say.textContent = '100%'; }, 700);
    };
    let handled = false, playing = 0;
    document.addEventListener('spill:hush', () => { playing = 0; });
    paper.addEventListener('keydown', e => {
      handled = false;
      if (e.metaKey || e.ctrlKey || e.altKey && e.key.length !== 1) return;
      if (e.key.length !== 1 && !['Enter', 'Backspace', 'Delete'].includes(e.key)) return;
      handled = true; playing = 0;
      if (!e.repeat) strike(e.key, e.keyCode);
    });
    paper.addEventListener('keyup', e => {
      if (e.key.length === 1 || ['Enter', 'Backspace', 'Delete'].includes(e.key)) sound.play(pack.value, kind(e.key), false, e.keyCode);
    });
    // Phone keyboards often send text without a usable key press.
    paper.addEventListener('input', e => {
      if (handled) { handled = false; return; }
      if (e.inputType === 'insertFromPaste') return;
      const k = /^delete/.test(e.inputType) ? 'Backspace' : e.inputType === 'insertLineBreak' ? 'Enter' : (e.data || '').slice(-1);
      if (k) { playing = 0; strike(k, k.charCodeAt(0)); }
    });
    demo.addEventListener('click', async () => {
      if (playing) { playing = 0; return; }
      const run = playing = Date.now(); demo.textContent = 'Stop typing';
      paper.value = '';
      const text = 'Today I moved one sock. It counts.\nand then I had an idea and another one and I got them all down.';
      for (let i = 0; i < text.length && playing === run; i++) {
        paper.value += text[i]; paper.selectionStart = paper.selectionEnd = paper.value.length;
        strike(text[i], text.charCodeAt(i));
        const slow = i < 35; await wait(slow ? 170 + Math.random() * 110 : 62 + Math.random() * 25);
      }
      if (playing === run) playing = 0;
      demo.textContent = 'Type it for me';
    });
    const paint = i => {
      const t = THEMES[i]; if (!t) return;
      sheet.style.setProperty('--bg', t.bg); sheet.style.setProperty('--fg', t.fg); sheet.style.setProperty('--ff', t.font);
      $$('.swatches button').forEach((b, j) => b.setAttribute('aria-pressed', i === j)); $('#theme-name').textContent = t.name;
    };
    $$('.swatches button').forEach((b, i) => b.addEventListener('click', () => paint(i)));
    pack.addEventListener('change', () => sound.play(pack.value, 'default'));
    mute.addEventListener('click', () => { sound.muted = !sound.muted; mute.setAttribute('aria-pressed', sound.muted); mute.textContent = sound.muted ? 'Sound is off' : 'Sound is on'; });
    const want = +new URLSearchParams(location.search).get('theme'); paint(want >= 1 && want <= 8 ? want - 1 : 0);
    // Until somebody touches the page it types a few lines by itself, without a sound.
    // The words live in the placeholder, so the page itself stays empty.
    (() => {
      const hint = paper.placeholder, base = want >= 1 && want <= 8 ? want - 1 : 0;
      let own = '', done = calm.matches, seen = false;
      const write = t => { own = t; paper.placeholder = t || hint; };
      const stop = () => { if (done) return; done = true; write(''); $('#theme-name').setAttribute('aria-live', 'polite'); paper.classList.remove('ghost'); };
      const pause = async ms => { do { const n = Math.min(ms > 0 ? ms : 120, 120); await wait(n); ms -= n; } while (!done && (ms > 0 || !seen || document.hidden)); return done; };
      new IntersectionObserver(es => { seen = es[es.length - 1].intersectionRatio >= 0.5; }, { threshold: [0, 0.5, 1] }).observe(sheet);
      ['pointerdown', 'focusin', 'input', 'change', 'click'].forEach(n => host.addEventListener(n, stop, true));
      document.addEventListener('keydown', stop, true);
      (async () => {
        if (await pause(1500) || paper.value || document.activeElement === paper) return stop();
        paper.classList.add('ghost'); $('#theme-name').setAttribute('aria-live', 'off');
        for (let n = 0; n < TYPES_ITSELF.length; n++) {
          if (n) paint((base + [0, 6, 2, 7][n % 4]) % 8);
          for (let i = 0; i < TYPES_ITSELF[n].length; i++) {
            write(TYPES_ITSELF[n].slice(0, i + 1));
            const at = caret(own), quick = i % 12 > 3;
            pile.add(TYPES_ITSELF[n][i], at.x, at.y); show(quick ? 0.55 : 1);
            if (await pause(quick ? 105 : 210)) return;
          }
          if (await pause(3200)) return;
          write(''); if (await pause(700)) return;
        }
        stop();
      })();
    })();
    const word = 'spillbook'; [...word].forEach((ch, i) => setTimeout(() => pile.add(ch, pile.width * (0.2 + 0.6 * i / 8), calm.matches ? host.clientHeight - 90 : host.clientHeight - 260), calm.matches ? 0 : 250 + i * 110));
  }

  // ---- Playable keyboards ----
  $$('.boards li').forEach(li => {
    const name = li.dataset.pack;
    $$('.key[data-k]', li).forEach(b => {
      const k = b.dataset.k, code = k.charCodeAt(0); let byPointer = false;
      b.addEventListener('pointerdown', e => { if (e.button) return; byPointer = true; sound.play(name, kind(k), true, code); });
      b.addEventListener('pointerup', () => sound.play(name, kind(k), false, code));
      b.addEventListener('click', () => { if (!byPointer) sound.play(name, kind(k), true, code); byPointer = false; });
    });
    $('.go', li).addEventListener('click', async e => {
      const go = e.currentTarget, mine = sound.epoch; if (go.classList.contains('on')) return; go.classList.add('on');
      for (const ch of 'asd dsa asd dsa\n') {
        if (mine !== sound.epoch) break;
        const b = $$('.key[data-k]', li).find(x => x.dataset.k === (ch === '\n' ? 'Enter' : ch));
        if (b) b.classList.add('on'); sound.play(name, kind(ch), true, ch.charCodeAt(0));
        await wait(95); if (b) b.classList.remove('on'); sound.play(name, kind(ch), false, ch.charCodeAt(0)); await wait(60);
      }
      go.classList.remove('on');
    });
  });
  const hush = $('#hush'); if (hush) hush.addEventListener('click', () => { sound.muted = !sound.muted; hush.setAttribute('aria-pressed', sound.muted); hush.textContent = sound.muted ? 'Sound is off' : 'Sound is on'; });

  // ---- Working models of the Writing Room, with the app's own rules ----
  const draft = $('#draft');
  if (draft) {
    const skip = new Set('the and that with this from have were will they their there then than when what your into just about would could should been only also some more very each such them was are for but not you his her its she him our out'.split(' '));
    const words = t => t.split(/[^\p{L}\p{M}]+/u).filter(Boolean);
    const run = () => {
      const n = {}; words(draft.value.toLowerCase()).filter(w => w.length >= 3 && !skip.has(w)).forEach(w => n[w] = (n[w] || 0) + 1);
      const rep = Object.entries(n).filter(x => x[1] > 1).sort((a, b) => b[1] - a[1] || (a[0] < b[0] ? -1 : 1)).slice(0, 20);
      $('#echo').textContent = rep.length ? rep.map(([w, c]) => `${w} ${c}`).join(',  ') : 'No repeated significant words yet.';
      $('#bars').replaceChildren(...draft.value.split(/[.!?]/).map(s => words(s).length).filter(Boolean).slice(-8).map(c => {
        const li = document.createElement('li'), i = document.createElement('i'), s = document.createElement('span'); s.style.width = '1.6rem'; s.textContent = c; i.style.width = c * 1.6 + 'rem'; li.append(s, i); return li;
      }));
    };
    draft.addEventListener('input', run); run();
    const scenes = JSON.parse($('#scenes').textContent), scene = $('#scene');
    $('#shuffle').addEventListener('click', () => { const o = scenes.filter(s => s !== scene.textContent); scene.textContent = o[Math.floor(Math.random() * o.length)]; });
  }
  const slash = $('.slash');
  if (slash) $$('button', slash).forEach(b => b.addEventListener('click', () => { $$('button', slash).forEach(x => x.setAttribute('aria-pressed', x === b)); $('.paper', slash).textContent = b.dataset.out; }));

  // ---- Page furniture ----
  const menu = $('.menu'); if (menu) menu.addEventListener('click', () => menu.setAttribute('aria-expanded', $('.side').classList.toggle('open')));
  const print = $('#print'); if (print) print.addEventListener('click', () => window.print());
  // A film plays by itself without sound while it is in view. Sound needs a click.
  $$('.film').forEach(f => {
    const v = $('video', f), loud = $('.loud', f), hold = $('.hold', f);
    let sounding = false, held = calm.matches, near = false;
    // A film that fails to load keeps its poster and gets the ordinary controls.
    $('source', v).addEventListener('error', () => { v.controls = true; });
    // If the browser refuses to start it, the ordinary controls are the way in.
    const start = () => v.play().catch(e => { if (e.name === 'NotAllowedError') v.controls = true; });
    const label = () => {
      loud.textContent = sounding ? 'Start again' : 'Play with sound';
      hold.hidden = sounding || calm.matches; hold.textContent = held ? 'Play' : 'Pause';
      hold.setAttribute('aria-label', held ? 'Play the film without sound' : 'Pause the film');
    };
    const silent = () => {
      sounding = false; v.muted = !calm.matches; v.loop = !calm.matches; v.controls = calm.matches; label();
      if (near && !held) start();
    };
    const toggle = () => { held = !held; label(); if (held) v.pause(); else start(); };
    silent();
    loud.addEventListener('click', () => {
      sound.hush(); document.dispatchEvent(new Event('spill:hush'));
      sounding = true; v.loop = false; v.controls = true; v.muted = false; v.currentTime = 0; label(); start();
    });
    hold.addEventListener('click', toggle);
    v.addEventListener('click', e => { if (!sounding && !v.controls) { e.preventDefault(); toggle(); } });
    v.addEventListener('ended', () => { if (document.fullscreenElement) document.exitFullscreen(); if (!calm.matches) v.currentTime = 0; silent(); });
    document.addEventListener('spill:sound', () => { if (sounding) v.pause(); });
    new IntersectionObserver(es => {
      const e = es[es.length - 1]; near = e.intersectionRatio >= 0.5;
      if (document.fullscreenElement) return;
      if (sounding || calm.matches) { if (!e.isIntersecting) v.pause(); } else if (!near) v.pause(); else if (!held) start();
    }, { threshold: [0, 0.25, 0.5, 0.75] }).observe(v);
  });
})();

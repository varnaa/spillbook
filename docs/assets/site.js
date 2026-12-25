// Spillbook help pages. Sound, the films and the small working models. No dependencies.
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
  const hush = $('#hush'); if (hush) hush.addEventListener('click', () => { sound.muted = !sound.muted; hush.setAttribute('aria-pressed', sound.muted); hush.textContent = sound.muted ? hush.dataset.off : hush.dataset.on; });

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

// Spillbook help pages: the playable keyboards and the small working models. No dependencies.
(() => {
  const find = (selector, parent = document) => parent.querySelector(selector);
  const findAll = (selector, parent = document) => [...parent.querySelectorAll(selector)];
  const randomFrom = list => list[Math.floor(Math.random() * list.length)];
  const wait = ms => new Promise(resolve => setTimeout(resolve, ms));

  const assets = document.currentScript.src.replace(/site\.js.*$/, '');
  document.documentElement.classList.add('js');

  // ---- Sound: the same rules as the app's Natural typing feel, in TypingDynamics.swift and KeySounds.swift ----

  const VOLUME = 0.5;
  const LATEST_START = 0.6; // seconds; a sound that loads later than this is dropped
  const loadingPacks = {};
  let audio;
  let muted = false;
  let typingSpeed = 0; // 0 is slow, 1 is as fast as the app counts
  let lastPress = -Infinity;
  let lastFile;
  let ringing = [];

  // Browsers only allow sound after a click, so this runs on every key press.
  function wakeAudio() {
    audio ??= new (window.AudioContext || window.webkitAudioContext)();
    if (audio.state !== 'running') audio.resume();
  }

  // An mp3 can start with a few silent milliseconds. Skip them so a key answers at once.
  function silentStart(buffer) {
    const samples = buffer.getChannelData(0);
    const peak = samples.reduce((highest, sample) => Math.max(highest, Math.abs(sample)), 0);
    const first = samples.findIndex(sample => Math.abs(sample) > peak * 0.03);
    return Math.max(0, first / buffer.sampleRate - 0.002);
  }

  // The packs are scripts, not JSON, because a page opened straight from a folder may not fetch files.
  function loadScript(url) {
    return new Promise((resolve, reject) => {
      const script = document.createElement('script');
      script.src = url;
      script.onload = resolve;
      script.onerror = () => reject(new Error(`Could not load ${url}`));
      document.head.append(script);
    });
  }

  async function loadPack(name) {
    const file = name.toLowerCase().replace(/[^a-z0-9]+/g, '-');
    await loadScript(`${assets}sounds/${file}.js`);
    const { events, files } = window.SPILL_PACKS[name];
    const clips = {};
    await Promise.all(Object.entries(files).map(async ([recording, base64]) => {
      const bytes = Uint8Array.from(atob(base64), character => character.charCodeAt(0));
      // Safari 14 takes callbacks here and returns no promise.
      const buffer = await new Promise((resolve, reject) => audio.decodeAudioData(bytes.buffer, resolve, reject));
      clips[recording] = { buffer, start: silentStart(buffer) };
    }));
    return { events, clips };
  }

  function getPack(name) {
    loadingPacks[name] ??= loadPack(name).catch(error => {
      delete loadingPacks[name]; // so the next key press tries again
      throw error;
    });
    return loadingPacks[name];
  }

  // Fast typing sounds softer. The speed rises quickly and falls slowly, and a pause forgets it.
  function measureSpeed(now) {
    const gap = now - lastPress;
    lastPress = now;
    const target = Math.min(1, Math.max(0, (0.26 - gap) / 0.19));
    if (target === 0) typingSpeed *= Math.exp(0.26 - gap);
    else typingSpeed += (target - typingSpeed) * (target > typingSpeed ? 0.28 : 0.15);
  }

  function quietenRinging() {
    for (const { gain } of ringing) gain.setTargetAtTime(gain.value * 0.35, audio.currentTime, 0.012);
    ringing = [];
  }

  function kindOf(key) {
    if (key === ' ') return 'space';
    if (key === 'Enter') return 'enter';
    if (key === 'Backspace') return 'backspace';
    return 'default';
  }

  async function playKey(packName, key, down) {
    wakeAudio();
    const pressed = performance.now() / 1000;
    if (down) measureSpeed(pressed);
    if (muted) return;
    const loudness = (down ? 0.83 : 0.32) * (1 - 0.75 * typingSpeed) * (0.9 + Math.random() * 0.1);

    const pack = await getPack(packName);
    if (performance.now() / 1000 - pressed > LATEST_START) return;
    const kind = kindOf(key);
    const files = (pack.events[kind] || pack.events.default)[down ? 'down' : 'up'] || [];
    const file = randomFrom(files.length > 1 ? files.filter(name => name !== lastFile) : files);
    const clip = pack.clips[file];
    if (!clip) return;
    lastFile = file;
    if (down) quietenRinging();

    const source = audio.createBufferSource();
    const volume = audio.createGain();
    source.buffer = clip.buffer;
    // Every key has its own slight pitch, and no two presses are quite the same.
    source.playbackRate.value = 1 + (key.charCodeAt(0) % 11 - 5) * 0.004 + (Math.random() - 0.5) * 0.024;
    volume.gain.value = VOLUME * loudness;
    source.connect(volume).connect(audio.destination);
    source.start(0, clip.start);
    ringing.push(volume);
    // Lets a test see what would be heard.
    const detail = { pack: packName, key: kind, down, file, gain: VOLUME * loudness };
    document.dispatchEvent(new CustomEvent('spill:sound', { detail }));
  }

  const play = (packName, key, down) =>
    playKey(packName, key, down).catch(error => console.error('This keyboard could not play.', error));

  // ---- Playable keyboards ----

  function setUpKey(button, packName) {
    const key = button.dataset.k;
    let playedByPointer = false;
    button.addEventListener('pointerdown', event => {
      if (event.button !== 0) return;
      playedByPointer = true;
      play(packName, key, true);
    });
    button.addEventListener('pointerup', () => play(packName, key, false));
    // A click also follows every pointer press. Only one made with Return or Space needs a sound here.
    button.addEventListener('click', () => {
      if (!playedByPointer) play(packName, key, true);
      playedByPointer = false;
    });
  }

  async function playPhrase(playButton, keys, packName) {
    if (playButton.classList.contains('on')) return;
    playButton.classList.add('on');
    for (const key of [...'asd dsa asd dsa', 'Enter']) {
      const button = keys.find(candidate => candidate.dataset.k === key);
      button?.classList.add('on');
      play(packName, key, true);
      await wait(95);
      button?.classList.remove('on');
      play(packName, key, false);
      await wait(60);
    }
    playButton.classList.remove('on');
  }

  for (const board of findAll('.boards li')) {
    const packName = board.dataset.pack;
    const keys = findAll('.key[data-k]', board);
    const playButton = find('.go', board);
    for (const key of keys) setUpKey(key, packName);
    playButton.addEventListener('click', () => playPhrase(playButton, keys, packName));
  }

  const muteButton = find('#hush');
  muteButton?.addEventListener('click', () => {
    muted = !muted;
    muteButton.setAttribute('aria-pressed', muted);
    muteButton.textContent = muted ? muteButton.dataset.off : muteButton.dataset.on;
  });

  // ---- Working models of the Writing Room, with the app's own rules ----

  const COMMON_WORDS = new Set((
    'the and that with this from have were will they their there then than when what your into just about would could '
    + 'should been only also some more very each such them was are for but not you his her its she him our out'
  ).split(' '));
  const wordsIn = text => text.split(/[^\p{L}\p{M}]+/u).filter(Boolean);

  function repeatedWords(text) {
    const counts = new Map();
    for (const word of wordsIn(text.toLowerCase())) {
      if (word.length >= 3 && !COMMON_WORDS.has(word)) counts.set(word, (counts.get(word) || 0) + 1);
    }
    return [...counts]
      .filter(([, count]) => count > 1)
      .sort(([wordA, countA], [wordB, countB]) => countB - countA || (wordA < wordB ? -1 : 1))
      .slice(0, 20);
  }

  function sentenceBar(wordCount) {
    const item = document.createElement('li');
    const label = document.createElement('span');
    const bar = document.createElement('i');
    label.style.width = '1.6rem';
    label.textContent = wordCount;
    bar.style.width = `${wordCount * 1.6}rem`;
    item.append(label, bar);
    return item;
  }

  function setUpDraft(draft) {
    const update = () => {
      const repeated = repeatedWords(draft.value).map(([word, count]) => `${word} ${count}`);
      find('#echo').textContent = repeated.join(',  ') || 'No repeated significant words yet.';
      const sentenceLengths = draft.value.split(/[.!?]/).map(sentence => wordsIn(sentence).length).filter(Boolean);
      find('#bars').replaceChildren(...sentenceLengths.slice(-8).map(sentenceBar));
    };
    draft.addEventListener('input', update);
    update();
  }

  function setUpScenes(scene) {
    const scenes = JSON.parse(find('#scenes').textContent);
    find('#shuffle').addEventListener('click', () => {
      scene.textContent = randomFrom(scenes.filter(other => other !== scene.textContent));
    });
  }

  const draft = find('#draft');
  if (draft) setUpDraft(draft);
  const scene = find('#scene');
  if (scene) setUpScenes(scene);

  // ---- Every page ----

  const menuButton = find('.menu');
  menuButton?.addEventListener('click', () => {
    menuButton.setAttribute('aria-expanded', find('.side').classList.toggle('open'));
  });
  find('#print')?.addEventListener('click', () => window.print());
})();

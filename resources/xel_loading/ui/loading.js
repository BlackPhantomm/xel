// xel_loading's page: the clip, the song and their controls. client.luau says when to open,
// when the game is ready and when to stop; this page says when the player goes in, and what
// they chose (volume, mute, keep watching) so that it is theirs next time.
(() => {
  const $ = id => document.getElementById(id);
  const screen = $('screen'), clip = $('clip'), song = new Audio();
  // To client.luau, as XEL's own pages do: a route of the page's own origin.
  const post = (route, data = {}) => fetch(`/${route}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data),
  }).catch(() => {});

  const ICONS = {
    play: '<svg viewBox="0 0 24 24"><path d="M8 5.5v13l10.5-6.5z"/></svg>',
    pause: '<svg viewBox="0 0 24 24"><path d="M7 5h3.5v14H7zM13.5 5H17v14h-3.5z"/></svg>',
    sound: '<svg viewBox="0 0 24 24"><path d="M4 9.5h3.5L12 5.5v13l-4.5-4H4zM15 8.6a4.8 4.8 0 0 1 0 6.8l1.3 1.3a6.6 6.6 0 0 0 0-9.4zM17.6 6a8.4 8.4 0 0 1 0 12l1.3 1.3a10.2 10.2 0 0 0 0-14.6z"/></svg>',
    muted: '<svg viewBox="0 0 24 24"><path d="M4 9.5h3.5L12 5.5v13l-4.5-4H4zM15.2 9.4l1.3-1.3 2.4 2.4 2.4-2.4 1.3 1.3-2.4 2.4 2.4 2.4-1.3 1.3-2.4-2.4-2.4 2.4-1.3-1.3 2.4-2.4z"/></svg>',
    loop: '<svg viewBox="0 0 24 24"><path d="M17 3l3 3-3 3M20 6H8a4 4 0 0 0-4 4v1M7 21l-3-3 3-3M4 18h12a4 4 0 0 0 4-4v-1"/></svg>',
  };

  let words = {};
  let opened = false, ready = false, keep = false, paused = false, muted = false, leaving = false, blocked = false;
  let volume = 0.5, countdown = 5, left = 0, timer = null, saving = null;

  const t = (key, vars = {}) => String(words[key] ?? '').replace(/\{(\w+)\}/g, (all, name) => (name in vars ? vars[name] : all));
  const clamp = (n, lo, hi) => Math.min(hi, Math.max(lo, n));
  // A file of the resource, from its root (the page is in ui/); nothing else.
  const file = path => (typeof path === 'string' && /^[\w-]+(\/[\w-][\w.-]*)*$/.test(path) ? '/' + path : '');
  // The slider goes as the ear hears: half way is a quarter of the power.
  const level = () => (muted ? 0 : volume * volume);

  function save() {
    clearTimeout(saving);
    saving = setTimeout(() => post('save', { volume, muted, keep }), 300);
  }

  // ---------------------------------------------------------------- what shows

  function draw() {
    $('enter').textContent = t('enter');
    $('hint').textContent = t('sound');
    $('play').innerHTML = paused ? ICONS.play : ICONS.pause;
    $('play').title = $('play').ariaLabel = paused ? t('play') : t('pause');
    $('mute').innerHTML = muted || volume === 0 ? ICONS.muted : ICONS.sound;
    $('mute').title = $('mute').ariaLabel = muted ? t('unmute') : t('mute');
    $('mute').setAttribute('aria-pressed', String(muted));
    $('volume').value = Math.round(volume * 100);
    $('volume').title = $('volume').ariaLabel = t('volume');
    $('volume').style.setProperty('--fill', `${Math.round(volume * 100)}%`);
    $('keep').hidden = countdown <= 0; // nothing to keep it from going: no button
    $('keep').innerHTML = ICONS.loop;
    $('keep').title = $('keep').ariaLabel = t('keep');
    $('keep').setAttribute('aria-pressed', String(keep));
    $('status').textContent = ready ? t('ready') : t('loading');
    $('count').textContent = ready && !keep && timer ? left : '';
    $('enter').hidden = !ready;
    $('hint').hidden = !blocked || paused || muted;
    screen.classList.toggle('ready', ready);
  }

  function theme(accent) {
    if (typeof accent !== 'string' || !/^#[0-9a-f]{6}$/i.test(accent)) return;
    const n = parseInt(accent.slice(1), 16);
    const light = (0.299 * (n >> 16) + 0.587 * ((n >> 8) & 255) + 0.114 * (n & 255)) / 255;
    document.documentElement.style.setProperty('--accent', accent);
    document.documentElement.style.setProperty('--on-accent', light > 0.6 ? '#23232c' : '#ffffff');
  }

  // ---------------------------------------------------------------- playing

  // The song, as far as the game lets a page play sound by itself: if it doesn't, the first
  // click or key starts it.
  function sing() {
    if (!song.src || paused) return;
    song.volume = level();
    song.play().then(() => { blocked = false; draw(); }).catch(() => { blocked = true; draw(); });
  }

  function setPaused(on) {
    paused = on;
    post('media', { paused });
    if (paused) {
      clip.pause();
      song.pause();
    } else {
      if (clip.src) clip.play().catch(() => {});
      sing();
    }
    draw();
  }

  function setMuted(on) {
    muted = on;
    song.volume = level();
    if (!muted) sing();
    save();
    draw();
  }

  function setVolume(v) {
    volume = clamp(Math.round(v * 100) / 100, 0, 1);
    if (volume > 0 && muted) muted = false;
    song.volume = level();
    sing();
    save();
    draw();
  }

  function setKeep(on) {
    keep = on;
    save();
    if (ready) (keep ? stopCountdown() : startCountdown());
    draw();
  }

  // ---------------------------------------------------------------- ready, and going in

  function stopCountdown() {
    clearInterval(timer);
    timer = null;
  }

  function startCountdown() {
    stopCountdown();
    if (countdown <= 0) return; // it waits for them
    left = countdown;
    timer = setInterval(() => {
      left -= 1;
      if (left <= 0) {
        stopCountdown();
        leave();
      }
      draw();
    }, 1000);
  }

  function leave() {
    if (leaving || !ready) return;
    leaving = true;
    stopCountdown();
    screen.classList.add('leaving');
    post('leaving');
    // The song fades with the picture.
    const from = song.volume, start = performance.now();
    const fade = now => {
      const k = clamp((now - start) / 900, 0, 1);
      song.volume = from * (1 - k);
      if (k < 1) requestAnimationFrame(fade);
    };
    requestAnimationFrame(fade);
    setTimeout(() => {
      clip.pause();
      song.pause();
      post('close');
    }, 950);
  }

  // ---------------------------------------------------------------- messages from the game

  const on = {
    open(m) {
      words = m.words && typeof m.words === 'object' ? m.words : words;
      volume = clamp(Number(m.volume) || 0, 0, 1);
      muted = m.muted === true;
      keep = m.keep === true;
      countdown = clamp(Math.floor(Number(m.countdown) || 0), 0, 60);
      theme(m.accent);
      document.documentElement.style.setProperty('--dim', String(clamp(Number(m.dim) || 0, 0, 1)));
      clip.style.objectFit = m.fit === 'contain' ? 'contain' : 'cover';
      if (!opened) {
        opened = true;
        if (file(m.video)) {
          clip.src = file(m.video);
          clip.play().catch(() => {});
        } else {
          screen.classList.add('no-video');
        }
        if (file(m.music)) {
          song.src = file(m.music);
          song.loop = true;
          song.preload = 'auto';
          sing();
        } else {
          screen.classList.add('no-music');
        }
      }
      screen.hidden = false;
      post('hello');
      draw();
    },
    ready() {
      if (ready) return;
      ready = true;
      if (!keep) startCountdown();
      draw();
    },
    words(m) {
      if (m.words && typeof m.words === 'object') words = m.words;
      draw();
    },
    theme(m) { theme(m.accent); },
    // The clip plays in parts, on pages under this one: this one's own clip and background give way.
    clip() {
      screen.classList.add('outside');
      clip.pause();
      clip.removeAttribute('src');
    },
    stop() {
      stopCountdown();
      clip.pause();
      song.pause();
      screen.hidden = true;
    },
  };

  window.addEventListener('message', ({ data }) => {
    if (data && typeof data.action === 'string' && Object.hasOwn(on, data.action)) on[data.action](data);
  });

  // ---------------------------------------------------------------- the player's hands

  clip.addEventListener('error', () => screen.classList.add('no-video'));
  song.addEventListener('error', () => { screen.classList.add('no-music'); blocked = false; draw(); });

  $('play').addEventListener('click', () => setPaused(!paused));
  $('mute').addEventListener('click', () => setMuted(!muted));
  $('volume').addEventListener('input', e => setVolume(Number(e.target.value) / 100));
  $('keep').addEventListener('click', () => setKeep(!keep));
  $('enter').addEventListener('click', leave);
  $('hint').addEventListener('click', sing);
  // A button keeps no focus after a click: Space and Enter are the shortcuts', not its.
  document.addEventListener('click', e => e.target.closest?.('button')?.blur());
  // Any click or key may be the one that lets the song play.
  document.addEventListener('pointerdown', () => { if (blocked) sing(); }, true);

  document.addEventListener('keydown', e => {
    if (!opened || leaving) return;
    if (blocked) sing();
    const key = e.key.toLowerCase();
    if (key === ' ' || key === 'spacebar') setPaused(!paused);
    else if (key === 'm') setMuted(!muted);
    else if (key === 'arrowup') setVolume(volume + 0.05);
    else if (key === 'arrowdown') setVolume(volume - 0.05);
    else if (key === 'k' && countdown > 0) setKeep(!keep);
    else if ((key === 'enter' || key === 'escape') && ready) leave();
    else return;
    e.preventDefault();
  });

  post('hello');

  // index.html?demo shows it in a browser, the game ready after six seconds.
  if (/[?&]demo\b/.test(location.search)) {
    on.open({
      words: { loading: 'Loading', ready: 'Ready', enter: 'Enter', keep: 'Keep watching, in a loop', play: 'Play', pause: 'Pause',
        mute: 'Mute', unmute: 'Sound on', volume: 'Volume', sound: 'Click for sound' },
      video: 'media/clip.webm', music: 'media/song.ogg', volume: 0.5, countdown: 5, dim: 0.2,
    });
    setTimeout(() => on.ready(), 6000);
  }
})();

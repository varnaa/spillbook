// Plays the films and clips on every page.
(() => {
  const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)').matches;

  // Browsers refuse to play until the reader has clicked or typed. That is expected, not an error:
  // the Play button stays on screen and the next click or key press tries again.
  const tryToPlay = video => video.play().catch(() => {});

  // The small silent clips play while they are in view.
  const clipsInView = new IntersectionObserver(entries => {
    for (const { target: clip, isIntersecting } of entries) {
      clip.near = isIntersecting; // the front page reads this when one clip follows another
      if (isIntersecting && !reducedMotion) tryToPlay(clip);
      else clip.pause();
    }
  }, { threshold: 0.35 });
  for (const clip of document.querySelectorAll('[data-clip], [data-show]')) {
    clip.controls = reducedMotion;
    clipsInView.observe(clip);
  }

  // The films play with sound. They start by themselves when the browser allows it;
  // when it does not, the first click or key press on the page starts them.
  function setUpPlayer(player) {
    const film = player.querySelector('video');
    const button = player.querySelector('button');
    let inView = false;
    let begun = false;
    let pausedByScrolling = false;

    const showButton = show => {
      button.hidden = !show;
      film.controls = !show;
    };
    const playOnFirstUse = event => {
      const usesSomethingElse = event.target.closest('a, button, input, textarea');
      if (!begun && inView && !reducedMotion && !usesSomethingElse) tryToPlay(film);
    };

    showButton(true);
    button.addEventListener('click', () => tryToPlay(film));
    document.addEventListener('click', playOnFirstUse);
    document.addEventListener('keydown', playOnFirstUse);
    film.addEventListener('playing', () => {
      begun = true;
      showButton(false);
    });
    film.addEventListener('ended', () => {
      if (document.fullscreenElement) document.exitFullscreen();
      button.textContent = 'Play again';
      showButton(true);
    });
    // The error comes from the <source> inside the video and does not bubble, so catch it on the way down.
    film.addEventListener('error', () => showButton(false), true);

    new IntersectionObserver(([entry]) => {
      inView = entry.isIntersecting;
      if (document.fullscreenElement) return;
      if (!inView) {
        pausedByScrolling = !film.paused;
        film.pause();
      } else if (pausedByScrolling || (!begun && !reducedMotion)) {
        tryToPlay(film);
      }
    }, { threshold: 0.3 }).observe(film);
  }
  document.querySelectorAll('.player').forEach(setUpPlayer);
})();

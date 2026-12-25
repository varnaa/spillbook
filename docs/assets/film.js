// The films always play with sound. They start by themselves when the browser allows it;
// when it does not, the first click or key press on the page starts them.
(() => {
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
  document.querySelectorAll('.player').forEach(player => {
    const film = player.querySelector('video'), button = player.querySelector('button');
    let near = false, begun = false, leftView = false;
    film.controls = false; button.hidden = false;
    const play = () => film.play().catch(() => {});
    film.addEventListener('playing', () => { begun = true; film.controls = true; button.hidden = true; });
    film.addEventListener('ended', () => { if (document.fullscreenElement) document.exitFullscreen(); film.controls = false; button.hidden = false; button.textContent = 'Play again'; });
    film.addEventListener('error', () => { film.controls = true; button.hidden = true; }, true);
    button.addEventListener('click', play);
    for (const kind of ['click', 'keydown']) document.addEventListener(kind, e => {
      if (!begun && near && !calm && !e.target.closest('a, button, input, textarea')) play();
    });
    new IntersectionObserver(([view]) => {
      near = view.isIntersecting;
      if (document.fullscreenElement) return;
      if (!near) { leftView = !film.paused; film.pause(); }
      else if (leftView || (!begun && !calm)) play();
    }, { threshold: 0.3 }).observe(film);
  });
})();

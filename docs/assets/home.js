// The home page: the sky at the top, and the clips that follow each other under Planets, Fonts and Themes.
const isCalm = matchMedia('(prefers-reduced-motion: reduce)').matches;

document.querySelectorAll('.show').forEach(startShow);
startSky(document.getElementById('sky'));

// One clip follows the other, and a button goes straight to its own.
function startShow(show) {
  const video = show.querySelector('video');
  const buttons = [...show.querySelectorAll('.t button')];
  let current = 0;

  function choose(index) {
    current = index;
    buttons.forEach((button, n) => button.setAttribute('aria-pressed', n === index));
    const clip = `assets/clips/${buttons[index].dataset.src}`;
    video.poster = `${clip}.webp`;
    video.src = `${clip}.mp4`;
    video.setAttribute('aria-label', buttons[index].textContent.trim());
  }

  // A browser may refuse to play. The poster is still there then.
  const play = () => video.play().catch(() => {});

  buttons.forEach((button, index) => {
    button.addEventListener('click', () => {
      choose(index);
      play();
    });
  });
  video.addEventListener('ended', () => {
    if (isCalm) return;
    choose((current + 1) % buttons.length);
    if (video.near) play();
  });
}

// The planets go round the sun on tilted ellipses. Sizes are in pixels for a sky 520 pixels wide, distances are
// parts of the sky's width and height, and speeds are in radians a second.
function startSky(sky) {
  const tilt = -14;
  const orbits = [
    { x: 0.21, y: 0.12075, colour: '#ff4f9e' },
    { x: 0.32, y: 0.1955, colour: '#ffbd00' },
    { x: 0.43, y: 0.28175, colour: '#b98af5' },
    { x: 0.54, y: 0.3795, colour: '#6a93ff' },
  ];
  const planets = [
    { name: 'budha', orbit: orbits[0], size: 62, start: 0.6, speed: 0.09 },
    { name: 'shukra', orbit: orbits[1], size: 60, start: 3.3, speed: 0.065 },
    { name: 'mangala', orbit: orbits[1], size: 72, start: 0.2, speed: 0.065 },
    { name: 'guru', orbit: orbits[2], size: 104, start: 2.5, speed: 0.045 },
    { name: 'chandra', orbit: orbits[2], size: 64, start: 5.6, speed: 0.045 },
    { name: 'shani', orbit: orbits[3], size: 150, start: 0.35, speed: 0.03 },
    { name: 'rahu', orbit: orbits[3], size: 74, start: 3.6, speed: 0.03 },
    { name: 'ketu', orbit: orbits[3], size: 68, start: 5.0, speed: 0.03 },
  ];
  const sun = { name: 'surya', size: 170 };
  const lines = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
  sky.append(lines);
  for (const body of [sun, ...planets]) {
    body.image = new Image();
    body.image.src = `assets/planets/${body.name}.svg`;
    body.image.alt = '';
    sky.append(body.image);
  }
  let width, height;

  function resize() {
    width = sky.clientWidth;
    height = sky.clientHeight;
    for (const body of [sun, ...planets]) {
      body.width = body.size * Math.min(1, width / 520);
      body.image.width = body.width;
    }
    drawLines();
    draw(performance.now());
  }

  function add(shape, attributes) {
    const element = document.createElementNS(lines.namespaceURI, shape);
    for (const [name, value] of Object.entries(attributes)) element.setAttribute(name, value);
    lines.append(element);
  }

  function drawLines() {
    lines.replaceChildren();
    const x = part => part * width;
    const y = part => part * height;
    for (const orbit of orbits) {
      add('ellipse', {
        cx: x(0.5),
        cy: y(0.5),
        rx: x(orbit.x),
        ry: y(orbit.y),
        fill: 'none',
        stroke: orbit.colour,
        'stroke-width': 2,
        transform: `rotate(${tilt} ${x(0.5)} ${y(0.5)})`,
      });
    }
    const comet = (from, to, colour, thickness) =>
      add('path', {
        d: `M${x(from[0])} ${y(from[1])}L${x(to[0])} ${y(to[1])}`,
        stroke: colour,
        'stroke-width': thickness,
        'stroke-linecap': 'round',
      });
    comet([0.98, 0.03], [0.74, 0.13], '#ff4f9e', 5);
    comet([0.97, 0.065], [0.8, 0.14], '#ffbd00', 3);
    add('circle', { cx: x(0.74), cy: y(0.13), r: 8, fill: '#fff' });
    comet([0.04, 0.98], [0.2, 0.9], '#6a93ff', 4);
    add('circle', { cx: x(0.2), cy: y(0.9), r: 6, fill: '#fff' });
  }

  function place(body, x, y) {
    body.image.style.transform = `translate(${x - body.width / 2}px, ${y - body.width / 2}px)`;
  }

  function draw(milliseconds) {
    const seconds = isCalm ? 0 : milliseconds / 1000;
    const angle = (tilt * Math.PI) / 180;
    place(sun, width / 2, height / 2);
    sun.image.style.zIndex = 1;
    for (const planet of planets) {
      const turn = planet.start + seconds * planet.speed;
      const x = Math.cos(turn) * planet.orbit.x * width;
      const y = Math.sin(turn) * planet.orbit.y * height;
      place(
        planet,
        width / 2 + x * Math.cos(angle) - y * Math.sin(angle),
        height / 2 + x * Math.sin(angle) + y * Math.cos(angle),
      );
      // On the near half of its orbit a planet passes in front of the sun.
      planet.image.style.zIndex = y > 0 ? 2 : 0;
    }
  }

  resize();
  addEventListener('resize', resize);
  if (!isCalm) animateWhileVisible(sky, draw);
}

function animateWhileVisible(element, draw) {
  let request = 0;
  function step(milliseconds) {
    draw(milliseconds);
    request = requestAnimationFrame(step);
  }
  new IntersectionObserver(([entry]) => {
    cancelAnimationFrame(request);
    if (entry.isIntersecting) request = requestAnimationFrame(step);
  }).observe(element);
}

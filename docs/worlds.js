"use strict";

const layers = [...document.querySelectorAll("[data-parallax]")].map(element => ({
  element,
  viewport: element.closest(".hero, .game-art, .environment-shot"),
  rate: Number(element.dataset.parallax)
}));
const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
let framePending = false;

function paint() {
  framePending = false;
  const midpoint = window.innerHeight / 2;
  const offsets = layers.map(({ viewport, rate }) => {
    if (reducedMotion.matches) return 0;
    const { top, height } = viewport.getBoundingClientRect();
    const offset = (midpoint - top - height / 2) * rate;
    const limit = height * .12;
    return Math.max(-limit, Math.min(limit, offset));
  });
  for (const [index, { element }] of layers.entries()) {
    element.style.setProperty("--parallax-y", `${offsets[index]}px`);
  }
}

function queuePaint() {
  if (framePending) return;
  framePending = true;
  requestAnimationFrame(paint);
}

window.addEventListener("scroll", queuePaint, { passive: true });
window.addEventListener("resize", queuePaint);
reducedMotion.addEventListener("change", queuePaint);
queuePaint();

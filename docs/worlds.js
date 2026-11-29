"use strict";

const scenes = document.querySelectorAll("[data-scene]");
const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
let framePending = false;

function paint() {
  framePending = false;
  for (const scene of scenes) {
    const { top } = scene.getBoundingClientRect();
    const drift = reducedMotion.matches ? 0 : Math.max(-22, Math.min(22, -top * .065));
    scene.style.setProperty("--drift", `${drift}px`);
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

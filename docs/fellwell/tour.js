(() => {
  "use strict";

  const tour = document.querySelector(".continuous-tour");
  const motion = window.matchMedia("(prefers-reduced-motion: reduce)");
  const scenes = [];
  for (const panel of tour.querySelector(".tour-panels").children) {
    const source = panel.querySelector(".environment-image");
    if (source.src !== scenes.at(-1)?.source.src) scenes.push({ panel, source });
  }
  const stage = document.createElement("div");
  stage.className = "tour-stage";
  stage.setAttribute("aria-hidden", "true");

  const images = new Map();
  const layers = scenes.map(({ source }) => {
    if (!images.has(source.src)) {
      const img = new Image();
      img.alt = "";
      img.src = source.src;
      img.style.opacity = "0";
      images.set(source.src, img);
      stage.append(img);
    }
    return images.get(source.src);
  });

  let frame = 0;
  let ready = false;

  function paint() {
    frame = 0;
    const stageHeight = stage.clientHeight;
    const focus = stageHeight * .5;
    const edges = scenes.map(({ panel }) => panel.getBoundingClientRect().top);
    const previous = edges.findLastIndex(edge => edge < focus - stageHeight * .23);
    const from = Math.max(0, previous);
    const to = Math.min(from + 1, layers.length - 1);
    const blendProgress = (focus + stageHeight * .23 - edges[to]) / (stageHeight * .46);
    const blend = Math.min(1, Math.max(0, blendProgress));
    const eased = blend * blend * (3 - 2 * blend);

    for (const [index, layer] of layers.entries()) {
      const depth = index === from ? 0 : 1;
      const alpha = index === from ? 1 : index === to ? eased : 0;
      const drift = Math.min(stageHeight * .09, Math.max(-stageHeight * .09,
        (focus - edges[index] - stageHeight * .5) * .13));
      layer.style.opacity = String(alpha);
      layer.style.zIndex = String(depth);
      layer.style.transform = `translateY(${drift}px)`;
    }
  }

  function queuePaint() {
    if (tour.classList.contains("is-enhanced") && !frame) frame = requestAnimationFrame(paint);
  }

  function syncMotion() {
    if (ready && !motion.matches) {
      tour.prepend(stage);
      tour.classList.add("is-enhanced");
      paint();
    } else {
      tour.classList.remove("is-enhanced");
      stage.remove();
    }
  }

  window.addEventListener("scroll", queuePaint, { passive: true });
  window.addEventListener("resize", queuePaint);
  motion.addEventListener("change", syncMotion);

  Promise.all([...images.values()].map(img => img.decode())).then(() => {
    ready = true;
    syncMotion();
  }).catch(() => { /* Keep the inline scenery if a backdrop fails. */ });
})();

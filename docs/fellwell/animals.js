(() => {
  "use strict";

  const motion = window.matchMedia("(prefers-reduced-motion: reduce)");

  for (const animal of document.querySelectorAll("[data-animal-motion], [data-animal-gesture]")) {
    const still = animal.getAttribute("src");
    const clip = animal.dataset.animalMotion;
    const duration = Number(animal.dataset.animalGesture ?? 3600);
    let activeUrl;
    let pendingClip;
    let timer;
    let visible = false;
    let revision = 0;

    function reset() {
      clearTimeout(timer);
      animal.classList.remove("animal-moving");
      if (activeUrl) {
        animal.src = still;
        URL.revokeObjectURL(activeUrl);
        activeUrl = undefined;
      }
    }

    function schedule(delay) {
      timer = setTimeout(play, delay);
    }

    async function play() {
      const current = revision;
      if (clip) {
        pendingClip ??= fetch(clip).then(response => {
          if (!response.ok) throw new Error("Animal animation unavailable");
          return response.blob();
        });
        try {
          const frames = await pendingClip;
          if (current !== revision) return;
          activeUrl = URL.createObjectURL(frames);
          animal.src = activeUrl;
        } catch {
          pendingClip = undefined;
          if (current === revision) schedule(8000 + Math.random() * 6000);
          return;
        }
      }

      animal.classList.add("animal-moving");
      timer = setTimeout(() => {
        reset();
        schedule(3200 + Math.random() * 7000);
      }, duration);
    }

    function sync() {
      revision += 1;
      reset();
      if (visible && !motion.matches && !document.hidden) schedule(250 + Math.random() * 2800);
    }

    const observer = new IntersectionObserver(([entry]) => {
      visible = entry.isIntersecting;
      sync();
    }, { threshold: .25 });
    observer.observe(animal);
    motion.addEventListener("change", sync);
    document.addEventListener("visibilitychange", sync);
  }
})();

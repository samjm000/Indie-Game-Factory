(() => {
  "use strict";

  const button = document.querySelector(".guinea-play");
  const status = document.querySelector(".animal-play-status");
  const pigs = [...document.querySelectorAll("[data-animal-motion]")];
  const clips = new Map();
  const playback = new Map();

  button.hidden = false;
  button.addEventListener("click", async () => {
    button.disabled = true;
    status.hidden = true;
    try {
      const blobs = await Promise.all(pigs.map(async pig => {
        const url = pig.dataset.animalMotion;
        if (!clips.has(url)) {
          const response = await fetch(url);
          if (!response.ok) throw new Error("Guinea pig clip failed to load");
          clips.set(url, await response.blob());
        }
        return clips.get(url);
      }));
      pigs.forEach((pig, index) => {
        const oldUrl = playback.get(pig);
        const url = URL.createObjectURL(blobs[index]);
        playback.set(pig, url);
        pig.src = url;
        if (oldUrl) URL.revokeObjectURL(oldUrl);
      });
      button.textContent = "Replay the guinea pigs";
    } catch {
      status.textContent = "The animation couldn’t load. Try again in a moment.";
      status.hidden = false;
    } finally {
      button.disabled = false;
    }
  });
})();

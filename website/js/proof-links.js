// Copy a stable fragment, independent of how the reader reached the proof.
(function () {
  if (!navigator.clipboard?.writeText) return;
  for (const section of document.querySelectorAll("main section[id^='res-']")) {
    const source = section.querySelector(":scope > details.node-lean");
    if (!source) continue;
    const copy = document.createElement("button");
    copy.className = "proof-copy";
    copy.type = "button";
    const title = section.querySelector("h4").textContent.trim();
    copy.setAttribute("aria-label", "Copy link to " + title);
    copy.setAttribute("aria-live", "polite");
    copy.textContent = "Copy link";
    let reset;
    copy.addEventListener("click", async () => {
      const target = new URL(location.href);
      target.hash = section.id;
      try {
        await navigator.clipboard.writeText(target.href);
        copy.textContent = "Copied";
      } catch {
        // Native links also support copying on browsers without clipboard access.
        const link = document.createElement("a");
        link.href = target.href;
        link.textContent = "Link to this result";
        copy.replaceWith(link);
      }
      clearTimeout(reset);
      reset = setTimeout(() => { copy.textContent = "Copy link"; }, 1600);
    });
    source.before(copy);
  }
})();

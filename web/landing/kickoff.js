(() => {
  "use strict";

  const byId = (id) => document.getElementById(id);
  const launch = byId("launch");
  const poster = byId("poster");
  const game = byId("game");
  const pitch = byId("pitch");
  const transfer = byId("transfer");
  const title = byId("headline");
  const progress = byId("progress");
  const meter = byId("meter");
  const theme = byId("theme");
  const radio = byId("radio");
  const fullscreen = byId("fullscreen");
  let frame = null;
  let observer = null;
  let slowTransfer = 0;

  // Reserve the same aspect ratio with and without the toolbar. Godot can
  // otherwise retain a letterboxed first viewport when entering fullscreen.
  const layout = new ResizeObserver(() => {
    if (frame && !document.fullscreenElement) sizePlayer();
  });
  function sizePlayer() {
    const height = pitch.clientHeight + game.querySelector(".bar").offsetHeight;
    frame.style.aspectRatio = pitch.clientWidth + " / " + Math.max(height, 1);
  }

  // Carry an explicit touch preview into a nested or direct launch.
  if (new URLSearchParams(location.search).get("touch") === "1") {
    launch.search = byId("direct").search = "?touch=1";
  }

  byId("controls").hidden = false;
  byId("controls").onclick = () => byId("guide").showModal();
  radio.hidden = false;
  theme.volume = 0.45;
  theme.onplaying = () => radio.setAttribute("aria-pressed", "true");
  theme.onpause = () => radio.setAttribute("aria-pressed", "false");
  radio.onclick = async () => {
    if (!theme.paused) return theme.pause();
    try {
      await theme.play();
    } catch (error) {
      if (error.name === "AbortError") return;
      byId("radio-label").textContent = "Music unavailable";
      radio.disabled = true;
    }
  };
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) theme.pause();
  });

  function stopTracking() {
    clearTimeout(slowTransfer);
    observer?.disconnect();
    observer = null;
  }

  function unload() {
    stopTracking();
    layout.disconnect();
    frame?.remove();
    frame = null;
    game.hidden = true;
  }

  function reset() {
    unload();
    poster.hidden = false;
    transfer.hidden = true;
    byId("invitation").hidden = false;
    radio.hidden = false;
    launch.focus();
  }

  function failed(message) {
    unload();
    title.textContent = "Game unavailable";
    byId("hint").textContent = message;
    byId("cancel").textContent = "Back";
    meter.textContent = "";
    progress.hidden = true;
  }

  function reveal() {
    stopTracking();
    poster.hidden = true;
    game.inert = false;
    fullscreen.hidden = !document.fullscreenEnabled || !frame.requestFullscreen;
    frame.contentDocument.getElementById("canvas")?.focus();
  }

  // Same-origin export. Observe the real Godot progress indicator without
  // downloading the pack twice or requiring a custom export template.
  function observeExport(event) {
    if (event.target !== frame) return;
    const doc = frame.contentDocument;
    const status = doc?.getElementById("status");
    if (!doc?.getElementById("canvas")) {
      failed("The game page didn’t load. Check your connection and try again.");
      return;
    }
    if (!status) return reveal();
    const native = doc.getElementById("status-progress");
    function update() {
      if (!frame || doc !== frame.contentDocument) return;
      if (!status.isConnected) return reveal();
      const notice = doc.getElementById("status-notice")?.textContent.trim();
      if (notice) return failed(notice);
      if (!native || native.position < 0) {
        meter.textContent = "";
        progress.removeAttribute("value");
        return;
      }
      progress.value = native.position;
      meter.textContent = Math.floor(native.position * 100) + "%";
      title.textContent = native.position === 1 ? "Starting game" : "Loading game";
    }
    observer = new MutationObserver(update);
    observer.observe(doc.body, { childList: true, subtree: true, attributeFilter: ["max", "value"] });
    update();
  }

  launch.onclick = (event) => {
    // Keep open-in-new-tab, keyboard navigation and the direct link intact.
    if (event.altKey || event.ctrlKey || event.metaKey || event.shiftKey || event.button) return;
    event.preventDefault();
    if (frame) return;
    theme.pause();
    radio.hidden = true;
    byId("invitation").hidden = true;
    transfer.hidden = false;
    title.textContent = "Loading game";
    title.focus();
    byId("hint").textContent = "Click or tap the title screen to start sound.";
    byId("cancel").textContent = "Cancel";
    progress.hidden = false;
    progress.removeAttribute("value");
    meter.textContent = "";
    if (location.protocol === "file:") {
      failed("Open this page from a local web server to load the game.");
      return;
    }

    game.inert = true;
    game.hidden = false;
    frame = document.createElement("iframe");
    frame.title = "Cobie Nukem";
    frame.allow = "autoplay; fullscreen; gamepad";
    frame.onload = observeExport;
    frame.src = launch.href;
    sizePlayer();
    pitch.append(frame);
    layout.observe(pitch);
    slowTransfer = setTimeout(() => {
      byId("hint").textContent = "The first download can take a while. You can also open the game directly.";
    }, 24000);
  };

  fullscreen.onclick = async () => {
    try {
      await frame.requestFullscreen();
      frame?.contentDocument.getElementById("canvas")?.focus();
    } catch {
      fullscreen.hidden = true;
    }
  };
  byId("cancel").onclick = reset;
  byId("leave").onclick = () => byId("confirm").showModal();
  byId("confirm").onclose = () => {
    if (frame) frame.contentWindow.focus();
    else launch.focus();
  };
  byId("end").onclick = reset;
})();

import { audio } from "./audio.js";

let deferredPrompt = null;

function isStandalone() {
  return window.matchMedia("(display-mode: standalone)").matches || window.navigator.standalone === true;
}

function isIos() {
  return /iphone|ipad|ipod/i.test(navigator.userAgent) || (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
}

export function initInstall(button, hint) {
  if ("serviceWorker" in navigator && window.isSecureContext) {
    window.addEventListener("load", () => {
      navigator.serviceWorker.register("sw.js").catch(() => {});
    });
  }

  const sync = () => {
    const standalone = isStandalone();
    document.documentElement.classList.toggle("is-standalone", standalone);
    button.hidden = standalone || (!deferredPrompt && !isIos());
  };

  window.addEventListener("beforeinstallprompt", (event) => {
    event.preventDefault();
    deferredPrompt = event;
    sync();
  });

  window.addEventListener("appinstalled", () => {
    deferredPrompt = null;
    hint.hidden = true;
    audio.play("confirmMenu");
    sync();
  });

  window.matchMedia("(display-mode: standalone)").addEventListener?.("change", sync);

  button.addEventListener("click", async () => {
    audio.play("confirmMenu");
    if (deferredPrompt) {
      const prompt = deferredPrompt;
      deferredPrompt = null;
      prompt.prompt();
      await prompt.userChoice.catch(() => null);
      sync();
      return;
    }
    hint.hidden = !hint.hidden;
  });

  hint.addEventListener("click", () => {
    hint.hidden = true;
  });

  sync();
}

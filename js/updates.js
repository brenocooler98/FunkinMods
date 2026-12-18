import { el, formatDate } from "./dom.js";
import { alphabet } from "./ui.js";
import { audio } from "./audio.js";

const STORAGE_KEY = "funkinmods.version";
const CHECK_INTERVAL = 5 * 60 * 1000;

let loadedVersion = null;
let dismissedVersion = null;
let screen = null;

function readSeen() {
  try {
    return localStorage.getItem(STORAGE_KEY);
  } catch {
    return null;
  }
}

function writeSeen(version) {
  try {
    localStorage.setItem(STORAGE_KEY, version);
  } catch {}
}

function compareVersions(a, b) {
  const pa = String(a).split(".").map((n) => parseInt(n, 10) || 0);
  const pb = String(b).split(".").map((n) => parseInt(n, 10) || 0);
  for (let i = 0; i < Math.max(pa.length, pb.length); i++) {
    const diff = (pa[i] ?? 0) - (pb[i] ?? 0);
    if (diff) return diff;
  }
  return 0;
}

async function fetchChangelog() {
  const url = new URL("changelog.json", document.baseURI);
  url.searchParams.set("t", Date.now());
  const res = await fetch(url, { cache: "no-store" });
  if (!res.ok) throw new Error("Failed to load changelog");
  const data = await res.json();
  return (Array.isArray(data) ? data : []).filter((entry) => entry?.version).sort((a, b) => compareVersions(b.version, a.version));
}

function entryBlock(entry, isLatest) {
  return el("article", { class: `update-entry${isLatest ? " is-latest" : ""}` }, [
    el("header", {}, [
      el("span", { class: "update-version", text: `v${entry.version}` }),
      entry.title ? el("strong", { text: entry.title }) : null,
      entry.date ? el("time", { datetime: entry.date, text: formatDate(Date.parse(`${entry.date}T00:00:00`) / 1000) }) : null
    ]),
    el("ul", {}, (entry.changes ?? []).map((change) => el("li", { text: change })))
  ]);
}

function ensureScreen() {
  if (screen) return screen;
  screen = el("dialog", { id: "update-screen", class: "update-screen", "aria-labelledby": "update-heading" });
  screen.addEventListener("cancel", (event) => {
    event.preventDefault();
    closeScreen();
  });
  document.body.append(screen);
  return screen;
}

function closeScreen() {
  if (!screen?.open) return;
  audio.play("cancelMenu");
  screen.classList.add("is-leaving");
  setTimeout(() => {
    screen.close();
    screen.classList.remove("is-leaving");
    document.body.classList.remove("modal-open");
  }, 220);
}

function showScreen(entries, { reload = false } = {}) {
  const dialog = ensureScreen();
  const latest = entries[0];
  const action = el("button", { class: "btn update-continue", type: "button", "aria-label": reload ? "Reload" : "Continue" }, alphabet(reload ? "Reload" : "Continue", 0.45));
  action.addEventListener("click", () => {
    audio.play("confirmMenu");
    if (reload) {
      writeSeen(latest.version);
      setTimeout(() => location.reload(), 250);
      return;
    }
    closeScreen();
  });
  const later = reload ? el("button", { class: "update-later", type: "button", text: "Later" }) : null;
  later?.addEventListener("click", () => closeScreen());
  if (reload) dismissedVersion = latest.version;
  dialog.replaceChildren(
    el("div", { class: "update-panel" }, [
      el("div", { class: "update-title", id: "update-heading", "aria-label": reload ? "New update available" : "New update" }, alphabet(reload ? "New update!" : "Updated!", 0.75, "alphabet update-bounce")),
      el("p", { class: "update-sub", text: reload ? `Version ${latest.version} is out. Reload to get it.` : `You are now on version ${latest.version}.` }),
      el("div", { class: "update-list" }, entries.map((entry, i) => entryBlock(entry, i === 0))),
      el("div", { class: "update-actions" }, [action, later])
    ])
  );
  if (!dialog.open) {
    dialog.showModal();
    document.body.classList.add("modal-open");
  }
  action.focus();
}

export async function initUpdates() {
  let entries;
  try {
    entries = await fetchChangelog();
  } catch {
    return;
  }
  if (!entries.length) return;
  const latest = entries[0];
  loadedVersion = latest.version;
  document.documentElement.dataset.version = latest.version;
  const seen = readSeen();
  writeSeen(latest.version);
  if (seen && compareVersions(latest.version, seen) > 0) {
    showScreen(entries.filter((entry) => compareVersions(entry.version, seen) > 0));
  }
  setInterval(checkForUpdate, CHECK_INTERVAL);
  document.addEventListener("visibilitychange", () => {
    if (document.visibilityState === "visible") checkForUpdate();
  });
}

let lastCheck = 0;

async function checkForUpdate() {
  if (!loadedVersion || Date.now() - lastCheck < 30000) return;
  lastCheck = Date.now();
  try {
    const entries = await fetchChangelog();
    const latest = entries[0];
    if (latest && compareVersions(latest.version, loadedVersion) > 0 && latest.version !== dismissedVersion && !screen?.open) {
      showScreen(entries.filter((entry) => compareVersions(entry.version, loadedVersion) > 0), { reload: true });
    }
  } catch {}
}

export function updateScreenOpen() {
  return Boolean(screen?.open);
}

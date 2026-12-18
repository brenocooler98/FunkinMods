import { applyBackgrounds, loadFont, Paths } from "./assets.js";
import { SparrowAtlas, AnimatedSprite } from "./sparrow.js";
import { AlphabetText, updateAlphabets } from "./alphabet.js";
import { audio } from "./audio.js";
import { fetchFeed, fetchTop, searchMods, fetchMod, PER_PAGE } from "./api.js";
import { createCard, createSkeletons, renderModDetail, renderError, alphabet, tagChip } from "./ui.js";
import { el } from "./dom.js";
import { initUpdates, updateScreenOpen } from "./updates.js";
import { initInstall } from "./install.js";

const TABS = [
  { id: "top", label: "Top" },
  { id: "new", label: "New" },
  { id: "updated", label: "Updated" },
  { id: "default", label: "Ripe" }
];

const grid = document.getElementById("grid");
const status = document.getElementById("status");
const sentinel = document.getElementById("sentinel");
const tabsNav = document.getElementById("tabs");
const searchForm = document.getElementById("search");
const searchInput = document.getElementById("search-input");
const modal = document.getElementById("modal");
const modalBody = document.getElementById("modal-body");
const modalClose = document.getElementById("modal-close");
const musicToggle = document.getElementById("music-toggle");
const heading = document.getElementById("feed-heading");
const titleSection = document.getElementById("title");
const tagBar = document.getElementById("tag-bar");
const MAX_TAGS = 14;
const MAX_AUTO_PAGES = 5;

const state = {
  mode: "top",
  query: "",
  page: 0,
  loading: false,
  complete: false,
  seen: new Set(),
  token: 0,
  count: 0,
  tag: null,
  tagCounts: new Map(),
  autoPages: 0
};

const sprites = [];
let logo = null;
let gf = null;
let danceLeft = false;
let lastBeat = -1;
let headingText = null;

async function setupTitle() {
  const logoCanvas = document.getElementById("logo");
  const gfCanvas = document.getElementById("gf");
  try {
    const [logoAtlas, gfAtlas] = await Promise.all([SparrowAtlas.load("logoBumpin"), SparrowAtlas.load("gfDanceTitle")]);
    logo = new AnimatedSprite(logoCanvas, logoAtlas, 0.62);
    logo.addByPrefix("bump", "logo bumpin", 24, false);
    logo.fitTo("bump");
    logo.play("bump");
    gf = new AnimatedSprite(gfCanvas, gfAtlas, 0.62);
    gf.addByIndices("danceLeft", "gfDance", [30, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], 24, false);
    gf.addByIndices("danceRight", "gfDance", [15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29], 24, false);
    gf.fitTo("danceRight");
    gf.play("danceRight");
    sprites.push(logo, gf);
    titleSection.classList.add("is-ready");
  } catch {
    titleSection.classList.add("is-fallback");
  }
}

function onBeat(beat) {
  logo?.play("bump");
  danceLeft = !danceLeft;
  gf?.play(danceLeft ? "danceLeft" : "danceRight");
  if (beat % 4 === 0) {
    titleSection.classList.remove("zoom");
    void titleSection.offsetWidth;
    titleSection.classList.add("zoom");
  }
}

let lastTime = performance.now();
const clockStart = performance.now();

function frame(now) {
  const dt = Math.min((now - lastTime) / 1000, 0.1);
  lastTime = now;
  const position = audio.songPosition() ?? (now - clockStart) / 1000;
  const beat = Math.floor(position * (audio.bpm / 60));
  if (beat !== lastBeat) {
    lastBeat = beat;
    onBeat(beat);
  }
  for (const sprite of sprites) sprite.update(dt);
  updateAlphabets(dt);
  requestAnimationFrame(frame);
}

function buildTabs() {
  for (const tab of TABS) {
    const button = el("button", { class: "tab", type: "button", dataset: { tab: tab.id }, "aria-label": tab.label }, alphabet(tab.label, 0.5));
    button.addEventListener("click", () => {
      audio.play("scrollMenu");
      location.hash = `#${tab.id}`;
    });
    tabsNav.append(button);
  }
}

function updateTabs() {
  for (const button of tabsNav.querySelectorAll(".tab")) {
    const active = state.mode === button.dataset.tab;
    button.classList.toggle("is-active", active);
    button.setAttribute("aria-pressed", String(active));
  }
}

function setHeading(text) {
  if (!headingText) {
    headingText = new AlphabetText(text, { scale: 0.55 });
    heading.append(headingText.canvas);
  } else {
    headingText.setText(text);
  }
  heading.setAttribute("aria-label", text);
}

function headingFor() {
  if (state.mode === "search") return `Results for "${state.query}"`;
  if (state.mode === "top") return "Top mods";
  if (state.mode === "new") return "Newest mods";
  if (state.mode === "updated") return "Recently updated";
  return "Ripe mods";
}

function setStatus(text) {
  status.textContent = text;
}

async function loadPage() {
  if (state.loading || state.complete) return;
  state.loading = true;
  const token = state.token;
  const skeletons = createSkeletons(state.page === 0 ? 9 : 3);
  grid.append(...skeletons);
  setStatus("Loading...");
  try {
    const nextPage = state.page + 1;
    let result;
    if (state.mode === "top") result = await fetchTop();
    else if (state.mode === "search") result = await searchMods(state.query, nextPage);
    else result = await fetchFeed(state.mode, nextPage);
    if (token !== state.token) return;
    skeletons.forEach((node) => node.remove());
    const fresh = result.items.filter((item) => !state.seen.has(item.id));
    for (const item of fresh) {
      state.seen.add(item.id);
      for (const tag of item.allTags) state.tagCounts.set(tag, (state.tagCounts.get(tag) ?? 0) + 1);
      grid.append(createCard(item, state.count++, openMod, selectTag));
    }
    state.page = nextPage;
    const exhausted = result.complete || result.items.length < PER_PAGE || state.mode === "top" || fresh.length === 0;
    state.complete = exhausted;
    if (state.count === 0) {
      grid.append(el("div", { class: "empty" }, [alphabet("No mods found", 0.6)]));
      setStatus("No mods found.");
    }
    renderTagBar();
    applyFilter();
  } catch (error) {
    if (token !== state.token) return;
    skeletons.forEach((node) => node.remove());
    state.complete = true;
    grid.append(renderError(navigator.onLine === false ? "You are offline. Feeds you already opened still work." : "Could not reach GameBanana. Try again in a moment.", () => {
      grid.querySelector(".error-box")?.remove();
      state.complete = false;
      loadPage();
    }));
    setStatus("Failed to load mods.");
  } finally {
    if (token === state.token) state.loading = false;
    if (token === state.token && !state.complete && sentinelVisible && (!state.tag || state.autoPages++ < MAX_AUTO_PAGES)) loadPage();
  }
}

function resetFeed(mode, query = "") {
  state.mode = mode;
  state.query = query;
  state.page = 0;
  state.complete = false;
  state.loading = false;
  state.seen.clear();
  state.count = 0;
  state.tag = null;
  state.tagCounts.clear();
  state.autoPages = 0;
  tagBar.replaceChildren();
  tagBar.hidden = true;
  state.token++;
  grid.replaceChildren();
  updateTabs();
  setHeading(headingFor());
  searchInput.value = mode === "search" ? query : "";
  loadPage();
}

function cardTags(card) {
  return card.dataset.tags ? card.dataset.tags.split("\u001f") : [];
}

function applyFilter() {
  const cards = grid.querySelectorAll(".card:not(.skeleton)");
  let visible = 0;
  for (const card of cards) {
    const show = !state.tag || cardTags(card).includes(state.tag);
    card.hidden = !show;
    if (show) visible++;
  }
  grid.querySelector(".filter-empty")?.remove();
  if (state.tag && visible === 0 && state.count > 0) {
    grid.append(el("div", { class: "empty filter-empty" }, [alphabet("No matches yet", 0.5), el("p", { text: state.complete ? "No loaded mod has this tag." : "Scroll to load more mods." })]));
  }
  if (state.count === 0) return;
  const more = state.complete ? "" : " Scroll for more.";
  setStatus(state.tag ? `${visible} of ${state.count} loaded mods tagged "${state.tag}".${more}` : `${state.count} mods loaded.${more}`);
}

function renderTagBar() {
  const top = [...state.tagCounts.entries()].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])).slice(0, MAX_TAGS).map(([tag]) => tag);
  if (state.tag && !top.includes(state.tag)) top.unshift(state.tag);
  if (!top.length) {
    tagBar.hidden = true;
    return;
  }
  const all = el("button", { class: `chip chip-tag chip-all${state.tag ? "" : " is-active"}`, type: "button", text: "All" });
  all.addEventListener("click", () => {
    audio.play("cancelMenu");
    selectTag(null);
  });
  tagBar.replaceChildren(all, ...top.map((tag) => {
    const chip = tagChip(tag, selectTag, tag === state.tag);
    chip.append(el("small", { text: ` ${state.tagCounts.get(tag) ?? 0}` }));
    return chip;
  }));
  tagBar.hidden = false;
}

function selectTag(tag) {
  state.tag = tag === state.tag ? null : tag;
  state.autoPages = 0;
  renderTagBar();
  applyFilter();
  tagBar.scrollIntoView({ block: "nearest", behavior: "smooth" });
  if (state.tag && sentinelVisible && !state.complete) loadPage();
}

let sentinelVisible = false;
const observer = new IntersectionObserver((entries) => {
  sentinelVisible = entries.some((entry) => entry.isIntersecting);
  if (sentinelVisible) loadPage();
}, { rootMargin: "600px 0px" });
observer.observe(sentinel);

let modalToken = 0;
let returnHash = "#top";

function openMod(mod) {
  location.hash = `#mod/${mod.id}`;
}

async function showMod(id) {
  const token = ++modalToken;
  modalBody.replaceChildren(el("div", { class: "modal-loading" }, [alphabet("Loading", 0.6)]));
  finishClose?.();
  if (!modal.open) {
    modal.showModal();
    document.body.classList.add("modal-open");
  }
  modal.scrollTop = 0;
  try {
    const mod = await fetchMod(id);
    if (token !== modalToken) return;
    modalBody.replaceChildren(renderModDetail(mod, (tag) => {
      location.hash = returnHash;
      selectTag(tag);
    }));
    document.title = `${mod.name} | FunkinMods`;
  } catch (error) {
    if (token !== modalToken) return;
    modalBody.replaceChildren(renderError(error.message || "Could not load this mod.", () => showMod(id)));
  }
}

let finishClose = null;

function closeModal(fromRoute = false) {
  if (!modal.open || finishClose) return;
  modalToken++;
  document.title = "FunkinMods";
  modal.classList.add("is-closing");
  let timer = 0;
  const onEnd = (event) => {
    if (event.target.classList?.contains("modal-panel")) finishClose?.();
  };
  finishClose = () => {
    clearTimeout(timer);
    modal.removeEventListener("animationend", onEnd);
    modal.classList.remove("is-closing");
    modal.close();
    document.body.classList.remove("modal-open");
    finishClose = null;
  };
  modal.addEventListener("animationend", onEnd);
  timer = setTimeout(() => finishClose?.(), 500);
  if (!fromRoute) {
    audio.play("cancelMenu");
    location.hash = returnHash;
  }
}

modalClose.addEventListener("click", () => closeModal());
modal.addEventListener("cancel", (event) => {
  event.preventDefault();
  closeModal();
});
modal.addEventListener("click", (event) => {
  if (event.target === modal) closeModal();
});

function route() {
  const hash = decodeURIComponent(location.hash.slice(1));
  const [kind, ...rest] = hash.split("/");
  const arg = rest.join("/");
  if (kind === "mod" && /^\d+$/.test(arg)) {
    if (state.token === 0) resetFeed("top");
    showMod(arg);
    return;
  }
  closeModal(true);
  if (kind === "search" && arg.trim()) {
    returnHash = `#search/${encodeURIComponent(arg)}`;
    if (state.mode !== "search" || state.query !== arg) resetFeed("search", arg);
    return;
  }
  const tab = TABS.find((t) => t.id === kind)?.id ?? "top";
  returnHash = `#${tab}`;
  if (state.mode !== tab || state.token === 0) resetFeed(tab);
}

searchForm.addEventListener("submit", (event) => {
  event.preventDefault();
  const query = searchInput.value.trim();
  if (query.length < 2) {
    audio.play("cancelMenu");
    searchInput.focus();
    return;
  }
  audio.play("confirmMenu");
  location.hash = `#search/${encodeURIComponent(query)}`;
});

function updateMusicToggle() {
  musicToggle.classList.toggle("is-off", !audio.enabled);
  musicToggle.setAttribute("aria-pressed", String(audio.enabled));
  musicToggle.title = audio.enabled ? "Mute music and sounds" : "Turn on music and sounds";
}

musicToggle.addEventListener("click", (event) => {
  event.stopPropagation();
  audio.toggle();
});
audio.onChange(updateMusicToggle);

const unlock = () => {
  audio.unlock();
  window.removeEventListener("pointerdown", unlock);
  window.removeEventListener("keydown", unlock);
};
window.addEventListener("pointerdown", unlock);
window.addEventListener("keydown", unlock);

function columns() {
  const template = getComputedStyle(grid).gridTemplateColumns;
  return Math.max(1, template.split(" ").filter(Boolean).length);
}

document.addEventListener("keydown", (event) => {
  if (modal.open || updateScreenOpen()) return;
  const target = event.target;
  if (target instanceof HTMLInputElement || target instanceof HTMLTextAreaElement) {
    if (event.key === "Escape") target.blur();
    return;
  }
  if (event.key === "/") {
    event.preventDefault();
    searchInput.focus();
    return;
  }
  const moves = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -columns(), ArrowDown: columns() };
  if (!(event.key in moves)) return;
  const cards = [...grid.querySelectorAll(".card:not(.skeleton):not([hidden])")];
  if (!cards.length) return;
  event.preventDefault();
  const current = cards.indexOf(document.activeElement);
  const next = current === -1 ? 0 : Math.min(cards.length - 1, Math.max(0, current + moves[event.key]));
  if (next !== current) {
    cards[next].focus();
    cards[next].scrollIntoView({ block: "nearest", behavior: "smooth" });
    audio.play("scrollMenu");
  }
});

async function init() {
  applyBackgrounds();
  updateMusicToggle();
  buildTabs();
  loadFont("FunkinOptions", Paths.uiFont("FunkinOptions.otf")).then(() => document.documentElement.classList.add("fonts-ready")).catch(() => {});
  audio.loadMeta();
  setupTitle();
  initUpdates();
  initInstall(document.getElementById("install-button"), document.getElementById("install-hint"));
  window.addEventListener("hashchange", route);
  route();
  requestAnimationFrame(frame);
}

init();

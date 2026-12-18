const VERSION = "1.4.0";
const SHELL_CACHE = `funkinmods-shell-${VERSION}`;
const ASSET_CACHE = "funkinmods-assets-v1";
const IMAGE_CACHE = "funkinmods-images-v1";
const API_CACHE = "funkinmods-api-v1";
const IMAGE_LIMIT = 300;
const API_LIMIT = 120;

const SHELL = [
  "./",
  "index.html",
  "css/style.css",
  "js/main.js",
  "js/api.js",
  "js/assets.js",
  "js/alphabet.js",
  "js/audio.js",
  "js/dom.js",
  "js/sanitize.js",
  "js/sparrow.js",
  "js/ui.js",
  "js/updates.js",
  "js/install.js",
  "changelog.json",
  "manifest.webmanifest",
  "icons/icon-192.png",
  "icons/icon-512.png",
  "icons/favicon-32.png"
];

self.addEventListener("install", (event) => {
  event.waitUntil(caches.open(SHELL_CACHE).then((cache) => cache.addAll(SHELL)).then(() => self.skipWaiting()));
});

self.addEventListener("activate", (event) => {
  const keep = new Set([SHELL_CACHE, ASSET_CACHE, IMAGE_CACHE, API_CACHE]);
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((key) => !keep.has(key)).map((key) => caches.delete(key))))
      .then(() => self.clients.claim())
  );
});

async function trim(cacheName, limit) {
  const cache = await caches.open(cacheName);
  const keys = await cache.keys();
  for (let i = 0; i < keys.length - limit; i++) await cache.delete(keys[i]);
}

async function networkFirst(request, cacheName, limit) {
  const cache = await caches.open(cacheName);
  try {
    const response = await fetch(request);
    if (response.ok) {
      cache.put(request, response.clone());
      if (limit) trim(cacheName, limit);
    }
    return response;
  } catch (error) {
    const cached = await cache.match(request, { ignoreSearch: cacheName === SHELL_CACHE });
    if (cached) return cached;
    if (request.mode === "navigate") {
      const shell = await cache.match("index.html");
      if (shell) return shell;
    }
    throw error;
  }
}

async function cacheFirst(request, cacheName, limit) {
  const cache = await caches.open(cacheName);
  const cached = await cache.match(request);
  if (cached) return cached;
  const response = await fetch(request);
  if (response.ok || response.type === "opaque") {
    cache.put(request, response.clone());
    if (limit) trim(cacheName, limit);
  }
  return response;
}

self.addEventListener("fetch", (event) => {
  const { request } = event;
  if (request.method !== "GET") return;
  const url = new URL(request.url);
  if (url.origin === self.location.origin) {
    if (url.pathname.endsWith("changelog.json")) return;
    event.respondWith(networkFirst(request, SHELL_CACHE));
    return;
  }
  if (url.hostname === "raw.githubusercontent.com" && url.pathname.startsWith("/FunkinCrew/")) {
    event.respondWith(cacheFirst(request, ASSET_CACHE));
    return;
  }
  if (url.hostname === "images.gamebanana.com") {
    event.respondWith(cacheFirst(request, IMAGE_CACHE, IMAGE_LIMIT));
    return;
  }
  if (url.hostname === "gamebanana.com" && url.pathname.startsWith("/apiv11/")) {
    event.respondWith(networkFirst(request, API_CACHE, API_LIMIT));
  }
});

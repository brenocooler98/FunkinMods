export const ASSET_BASE = "https://raw.githubusercontent.com/FunkinCrew/funkin.assets/main/";
export const PLAYTEST_BASE = "https://raw.githubusercontent.com/FunkinCrew/funkin.assets/preview/public-playtest/";

export const Paths = {
  image: (key) => `${ASSET_BASE}preload/images/${key}.png`,
  xml: (key) => `${ASSET_BASE}preload/images/${key}.xml`,
  sound: (key) => `${ASSET_BASE}preload/sounds/${key}.mp3`,
  music: (key) => `${ASSET_BASE}preload/music/${key}/${key}.mp3`,
  musicMeta: (key) => `${ASSET_BASE}preload/music/${key}/${key}-metadata.json`,
  font: (file) => `${ASSET_BASE}fonts/${file}`,
  uiFont: (file) => `${PLAYTEST_BASE}ui/fonts/${file}`
};

const imageCache = new Map();

export function loadImage(url) {
  if (imageCache.has(url)) return imageCache.get(url);
  const promise = new Promise((resolve, reject) => {
    const img = new Image();
    img.crossOrigin = "anonymous";
    img.decoding = "async";
    img.onload = () => resolve(img);
    img.onerror = () => reject(new Error(`Failed to load ${url}`));
    img.src = url;
  });
  imageCache.set(url, promise);
  return promise;
}

export async function loadText(url) {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`Failed to load ${url}`);
  return res.text();
}

export async function loadJson(url) {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`Failed to load ${url}`);
  return res.json();
}

export async function loadFont(family, url) {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`Failed to load font ${url}`);
  const face = new FontFace(family, await res.arrayBuffer());
  await face.load();
  document.fonts.add(face);
  return face;
}

export async function applyBackgrounds() {
  const entries = [
    ["--menu-bg", Paths.image("menuBG")],
    ["--menu-desat", Paths.image("menuDesat")],
    ["--menu-magenta", Paths.image("menuBGMagenta")]
  ];
  for (const [name, url] of entries) {
    document.documentElement.style.setProperty(name, `url("${url}")`);
  }
}

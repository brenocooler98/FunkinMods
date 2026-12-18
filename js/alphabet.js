import { SparrowAtlas } from "./sparrow.js";

const SYMBOLS = {
  "&": "-andpersand-",
  "'": "-apostraphie-",
  "\\": "-back slash-",
  ",": "-comma-",
  "-": "-dash-",
  "!": "-exclamation point-",
  "/": "-forward slash-",
  ">": "-greater than-",
  "<": "-less than-",
  ".": "-period-",
  "?": "-question mark-",
  "\u201C": "-start quote-",
  "\u201D": "-end quote-",
  "\u2665": "-heart-",
  "\u2190": "-left arrow-",
  "\u2192": "-right arrow-",
  "\u2191": "-up arrow-",
  "\u2193": "-down arrow-",
  "\u00D7": "-multiply x-"
};

const SPACE_WIDTH = 40;
const LINE_HEIGHT = 74;
const FPS = 24;
const instances = new Set();
let atlasPromise = null;

function getAtlas() {
  if (!atlasPromise) atlasPromise = SparrowAtlas.load("fonts/bold");
  return atlasPromise;
}

function prefixFor(char, atlas) {
  if (SYMBOLS[char]) return SYMBOLS[char];
  if (char === "\"") return "-start quote-";
  const upper = char.toUpperCase();
  if (atlas.byPrefix.has(upper)) return upper;
  return null;
}

export class AlphabetText {
  constructor(text, { scale = 1, className = "alphabet", label } = {}) {
    this.text = text;
    this.scale = scale;
    this.canvas = document.createElement("canvas");
    this.canvas.className = className;
    this.canvas.setAttribute("role", "img");
    this.canvas.setAttribute("aria-label", label ?? text);
    this.ctx = this.canvas.getContext("2d");
    this.frame = 0;
    this.elapsed = 0;
    this.ready = getAtlas().then((atlas) => {
      this.atlas = atlas;
      this.layout();
      this.draw();
      instances.add(this);
      return this;
    });
  }

  setText(text) {
    this.text = text;
    this.canvas.setAttribute("aria-label", text);
    if (this.atlas) {
      this.layout();
      this.draw();
    }
  }

  layout() {
    this.glyphs = [];
    let x = 0;
    let width = 0;
    let y = 0;
    for (const char of this.text) {
      if (char === "\n") {
        width = Math.max(width, x);
        x = 0;
        y += LINE_HEIGHT;
        continue;
      }
      if (char === " ") {
        x += SPACE_WIDTH;
        continue;
      }
      const prefix = prefixFor(char, this.atlas);
      if (prefix) {
        const frames = this.atlas.animation(prefix);
        const first = frames[0];
        this.glyphs.push({ frames, x, y, char });
        x += first.frameWidth + 2;
      } else {
        this.glyphs.push({ frames: null, x, y, char });
        x += 46;
      }
    }
    width = Math.max(width, x);
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    this.dpr = dpr;
    const pad = 6;
    this.cssWidth = Math.max(1, Math.ceil((width + pad * 2) * this.scale));
    this.cssHeight = Math.ceil((y + LINE_HEIGHT + pad * 2) * this.scale);
    this.canvas.width = Math.ceil(this.cssWidth * dpr);
    this.canvas.height = Math.ceil(this.cssHeight * dpr);
    this.canvas.style.width = `${this.cssWidth}px`;
    this.canvas.style.height = `${this.cssHeight}px`;
    this.pad = pad;
  }

  draw() {
    const ctx = this.ctx;
    const s = this.scale * this.dpr;
    ctx.clearRect(0, 0, this.canvas.width, this.canvas.height);
    for (const glyph of this.glyphs) {
      const baseX = (glyph.x + this.pad) * s;
      if (!glyph.frames) {
        ctx.save();
        ctx.font = `${64 * s}px FunkinOptions, sans-serif`;
        ctx.textBaseline = "bottom";
        ctx.lineWidth = 8 * s;
        ctx.strokeStyle = "#000";
        ctx.fillStyle = "#fff";
        const bottom = (glyph.y + this.pad + LINE_HEIGHT - 2) * s;
        ctx.strokeText(glyph.char, baseX, bottom);
        ctx.fillText(glyph.char, baseX, bottom);
        ctx.restore();
        continue;
      }
      const frame = glyph.frames[this.frame % glyph.frames.length];
      const bottom = glyph.y + this.pad + LINE_HEIGHT;
      const top = bottom - frame.frameHeight;
      this.atlas.drawFrame(ctx, frame, baseX, top * s, s);
    }
  }

  update(dt) {
    this.elapsed += dt;
    const step = 1 / FPS;
    if (this.elapsed < step) return;
    this.frame += Math.floor(this.elapsed / step);
    this.elapsed %= step;
    if (this.canvas.isConnected) this.draw();
  }

  destroy() {
    instances.delete(this);
  }
}

export function updateAlphabets(dt) {
  for (const instance of instances) {
    if (!instance.canvas.isConnected) {
      instances.delete(instance);
      continue;
    }
    instance.update(dt);
  }
}

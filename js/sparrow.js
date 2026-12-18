import { loadImage, loadText, Paths } from "./assets.js";

const atlasCache = new Map();

function parseFrames(xmlText) {
  const doc = new DOMParser().parseFromString(xmlText.replace(/^\uFEFF/, ""), "application/xml");
  const frames = [];
  for (const node of doc.querySelectorAll("SubTexture")) {
    const num = (attr, fallback = 0) => {
      const value = node.getAttribute(attr);
      return value === null ? fallback : parseFloat(value);
    };
    const width = num("width");
    const height = num("height");
    frames.push({
      name: node.getAttribute("name"),
      x: num("x"),
      y: num("y"),
      width,
      height,
      frameX: num("frameX"),
      frameY: num("frameY"),
      frameWidth: num("frameWidth", width),
      frameHeight: num("frameHeight", height),
      rotated: node.getAttribute("rotated") === "true"
    });
  }
  return frames;
}

export class SparrowAtlas {
  constructor(image, frames) {
    this.image = image;
    this.frames = frames;
    this.byPrefix = new Map();
    for (const frame of frames) {
      const prefix = frame.name.replace(/\d{4}$/, "");
      if (!this.byPrefix.has(prefix)) this.byPrefix.set(prefix, []);
      this.byPrefix.get(prefix).push(frame);
    }
  }

  static load(key) {
    if (atlasCache.has(key)) return atlasCache.get(key);
    const promise = Promise.all([loadImage(Paths.image(key)), loadText(Paths.xml(key))])
      .then(([image, xml]) => new SparrowAtlas(image, parseFrames(xml)));
    atlasCache.set(key, promise);
    return promise;
  }

  animation(prefix) {
    return this.byPrefix.get(prefix) ?? [];
  }

  drawFrame(ctx, frame, dx, dy, scale = 1) {
    if (!frame) return;
    const ox = dx - frame.frameX * scale;
    const oy = dy - frame.frameY * scale;
    if (frame.rotated) {
      ctx.save();
      ctx.translate(ox, oy + frame.width * scale);
      ctx.rotate(-Math.PI / 2);
      ctx.drawImage(this.image, frame.x, frame.y, frame.height, frame.width, 0, 0, frame.height * scale, frame.width * scale);
      ctx.restore();
      return;
    }
    ctx.drawImage(this.image, frame.x, frame.y, frame.width, frame.height, ox, oy, frame.width * scale, frame.height * scale);
  }
}

export class AnimatedSprite {
  constructor(canvas, atlas, scale = 1) {
    this.canvas = canvas;
    this.ctx = canvas.getContext("2d");
    this.atlas = atlas;
    this.scale = scale;
    this.animations = new Map();
    this.current = null;
    this.frameIndex = 0;
    this.elapsed = 0;
    this.finished = true;
  }

  addByPrefix(name, prefix, fps = 24, loop = false) {
    this.animations.set(name, { frames: this.atlas.animation(prefix), fps, loop });
  }

  addByIndices(name, prefix, indices, fps = 24, loop = false) {
    const source = this.atlas.animation(prefix);
    this.animations.set(name, { frames: indices.map((i) => source[i]).filter(Boolean), fps, loop });
  }

  fitTo(name) {
    const anim = this.animations.get(name);
    const ref = anim?.frames[0];
    if (!ref) return;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    this.canvas.width = Math.ceil(ref.frameWidth * this.scale * dpr);
    this.canvas.height = Math.ceil(ref.frameHeight * this.scale * dpr);
    this.renderScale = this.scale * dpr;
  }

  play(name, force = true) {
    if (!force && this.current === name && !this.finished) return;
    this.current = name;
    this.frameIndex = 0;
    this.elapsed = 0;
    this.finished = false;
    this.draw();
  }

  update(dt) {
    const anim = this.animations.get(this.current);
    if (!anim || anim.frames.length === 0 || this.finished) return;
    this.elapsed += dt;
    const step = 1 / anim.fps;
    let changed = false;
    while (this.elapsed >= step) {
      this.elapsed -= step;
      this.frameIndex++;
      changed = true;
      if (this.frameIndex >= anim.frames.length) {
        if (anim.loop) {
          this.frameIndex = 0;
        } else {
          this.frameIndex = anim.frames.length - 1;
          this.finished = true;
          break;
        }
      }
    }
    if (changed) this.draw();
  }

  draw() {
    const anim = this.animations.get(this.current);
    if (!anim) return;
    this.ctx.clearRect(0, 0, this.canvas.width, this.canvas.height);
    this.atlas.drawFrame(this.ctx, anim.frames[this.frameIndex], 0, 0, this.renderScale ?? this.scale);
  }
}

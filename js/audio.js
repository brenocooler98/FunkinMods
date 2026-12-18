import { Paths, loadJson } from "./assets.js";

const SFX_KEYS = ["scrollMenu", "confirmMenu", "cancelMenu"];
const STORAGE_KEY = "funkinmods.audio";

class AudioManager {
  constructor() {
    this.ctx = null;
    this.buffers = new Map();
    this.musicSource = null;
    this.musicStartedAt = 0;
    this.bpm = 102;
    this.enabled = this.readPref();
    this.listeners = new Set();
    this.lastScroll = 0;
  }

  readPref() {
    try {
      return localStorage.getItem(STORAGE_KEY) !== "off";
    } catch {
      return true;
    }
  }

  writePref() {
    try {
      localStorage.setItem(STORAGE_KEY, this.enabled ? "on" : "off");
    } catch {}
  }

  async loadMeta() {
    try {
      const meta = await loadJson(Paths.musicMeta("freakyMenu"));
      const bpm = meta?.timeChanges?.[0]?.bpm;
      if (bpm) this.bpm = bpm;
    } catch {}
    return this.bpm;
  }

  ensureContext() {
    if (this.ctx) return this.ctx;
    const Ctx = window.AudioContext || window.webkitAudioContext;
    if (!Ctx) return null;
    this.ctx = new Ctx();
    this.master = this.ctx.createGain();
    this.master.connect(this.ctx.destination);
    this.musicGain = this.ctx.createGain();
    this.musicGain.gain.value = 0.7;
    this.musicGain.connect(this.master);
    for (const key of SFX_KEYS) this.loadBuffer(key, Paths.sound(key));
    return this.ctx;
  }

  loadBuffer(key, url) {
    if (this.buffers.has(key)) return this.buffers.get(key);
    const promise = fetch(url)
      .then((res) => {
        if (!res.ok) throw new Error(`Failed to load ${url}`);
        return res.arrayBuffer();
      })
      .then((data) => new Promise((resolve, reject) => this.ctx.decodeAudioData(data, resolve, reject)));
    promise.catch(() => this.buffers.delete(key));
    this.buffers.set(key, promise);
    return promise;
  }

  async unlock() {
    const ctx = this.ensureContext();
    if (!ctx) return;
    if (ctx.state === "suspended") await ctx.resume();
    if (this.enabled) this.startMusic();
  }

  async startMusic() {
    if (!this.ctx || this.musicSource) return;
    try {
      const buffer = await this.loadBuffer("freakyMenu", Paths.music("freakyMenu"));
      if (this.musicSource || !this.enabled) return;
      const source = this.ctx.createBufferSource();
      source.buffer = buffer;
      source.loop = true;
      source.connect(this.musicGain);
      source.start();
      this.musicSource = source;
      this.musicStartedAt = this.ctx.currentTime;
      this.emit();
    } catch {}
  }

  stopMusic() {
    if (!this.musicSource) return;
    try {
      this.musicSource.stop();
    } catch {}
    this.musicSource.disconnect();
    this.musicSource = null;
    this.emit();
  }

  toggle() {
    this.enabled = !this.enabled;
    this.writePref();
    if (this.enabled) {
      this.unlock();
      this.play("confirmMenu");
    } else {
      this.stopMusic();
    }
    this.emit();
    return this.enabled;
  }

  async play(key, volume = 1) {
    if (!this.enabled || !this.ctx || this.ctx.state !== "running") return;
    if (key === "scrollMenu") {
      const now = performance.now();
      if (now - this.lastScroll < 60) return;
      this.lastScroll = now;
    }
    try {
      const buffer = await this.buffers.get(key);
      if (!buffer) return;
      const source = this.ctx.createBufferSource();
      const gain = this.ctx.createGain();
      gain.gain.value = volume;
      source.buffer = buffer;
      source.connect(gain).connect(this.master);
      source.start();
    } catch {}
  }

  songPosition() {
    if (!this.ctx || !this.musicSource) return null;
    const duration = this.musicSource.buffer.duration;
    return (this.ctx.currentTime - this.musicStartedAt) % duration;
  }

  onChange(listener) {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  }

  emit() {
    for (const listener of this.listeners) listener(this);
  }
}

export const audio = new AudioManager();

import { el, formatBytes, formatCount, formatDate, timeAgo } from "./dom.js";
import { sanitizeHtml } from "./sanitize.js";
import { AlphabetText } from "./alphabet.js";
import { audio } from "./audio.js";

const ACCENTS = ["#c24b99", "#00ffff", "#12fa05", "#f9393f"];
const PERIODS = {
  today: "Today",
  week: "This week",
  month: "This month",
  "3month": "3 months",
  "6month": "6 months",
  year: "This year",
  alltime: "All time"
};

const ICONS = {
  like: "M12 21s-7.5-4.6-9.6-9.2C.9 8.4 3 5 6.4 5c2 0 3.6 1.1 4.6 2.7C12 6.1 13.6 5 15.6 5 19 5 21.1 8.4 19.6 11.8 17.5 16.4 12 21 12 21z",
  view: "M12 5C6.5 5 2.4 9.2 1 12c1.4 2.8 5.5 7 11 7s9.6-4.2 11-7c-1.4-2.8-5.5-7-11-7zm0 11a4 4 0 110-8 4 4 0 010 8z",
  post: "M4 4h16v11H8l-4 4V4z",
  download: "M11 3h2v10l3.5-3.5 1.4 1.4L12 16.8l-5.9-5.9 1.4-1.4L11 13V3zM4 18h16v2H4z",
  link: "M10.6 13.4a1 1 0 001.4 1.4l4.9-4.9a3 3 0 00-4.2-4.2l-2.1 2.1 1.4 1.4 2.1-2.1a1 1 0 011.4 1.4l-4.9 4.9zM13.4 10.6a1 1 0 00-1.4-1.4l-4.9 4.9a3 3 0 004.2 4.2l2.1-2.1-1.4-1.4-2.1 2.1a1 1 0 01-1.4-1.4l4.9-4.9z"
};

export function icon(name) {
  const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  svg.setAttribute("viewBox", "0 0 24 24");
  svg.setAttribute("aria-hidden", "true");
  svg.classList.add("icon");
  const path = document.createElementNS("http://www.w3.org/2000/svg", "path");
  path.setAttribute("d", ICONS[name]);
  svg.append(path);
  return svg;
}

export function alphabet(text, scale, className) {
  return new AlphabetText(text, { scale, className }).canvas;
}

function thumbnail(src, alt, rated) {
  const wrap = el("div", { class: `thumb${rated ? " is-rated" : ""}` });
  if (src) {
    const img = el("img", { src, alt, loading: "lazy", decoding: "async", referrerpolicy: "no-referrer" });
    img.addEventListener("load", () => wrap.classList.add("is-loaded"));
    img.addEventListener("error", () => wrap.classList.add("is-missing"));
    wrap.append(img);
  } else {
    wrap.classList.add("is-missing");
  }
  if (rated) wrap.append(el("span", { class: "rated-badge", text: "Content rated" }));
  return wrap;
}

export function createCard(mod, index, onOpen, onTag) {
  const accent = ACCENTS[index % ACCENTS.length];
  const chips = [];
  if (mod.period) chips.push(el("span", { class: "chip chip-period", text: PERIODS[mod.period] ?? mod.period }));
  if (mod.version) chips.push(el("span", { class: "chip chip-version", text: mod.version }));
  for (const tag of mod.allTags.slice(0, 4)) chips.push(tagChip(tag, onTag));

  const card = el("article", {
    class: "card",
    tabindex: "0",
    role: "button",
    "aria-label": `${mod.name} by ${mod.submitter}`,
    style: `--accent:${accent}; --delay:${(index % 15) * 35}ms`,
    dataset: { id: mod.id, tags: mod.allTags.join("\u001f") }
  }, [
    thumbnail(mod.thumb, mod.name, mod.rated),
    el("div", { class: "card-body" }, [
      el("h3", { class: "card-title", text: mod.name }),
      el("p", { class: "card-author" }, [
        mod.avatar ? el("img", { class: "avatar", src: mod.avatar, alt: "", loading: "lazy", referrerpolicy: "no-referrer" }) : null,
        el("span", { text: mod.submitter })
      ]),
      chips.length ? el("div", { class: "chips" }, chips) : null,
      el("div", { class: "stats" }, [
        el("span", { title: "Likes" }, [icon("like"), formatCount(mod.likes)]),
        mod.views ? el("span", { title: "Views" }, [icon("view"), formatCount(mod.views)]) : null,
        el("span", { title: "Comments" }, [icon("post"), formatCount(mod.posts)]),
        mod.updated ? el("span", { class: "stat-time", text: timeAgo(mod.updated) }) : null
      ])
    ])
  ]);

  const open = () => {
    audio.play("confirmMenu");
    onOpen(mod);
  };
  card.addEventListener("click", open);
  card.addEventListener("keydown", (event) => {
    if (event.key === "Enter" || event.key === " ") {
      event.preventDefault();
      open();
    }
  });
  card.addEventListener("pointerenter", () => audio.play("scrollMenu", 0.5));
  card.addEventListener("focus", () => card.classList.add("is-focused"));
  card.addEventListener("blur", () => card.classList.remove("is-focused"));
  return card;
}

export function tagChip(tag, onTag, active = false) {
  const chip = el("button", { class: `chip chip-tag${active ? " is-active" : ""}`, type: "button", title: `Filter by ${tag}`, text: tag });
  chip.addEventListener("click", (event) => {
    event.stopPropagation();
    audio.play("scrollMenu");
    onTag?.(tag);
  });
  chip.addEventListener("keydown", (event) => event.stopPropagation());
  return chip;
}

export function createSkeletons(count) {
  return Array.from({ length: count }, (_, i) =>
    el("div", { class: "card skeleton", style: `--delay:${i * 40}ms`, "aria-hidden": "true" }, [
      el("div", { class: "thumb" }),
      el("div", { class: "card-body" }, [el("div", { class: "line" }), el("div", { class: "line short" })])
    ])
  );
}

function youtubeId(url) {
  try {
    const parsed = new URL(url);
    if (parsed.hostname.includes("youtu.be")) return parsed.pathname.slice(1);
    if (parsed.hostname.includes("youtube.com")) {
      if (parsed.searchParams.get("v")) return parsed.searchParams.get("v");
      const match = parsed.pathname.match(/\/(embed|shorts|live)\/([^/?]+)/);
      if (match) return match[2];
    }
  } catch {}
  return null;
}

function gallery(images, name) {
  if (!images.length) return null;
  const main = el("img", { class: "gallery-main", src: images[0].full, alt: name, referrerpolicy: "no-referrer" });
  const caption = el("p", { class: "gallery-caption", text: images[0].caption });
  const strip = el("div", { class: "gallery-strip" });
  images.forEach((image, i) => {
    const button = el("button", { class: `gallery-thumb${i === 0 ? " is-active" : ""}`, type: "button", "aria-label": `Screenshot ${i + 1}` }, [
      el("img", { src: image.thumb, alt: "", loading: "lazy", referrerpolicy: "no-referrer" })
    ]);
    button.addEventListener("click", () => {
      audio.play("scrollMenu");
      main.src = image.full;
      caption.textContent = image.caption;
      strip.querySelectorAll(".is-active").forEach((n) => n.classList.remove("is-active"));
      button.classList.add("is-active");
    });
    strip.append(button);
  });
  return el("section", { class: "gallery" }, [main, caption, images.length > 1 ? strip : null]);
}

function section(title, content) {
  if (!content) return null;
  return el("section", { class: "modal-section" }, [el("div", { class: "section-title" }, alphabet(title, 0.45)), content]);
}

function filesList(mod) {
  if (!mod.files.length && !mod.alternates.length) return null;
  const list = el("div", { class: "files" });
  for (const file of mod.files) {
    const link = el("a", {
      class: "file",
      href: file.url,
      target: "_blank",
      rel: "noopener noreferrer"
    }, [
      el("span", { class: "file-icon" }, icon("download")),
      el("span", { class: "file-info" }, [
        el("strong", { text: file.name }),
        el("small", { text: [formatBytes(file.size), `${formatCount(file.downloads)} downloads`, file.version, formatDate(file.added)].filter(Boolean).join(" · ") }),
        file.description ? el("small", { class: "file-desc", text: file.description }) : null
      ]),
      file.avResult && file.avResult !== "clean" ? el("span", { class: "chip chip-warn", text: file.avResult }) : null
    ]);
    link.addEventListener("click", () => audio.play("confirmMenu"));
    list.append(link);
  }
  for (const alt of mod.alternates) {
    const link = el("a", { class: "file file-alt", href: alt.url, target: "_blank", rel: "noopener noreferrer nofollow" }, [
      el("span", { class: "file-icon" }, icon("link")),
      el("span", { class: "file-info" }, [el("strong", { text: alt.description || "Alternate download" }), el("small", { text: alt.url })])
    ]);
    list.append(link);
  }
  return list;
}

function creditsList(mod) {
  const groups = mod.credits.filter((g) => g.authors.length);
  if (!groups.length) return null;
  return el("div", { class: "credits" }, groups.map((group) =>
    el("div", { class: "credit-group" }, [
      el("h4", { text: group.group }),
      el("ul", {}, group.authors.map((author) =>
        el("li", {}, [
          author.url ? el("a", { href: author.url, target: "_blank", rel: "noopener noreferrer", text: author.name }) : el("span", { text: author.name }),
          author.role ? el("small", { text: ` ${author.role}` }) : null
        ])
      ))
    ])
  ));
}

function embedsList(mod) {
  const ids = mod.embeds.map(youtubeId).filter(Boolean);
  if (!ids.length) return null;
  return el("div", { class: "embeds" }, ids.slice(0, 3).map((id) =>
    el("iframe", {
      src: `https://www.youtube-nocookie.com/embed/${encodeURIComponent(id)}`,
      title: "Mod video",
      loading: "lazy",
      allow: "accelerometer; encrypted-media; gyroscope; picture-in-picture",
      allowfullscreen: true,
      referrerpolicy: "strict-origin-when-cross-origin"
    })
  ));
}

export function renderModDetail(mod, onTag) {
  const detailTags = [...new Set([mod.category, ...mod.tags].filter(Boolean))];
  const text = el("div", { class: "mod-text" });
  text.append(sanitizeHtml(mod.text));
  return el("div", { class: "detail" }, [
    el("header", { class: "detail-head" }, [
      el("p", { class: "detail-category", text: [mod.superCategory, mod.category].filter(Boolean).join(" / ") }),
      el("h2", { id: "modal-title", text: mod.name }),
      el("p", { class: "detail-author" }, [
        mod.avatar ? el("img", { class: "avatar", src: mod.avatar, alt: "", referrerpolicy: "no-referrer" }) : null,
        "by ",
        mod.submitterUrl ? el("a", { href: mod.submitterUrl, target: "_blank", rel: "noopener noreferrer", text: mod.submitter }) : mod.submitter,
        mod.version ? el("span", { class: "chip chip-version", text: mod.version }) : null
      ]),
      el("div", { class: "stats stats-big" }, [
        el("span", { title: "Downloads" }, [icon("download"), formatCount(mod.downloads)]),
        el("span", { title: "Likes" }, [icon("like"), formatCount(mod.likes)]),
        el("span", { title: "Views" }, [icon("view"), formatCount(mod.views)]),
        el("span", { title: "Comments" }, [icon("post"), formatCount(mod.posts)])
      ]),
      el("p", { class: "detail-dates", text: [`Added ${formatDate(mod.added)}`, mod.updated ? `Updated ${formatDate(mod.updated)}` : null].filter(Boolean).join(" · ") }),
      mod.description ? el("p", { class: "detail-desc", text: mod.description }) : null
    ]),
    gallery(mod.images, mod.name),
    section("Downloads", filesList(mod)),
    section("Videos", embedsList(mod)),
    section("About", mod.text ? text : null),
    section("Credits", creditsList(mod)),
    detailTags.length ? section("Tags", el("div", { class: "chips detail-tags" }, detailTags.map((t) => tagChip(t, onTag)))) : null,
    el("a", { class: "gb-link", href: mod.url, target: "_blank", rel: "noopener noreferrer" }, [icon("link"), "View on GameBanana"])
  ]);
}

export function renderError(message, onRetry) {
  const retry = el("button", { class: "btn", type: "button" }, alphabet("Retry", 0.4));
  retry.addEventListener("click", () => {
    audio.play("confirmMenu");
    onRetry();
  });
  return el("div", { class: "error-box" }, [
    alphabet("Uh oh!", 0.7),
    el("p", { text: message }),
    retry
  ]);
}

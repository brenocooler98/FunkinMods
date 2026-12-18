const ALLOWED_TAGS = new Set([
  "A", "B", "STRONG", "I", "EM", "U", "S", "P", "BR", "HR", "UL", "OL", "LI", "H1", "H2", "H3", "H4", "H5", "H6",
  "BLOCKQUOTE", "CODE", "PRE", "SPAN", "DIV", "IMG", "TABLE", "THEAD", "TBODY", "TR", "TD", "TH", "SUP", "SUB", "SMALL", "CENTER"
]);

const DROP_WITH_CONTENT = new Set(["SCRIPT", "STYLE", "IFRAME", "OBJECT", "EMBED", "FORM", "INPUT", "BUTTON", "TEXTAREA", "SELECT", "LINK", "META", "SVG", "MATH", "NOSCRIPT", "TEMPLATE"]);

function safeUrl(value) {
  try {
    const url = new URL(value, "https://gamebanana.com/");
    return url.protocol === "https:" || url.protocol === "http:" ? url.href : null;
  } catch {
    return null;
  }
}

function cleanNode(node) {
  for (const child of [...node.childNodes]) {
    if (child.nodeType === Node.COMMENT_NODE) {
      child.remove();
      continue;
    }
    if (child.nodeType !== Node.ELEMENT_NODE) continue;
    const tag = child.tagName.toUpperCase();
    if (DROP_WITH_CONTENT.has(tag)) {
      child.remove();
      continue;
    }
    if (!ALLOWED_TAGS.has(tag)) {
      cleanNode(child);
      child.replaceWith(...child.childNodes);
      continue;
    }
    const href = child.getAttribute("href");
    const src = child.getAttribute("src");
    const alt = child.getAttribute("alt");
    const title = child.getAttribute("title");
    for (const attr of [...child.attributes]) child.removeAttribute(attr.name);
    if (tag === "A") {
      const url = href ? safeUrl(href) : null;
      if (url) {
        child.setAttribute("href", url);
        child.setAttribute("target", "_blank");
        child.setAttribute("rel", "noopener noreferrer nofollow");
      }
    }
    if (tag === "IMG") {
      const url = src ? safeUrl(src) : null;
      if (!url) {
        child.remove();
        continue;
      }
      child.setAttribute("src", url);
      child.setAttribute("loading", "lazy");
      child.setAttribute("referrerpolicy", "no-referrer");
      if (alt) child.setAttribute("alt", alt);
    }
    if (title) child.setAttribute("title", title);
    cleanNode(child);
  }
}

export function sanitizeHtml(html) {
  const doc = new DOMParser().parseFromString(`<div>${html ?? ""}</div>`, "text/html");
  const root = doc.body.firstElementChild;
  cleanNode(root);
  const fragment = document.createDocumentFragment();
  for (const child of [...root.childNodes]) fragment.appendChild(document.importNode(child, true));
  return fragment;
}

export function escapeText(value) {
  const div = document.createElement("div");
  div.textContent = value ?? "";
  return div.innerHTML;
}

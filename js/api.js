const API_BASE = "https://gamebanana.com/apiv11";
export const GAME_ID = 8694;
export const PER_PAGE = 15;

async function request(path, params = {}) {
  const url = new URL(API_BASE + path);
  for (const [key, value] of Object.entries(params)) {
    if (value !== undefined && value !== null && value !== "") url.searchParams.set(key, value);
  }
  const res = await fetch(url, { headers: { Accept: "application/json" } });
  if (!res.ok) throw new Error(`GameBanana returned ${res.status}`);
  return res.json();
}

function previewImage(media, size = "530") {
  const image = media?._aImages?.[0];
  if (!image) return null;
  const file = image[`_sFile${size}`] || image._sFile530 || image._sFile220 || image._sFile;
  return `${image._sBaseUrl}/${file}`;
}

function tagList(record) {
  return (record._aTags ?? []).map((tag) => (typeof tag === "string" ? tag : `${tag._sTitle}: ${tag._sValue}`)).filter(Boolean);
}

export function normalizeRecord(record) {
  const tags = tagList(record);
  const category = record._aSubCategory?._sName || record._aRootCategory?._sName || record._aCategory?._sName || "";
  return {
    id: record._idRow,
    model: record._sModelName,
    name: record._sName ?? "Untitled",
    url: record._sProfileUrl,
    thumb: record._sImageUrl || record._sThumbnailUrl || previewImage(record._aPreviewMedia),
    submitter: record._aSubmitter?._sName ?? "Unknown",
    submitterUrl: record._aSubmitter?._sProfileUrl,
    avatar: record._aSubmitter?._sAvatarUrl,
    category: record._aRootCategory?._sName ?? record._aCategory?._sName ?? "",
    subCategory: record._aSubCategory?._sName ?? "",
    categoryIcon: record._aSubCategory?._sIconUrl || record._aRootCategory?._sIconUrl,
    likes: record._nLikeCount ?? 0,
    views: record._nViewCount ?? 0,
    posts: record._nPostCount ?? 0,
    version: record._sVersion ?? "",
    period: record._sPeriod ?? null,
    rated: Boolean(record._bHasContentRatings),
    updated: record._tsDateUpdated || record._tsDateModified || record._tsDateAdded || 0,
    added: record._tsDateAdded || 0,
    tags,
    allTags: [...new Set([category, ...tags].filter(Boolean))]
  };
}

function normalizeList(data) {
  const records = (data?._aRecords ?? []).filter((r) => !r._sModelName || r._sModelName === "Mod");
  return {
    items: records.map(normalizeRecord),
    total: data?._aMetadata?._nRecordCount ?? records.length,
    complete: Boolean(data?._aMetadata?._bIsComplete)
  };
}

export async function fetchFeed(sort, page) {
  const data = await request(`/Game/${GAME_ID}/Subfeed`, {
    _nPage: page,
    _sSort: sort,
    _csvModelInclusions: "Mod"
  });
  return normalizeList(data);
}

export async function fetchTop() {
  const data = await request(`/Game/${GAME_ID}/TopSubs`);
  const items = (Array.isArray(data) ? data : []).filter((r) => r._sModelName === "Mod").map(normalizeRecord);
  return { items, total: items.length, complete: true };
}

export async function searchMods(query, page) {
  const data = await request("/Util/Search/Results", {
    _sModelName: "Mod",
    _sOrder: "best_match",
    _idGameRow: GAME_ID,
    _sSearchString: query,
    _csvFields: "name,description,article,attribs,studio,owner,credits",
    _nPage: page
  });
  return normalizeList(data);
}

export async function fetchMod(id) {
  const data = await request(`/Mod/${id}/ProfilePage`);
  const images = (data._aPreviewMedia?._aImages ?? []).map((image) => ({
    full: `${image._sBaseUrl}/${image._sFile}`,
    thumb: `${image._sBaseUrl}/${image._sFile220 || image._sFile100 || image._sFile}`,
    caption: image._sCaption ?? ""
  }));
  return {
    id: data._idRow,
    name: data._sName,
    url: data._sProfileUrl,
    description: data._sDescription ?? "",
    text: data._sText ?? "",
    version: data._sVersion ?? "",
    images,
    files: (data._aFiles ?? []).map((file) => ({
      id: file._idRow,
      name: file._sFile,
      size: file._nFilesize ?? 0,
      downloads: file._nDownloadCount ?? 0,
      url: file._sDownloadUrl,
      description: file._sDescription ?? "",
      version: file._sVersion ?? "",
      added: file._tsDateAdded ?? 0,
      avResult: file._sAvResult ?? ""
    })),
    alternates: (data._aAlternateFileSources ?? []).map((src) => ({ url: src.url, description: src.description ?? "" })),
    credits: (data._aCredits ?? []).map((group) => ({
      group: group._sGroupName,
      authors: (group._aAuthors ?? []).map((a) => ({ name: a._sName, role: a._sRole ?? "", url: a._sProfileUrl ?? null }))
    })),
    submitter: data._aSubmitter?._sName ?? "Unknown",
    submitterUrl: data._aSubmitter?._sProfileUrl,
    avatar: data._aSubmitter?._sAvatarUrl,
    category: data._aCategory?._sName ?? "",
    superCategory: data._aSuperCategory?._sName ?? "",
    downloads: data._nDownloadCount ?? 0,
    likes: data._nLikeCount ?? 0,
    views: data._nViewCount ?? 0,
    posts: data._nPostCount ?? 0,
    added: data._tsDateAdded ?? 0,
    updated: data._tsDateUpdated || data._tsDateModified || 0,
    embeds: data._aEmbeddedMedia ?? [],
    tags: (data._aTags ?? []).map((tag) => (typeof tag === "string" ? tag : `${tag._sTitle}: ${tag._sValue}`)),
    rated: Boolean(data._aContentRatings && Object.keys(data._aContentRatings).length)
  };
}

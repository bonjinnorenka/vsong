// old.vsing.info /cgi-bin/search.cgi (jslibrary/search.cpp) の Workers 移植。
// CGI の挙動を再現する:
//   - クエリは生 query string の先頭2文字("q=")を除いたものを %XX デコード
//     (C++ 版は + を空白に変換しないのでこちらも変換しない)
//   - search_index_a.rcsv を '@' で分割し [key, 表示名, URL] の3つ組として走査
//   - 完全一致は top_hit に無制限・重複排除なしで積む
//   - 部分一致は sub_hit に「要素数100未満 かつ v2 が sub_hit 内に無い」場合だけ積む
//     (C++ 版は flat array 全体を線形探索しているので v1 に一致しても排除される。
//      その挙動も含めて再現する)

function urlDecode(src) {
  // C++ 版は %XX をバイトに戻し、それ以外は生バイトをそのまま通す。
  // こちらもバイト列を組み立ててから UTF-8 として復号する。
  const bytes = [];
  const encoder = new TextEncoder();
  for (let i = 0; i < src.length; i++) {
    const hex = src.substr(i + 1, 2);
    if (src.charCodeAt(i) === 37 /* % */ && /^[0-9a-fA-F]{2}$/.test(hex)) {
      bytes.push(parseInt(hex, 16));
      i += 2;
    } else {
      for (const b of encoder.encode(src[i])) bytes.push(b);
    }
  }
  return new TextDecoder("utf-8").decode(Uint8Array.from(bytes));
}

let indexCache = null; // { ts, entries }
let indexInflight = null;

async function loadIndex(env) {
  const now = Date.now();
  const cacheSeconds = parseInt(env.INDEX_CACHE_SECONDS || "3600", 10);
  if (indexCache && now - indexCache.ts < cacheSeconds * 1000) {
    return indexCache.entries;
  }
  if (indexInflight) return indexInflight;
  indexInflight = (async () => {
    try {
      const res = await fetch(env.INDEX_URL);
      if (!res.ok) throw new Error("index fetch failed: " + res.status);
      const text = await res.text();
      const entries = text.split("@");
      indexCache = { ts: Date.now(), entries };
      return entries;
    } catch (e) {
      // リロードに失敗した場合は古いキャッシュがあればそれを使う
      if (indexCache) return indexCache.entries;
      throw e;
    } finally {
      indexInflight = null;
    }
  })();
  return indexInflight;
}

function searchIndex(entries, query) {
  const topHit = [];
  const subHit = [];
  const n = Math.floor(entries.length / 3);
  for (let x = 0; x < n; x++) {
    const key = entries[3 * x];
    if (key === query) {
      topHit.push(entries[3 * x + 1], entries[3 * x + 2]);
    } else if (key.includes(query)) {
      if (subHit.length < 100 && !subHit.includes(entries[3 * x + 2])) {
        subHit.push(entries[3 * x + 1], entries[3 * x + 2]);
      }
    }
  }
  return { topHit, subHit };
}

// --- vdata 系 (vdata.cpp / vdata_query.cpp / vdata_query_post.cpp) ---
// いずれも /api/v4/ 以下の静的JSONを読んで merge するだけの aggregator。
// CGI は nlohmann::json (std::map) 経由なので出力キーはアルファベット順ソート済み。
// それに合わせてこちらもキーをソートして出力する。

function sortedObjectEntries(obj) {
  const out = {};
  for (const k of Object.keys(obj).sort()) out[k] = obj[k];
  return out;
}

function encodePathSegment(name) {
  // B2上のオブジェクトキーはUTF-8の生ファイル名。URL上はpercent-encodingが必要。
  return encodeURIComponent(name);
}

async function fetchJson(env, path) {
  const base = (env.DATA_BASE_URL || "https://f004.backblazeb2.com/file/old-vsing-info").replace(/\/$/, "");
  const res = await fetch(base + path);
  if (!res.ok) return null;
  try {
    return await res.json();
  } catch {
    return null;
  }
}

async function fetchVideoData(env, vid) {
  const data = await fetchJson(env, "/api/v4/videoid/" + encodePathSegment(vid) + ".json");
  if (data === null) return "er";
  if (Array.isArray(data.statisticsdata)) {
    data.statisticsdata = data.statisticsdata[0] ?? null;
  }
  return data;
}

function jsonResponse(obj) {
  return new Response(JSON.stringify(obj) + "\n", {
    headers: { "Content-Type": "application/json" },
  });
}

async function handleVdata(request, env, rawQs) {
  // vdata.cgi: 先頭1文字がmode("m"/"c")、2文字目 "="、以降が名前
  const mode = rawQs.slice(0, 1);
  const name = urlDecode(rawQs.slice(2));

  if (name.includes(".") || name.includes("/")) {
    return jsonResponse({ status: "error", erms: "security error" });
  }
  let dir;
  if (mode === "m") dir = "/api/v4/music/";
  else if (mode === "c") dir = "/api/v4/ch/";
  else return jsonResponse({ status: "error", erms: "invalid query string" });

  const listJson = await fetchJson(env, dir + encodePathSegment(name + ".json"));
  if (listJson === null) {
    return jsonResponse({ status: "error", erms: "file not found", query: name + ".json" });
  }
  const videolist = listJson.videolist || [];
  const res = { plang: "c++" };
  const datas = await Promise.all(videolist.map((vid) => fetchVideoData(env, vid)));
  videolist.forEach((vid, i) => {
    res[vid] = datas[i];
  });
  res.status = "success";
  return jsonResponse(sortedObjectEntries(res));
}

async function handleVdataQuery(request, env, rawQs) {
  // vdata_query.cgi / vdata_query_post.cgi 共通の集約処理
  let vids = [];
  if (request.method === "POST") {
    try {
      const body = await request.json();
      vids = body.videoid || [];
    } catch {
      vids = [];
    }
  } else {
    const st = urlDecode(rawQs.slice(2));
    vids = st.split("|");
  }
  const res = { plang: "c++" };
  const datas = await Promise.all(vids.map((vid) => fetchVideoData(env, vid)));
  vids.forEach((vid, i) => {
    res[vid] = datas[i];
  });
  res.status = "success";
  return jsonResponse(sortedObjectEntries(res));
}

async function handleSearch(env, rawQs) {
  const start = Date.now();
  // 生 query string から先頭2文字を除く(CGI の QUERY_STRING 相当)
  const query = urlDecode(rawQs.slice(2));

  let entries;
  try {
    entries = await loadIndex(env);
  } catch {
    return new Response('{status:"error"}\n', {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }

  const loadtime = Date.now() - start;
  const { topHit, subHit } = searchIndex(entries, query);

  const body = JSON.stringify({
    st_time: start,
    top_hit: topHit,
    sub_hit: subHit,
    query: query,
    jsonloadtime: loadtime,
  });
  return new Response(body + "\n", {
    headers: { "Content-Type": "application/json" },
  });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const rawQs = url.search.startsWith("?") ? url.search.slice(1) : url.search;
    const path = url.pathname;

    if (path.endsWith("/cgi-bin/vdata_query.cgi") || path.endsWith("/cgi-bin/vdata_query_post.cgi")) {
      return handleVdataQuery(request, env, rawQs);
    }
    if (path.endsWith("/cgi-bin/vdata.cgi")) {
      return handleVdata(request, env, rawQs);
    }
    if (path.endsWith("/cgi-bin/search.cgi")) {
      return handleSearch(env, rawQs);
    }
    return new Response("404 Not Found\n", { status: 404 });
  },
};

function json(data) {
  return new Response(JSON.stringify(data), {
    status: 200,
    headers: {
      "Content-type": "application/json",
      "Access-Control-Allow-Origin": "*",
    },
  });
}

// Route handlers - add new routes here
const routes = {
  async list(request, env) {
    const rows = await env.DB
      .prepare("SELECT * FROM URLS")
      .raw();
    let body = "<html>";
    for (const [id, name] of rows) {
      body += "<span>" + id + " <img src=" + name + " width='125' /></span>";
    }
    body += "</html>";
    return new Response(body, {
      status: 200,
      headers: { "Content-type": "text/html" },
    });
  },

  // Every painting with its painter and type of painting.
  async all(request, env) {
    const { results } = await env.DB
      .prepare(
        `SELECT s.rowid AS id, s.url,
           (SELECT json_group_array(json_object('id', c.id, 'kind', c.kind, 'name', c.name))
            FROM schedule_categories sc JOIN categories c ON c.id = sc.category_id
            WHERE sc.schedule_id = s.rowid) AS categories
         FROM schedules s ORDER BY s.rowid`
      )
      .all();
    return json(results.map((row) => ({ ...row, categories: JSON.parse(row.categories) })));
  },

  // Every category in use, with its number of paintings, the largest first.
  async categories(request, env) {
    const { results } = await env.DB
      .prepare(
        `SELECT c.id, c.kind, c.name, COUNT(*) AS count
         FROM categories c
         JOIN schedule_categories sc ON sc.category_id = c.id
         JOIN schedules s ON s.rowid = sc.schedule_id
         GROUP BY c.id ORDER BY c.kind, count DESC, c.name`
      )
      .all();
    return json(results);
  },
};

// Default route: proxy an image URL from D1 by id
async function defaultRoute(request, env, id) {
  if (!id) {
    id = "2026-02-22";
  }

  const result = await env.DB
    .prepare("SELECT url FROM URLS WHERE id = ? ORDER BY id DESC")
    .bind(id)
    .first();

  if (!result || !result.url) {
    return new Response("Not found " + id, { status: 404 });
  }

  return proxyImage(request, result.url);
}

// Proxy an image URL from D1 by schedules rowid
async function paintingRoute(request, env, rowId) {
  const result = await env.DB
    .prepare("SELECT url FROM schedules WHERE rowid = ?")
    .bind(Number(rowId))
    .first();

  if (!result || !result.url) {
    return new Response("Not found " + rowId, { status: 404 });
  }

  return proxyImage(request, result.url);
}

async function proxyImage(request, url) {
  const upstreamResponse = await fetch(url, {
    method: request.method,
    headers: request.headers,
    body: request.method !== "GET" && request.method !== "HEAD"
      ? request.body
      : undefined,
    redirect: "follow",
  });

  const responseHeaders = new Headers(upstreamResponse.headers);
  responseHeaders.delete("content-security-policy");
  responseHeaders.delete("content-security-policy-report-only");

  return new Response(upstreamResponse.body, {
    status: upstreamResponse.status,
    statusText: upstreamResponse.statusText,
    headers: responseHeaders,
  });
}

export default {
  async fetch(request, env, ctx) {
    try {
      const requestUrl = new URL(request.url);
      const path = requestUrl.pathname.replace(/^\/+/, "");

      if (path in routes) {
        return routes[path](request, env);
      }

      const painting = path.match(/^painting\/(\d+)$/);
      if (painting) {
        return paintingRoute(request, env, painting[1]);
      }

      return defaultRoute(request, env, path);
    } catch (err) {
      return new Response("Server error " + err, { status: 500 });
    }
  },
};

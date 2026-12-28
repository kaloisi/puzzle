// Checks that a deployed worker returns the paintings with their categories.
// Usage: node check-api.mjs <base URL>
const base = process.argv[2];
const ATTEMPTS = 6;

async function get(path) {
  const res = await fetch(base + path);
  if (!res.ok) throw new Error(`${path} returned HTTP ${res.status}`);
  return res.json();
}

async function check() {
  const paintings = await get("/all");
  const labelled = paintings.filter((p) => p.id && p.url && p.categories?.length);
  if (labelled.length === 0) throw new Error("/all returned no paintings with categories");
  const categories = await get("/categories");
  if (categories.length === 0) throw new Error("/categories is empty");

  console.log(`${paintings.length} paintings, ${categories.length} categories`);
  const unlabelled = paintings.length - labelled.length;
  if (unlabelled > 0) console.log(`::warning::${unlabelled} paintings have no categories`);
}

// A new version can take a few seconds to reach every Cloudflare location.
for (let attempt = 1; ; attempt++) {
  try {
    await check();
    break;
  } catch (err) {
    if (attempt === ATTEMPTS) {
      console.log(`::error::${err.message}`);
      process.exit(1);
    }
    await new Promise((resolve) => setTimeout(resolve, 5000));
  }
}

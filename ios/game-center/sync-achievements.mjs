// Creates the Game Center achievements in App Store Connect: one for every
// painter, and one for every type with 3 or more paintings in the image service.
// Safe to run again: it only adds what is missing and never edits or deletes.
//
//   node sync-achievements.mjs           shows what is missing, changes nothing
//   node sync-achievements.mjs --apply   creates it
//
// Reads ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH, like check-asc-key.mjs.
import { createPrivateKey, sign } from 'node:crypto'
import { existsSync, readFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'

const BUNDLE_ID = 'com.kaloisi.JigsawPuzzle'
const CATEGORIES_URL = 'https://puzzle.white-hat-de0d.workers.dev/categories'
const API = process.env.ASC_API ?? 'https://api.appstoreconnect.apple.com'
// Same rule as CategoryAchievement.minimumTypePaintings in the app.
const MINIMUM_TYPE_PAINTINGS = 3
// Game Center allows 100 achievements and 1000 points per app.
const MAXIMUM_ACHIEVEMENTS = 100
const MAXIMUM_POINTS = 1000

/** The name part of an achievement ID. Must match CategoryAchievement.slug in the app. */
export const slug = (name) =>
  name.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '')

export function achievementFor({ kind, name, count }) {
  const phrase = kind === 'painter' ? `every painting by ${name}` : `every painting in the ${name} category`
  return {
    id: `${BUNDLE_ID}.${kind}.${slug(name)}`,
    name,
    before: `Complete ${phrase}.`,
    after: `You completed ${phrase}.`,
    points: count >= 50 ? 100 : count >= 20 ? 50 : count >= 6 ? 25 : count >= 3 ? 10 : count,
    image: new URL(`../JigsawPuzzle/Achievements/${kind}_${slug(name)}.jpg`, import.meta.url),
  }
}

export const achievementsFor = (categories) =>
  categories.filter((c) => c.kind === 'painter' || c.count >= MINIMUM_TYPE_PAINTINGS).map(achievementFor)

function token() {
  const { ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH } = process.env
  const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url')
  const now = Math.floor(Date.now() / 1000)
  const unsigned = [
    encode({ alg: 'ES256', kid: ASC_KEY_ID, typ: 'JWT' }),
    encode({ iss: ASC_ISSUER_ID, iat: now, exp: now + 300, aud: 'appstoreconnect-v1' }),
  ].join('.')
  const key = createPrivateKey(readFileSync(ASC_KEY_PATH))
  return `${unsigned}.${sign('sha256', Buffer.from(unsigned), { key, dsaEncoding: 'ieee-p1363' }).toString('base64url')}`
}

async function call(method, path, body, attempt = 1) {
  const response = await fetch(path.startsWith('https:') ? path : API + path, {
    method,
    headers: { Authorization: `Bearer ${token()}`, ...(body && { 'Content-Type': 'application/json' }) },
    body: body && JSON.stringify(body),
  })
  const result = await response.json().catch(() => ({}))
  // Apple's server sometimes fails briefly. A POST isn't repeated: it could create something twice.
  if (response.status >= 500 && method !== 'POST' && attempt < 4) {
    await new Promise((resolve) => setTimeout(resolve, attempt * 5000))
    return call(method, path, body, attempt + 1)
  }
  if (!response.ok) {
    const reasons = (result.errors ?? []).map((e) => `${e.code}: ${e.detail ?? e.title}`).join('; ')
    throw new Error(`${method} ${path.split('?')[0]} returned ${response.status}. ${reasons}`)
  }
  return result
}

const to = (type, id) => ({ data: { type, id } })

async function uploadImage(localization, file) {
  const bytes = readFileSync(file)
  const { data: image } = await call('POST', '/v2/gameCenterAchievementImages', {
    data: {
      type: 'gameCenterAchievementImages',
      attributes: { fileName: file.pathname.split('/').pop(), fileSize: bytes.length },
      relationships: { localization: to('gameCenterAchievementLocalizations', localization) },
    },
  })
  for (const { method, url, offset, length, requestHeaders } of image.attributes.uploadOperations) {
    const response = await fetch(url, {
      method,
      headers: Object.fromEntries((requestHeaders ?? []).map((h) => [h.name, h.value])),
      body: bytes.subarray(offset, offset + length),
    })
    if (!response.ok) throw new Error(`Uploading ${file.pathname.split('/').pop()} returned ${response.status}`)
  }
  await call('PATCH', `/v2/gameCenterAchievementImages/${image.id}`, {
    data: { type: 'gameCenterAchievementImages', id: image.id, attributes: { uploaded: true } },
  })
}

/** Adds whatever `wanted` lacks; returns what was (or, without `apply`, would be) added. */
async function sync(wanted, existing, detail, locale, apply) {
  const added = []
  let id = existing?.id
  if (!id) {
    added.push('achievement')
    if (apply) {
      const { data } = await call('POST', '/v2/gameCenterAchievements', {
        data: {
          type: 'gameCenterAchievements',
          attributes: {
            referenceName: wanted.name,
            vendorIdentifier: wanted.id,
            points: wanted.points,
            showBeforeEarned: true,
            repeatable: false,
          },
          relationships: {
            gameCenterDetail: to('gameCenterDetails', detail),
            versions: { data: [{ type: 'gameCenterAchievementVersions', id: '${version}' }] },
          },
        },
        included: [{ type: 'gameCenterAchievementVersions', id: '${version}' }],
      })
      id = data.id
    }
  }

  let localization
  let image
  let version
  if (id) {
    const { data: versions } = await call('GET', `/v2/gameCenterAchievements/${id}/versions?limit=50`)
    version = versions.sort((a, b) => b.attributes.version - a.attributes.version)[0]
    const texts = await call('GET', `/v2/gameCenterAchievementVersions/${version.id}/localizations?include=image&limit=50`)
    localization = texts.data.find((l) => l.attributes.locale === locale)
    const imageId = localization?.relationships?.image?.data?.id
    image = texts.included?.find((i) => i.type === 'gameCenterAchievementImages' && i.id === imageId)
  }
  if (!localization) {
    added.push('text')
    if (apply) {
      ;({ data: localization } = await call('POST', '/v2/gameCenterAchievementLocalizations', {
        data: {
          type: 'gameCenterAchievementLocalizations',
          attributes: {
            locale,
            name: wanted.name,
            beforeEarnedDescription: wanted.before,
            afterEarnedDescription: wanted.after,
          },
          relationships: { version: to('gameCenterAchievementVersions', version.id) },
        },
      }))
    }
  }
  // An upload that was cut off or refused is replaced.
  const state = image?.attributes?.assetDeliveryState?.state
  if (!image || state === 'AWAITING_UPLOAD' || state === 'FAILED') {
    if (!existsSync(wanted.image)) {
      console.log(`::warning::${wanted.name} has no picture. Add ${wanted.image.pathname.split('/').pop()} (512 × 512) to ios/JigsawPuzzle/Achievements.`)
    } else {
      added.push('picture')
      if (apply) {
        if (image) await call('DELETE', `/v2/gameCenterAchievementImages/${image.id}`)
        await uploadImage(localization.id, wanted.image)
      }
    }
  }
  return added
}

async function main() {
  const apply = process.argv.includes('--apply')
  const response = await fetch(process.env.CATEGORIES_URL ?? CATEGORIES_URL)
  if (!response.ok) throw new Error(`The image service returned ${response.status}`)
  const wanted = achievementsFor(await response.json())
  if (wanted.length === 0) throw new Error('The image service returned no categories')

  const app = (await call('GET', `/v1/apps?filter[bundleId]=${BUNDLE_ID}`)).data
    .find((a) => a.attributes.bundleId === BUNDLE_ID)
  if (!app) throw new Error(`The API key cannot see ${BUNDLE_ID}`)
  let detail = (await call('GET', `/v1/apps/${app.id}/gameCenterDetail`).catch((error) => {
    if (error.message.includes('returned 404')) return {}
    throw error
  })).data?.id
  if (!detail) {
    console.log('Game Center is not set up for the app in App Store Connect yet.')
    if (apply) {
      detail = (await call('POST', '/v1/gameCenterDetails', {
        data: { type: 'gameCenterDetails', relationships: { app: to('apps', app.id) } },
      })).data.id
    }
  }

  const existing = []
  let next = detail && `/v1/gameCenterDetails/${detail}/gameCenterAchievementsV2?limit=200`
  while (next) {
    const page = await call('GET', next)
    existing.push(...page.data)
    next = page.links?.next
  }
  const byId = new Map(existing.map((a) => [a.attributes.vendorIdentifier, a]))
  const total = existing.filter((a) => !a.attributes.archived).length + wanted.filter((a) => !byId.has(a.id)).length
  if (total > MAXIMUM_ACHIEVEMENTS) throw new Error(`There would be ${total} achievements; Game Center allows ${MAXIMUM_ACHIEVEMENTS}`)
  const points = existing.filter((a) => !a.attributes.archived).reduce((sum, a) => sum + a.attributes.points, 0) +
    wanted.filter((a) => !byId.has(a.id)).reduce((sum, a) => sum + a.points, 0)
  if (points > MAXIMUM_POINTS) throw new Error(`The achievements need ${points} points; Game Center allows ${MAXIMUM_POINTS}`)

  for (const achievement of wanted) {
    const added = await sync(achievement, byId.get(achievement.id), detail, app.attributes.primaryLocale, apply)
    const status = added.length === 0 ? 'complete' : `${apply ? 'added' : 'missing'} ${added.join(', ')}`
    console.log(`${achievement.id} (${achievement.points} points): ${status}`)
  }
  console.log(`${wanted.length} achievements, ${points} of ${MAXIMUM_POINTS} points${apply ? '' : '. Nothing was changed.'}`)
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch((error) => {
    console.log(`::error::${error.message}`)
    process.exit(1)
  })
}

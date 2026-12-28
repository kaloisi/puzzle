// Lists the newest TestFlight builds and whether testers can install them.
// Only reads. Uses ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH, like check-asc-key.mjs.
import { createPrivateKey, sign } from 'node:crypto'
import { readFileSync } from 'node:fs'

const { ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH } = process.env
const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url')
const now = Math.floor(Date.now() / 1000)
const unsigned = [
  encode({ alg: 'ES256', kid: ASC_KEY_ID, typ: 'JWT' }),
  encode({ iss: ASC_ISSUER_ID, iat: now, exp: now + 300, aud: 'appstoreconnect-v1' }),
].join('.')
const signature = sign('sha256', Buffer.from(unsigned), {
  key: createPrivateKey(readFileSync(ASC_KEY_PATH)),
  dsaEncoding: 'ieee-p1363',
}).toString('base64url')

async function get(path) {
  const response = await fetch(`https://api.appstoreconnect.apple.com/v1/${path}`, {
    headers: { Authorization: `Bearer ${unsigned}.${signature}` },
  })
  if (!response.ok) {
    console.log(`::error::Apple answered ${response.status} for ${path.split('?')[0]}`)
    process.exit(1)
  }
  return response.json()
}

const app = (await get('apps?filter[bundleId]=com.kaloisi.JigsawPuzzle')).data
  .find((a) => a.attributes.bundleId === 'com.kaloisi.JigsawPuzzle')
const builds = await get(`builds?filter[app]=${app.id}&sort=-uploadedDate&limit=10&include=buildBetaDetail`)
for (const { attributes: build, relationships } of builds.data) {
  const detail = builds.included?.find((i) => i.id === relationships.buildBetaDetail?.data?.id)
  console.log(`Build ${build.version}: uploaded ${build.uploadedDate}, ${build.processingState}, ` +
    `internal testers ${detail?.attributes?.internalBuildState}`)
}

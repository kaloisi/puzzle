// Checks the App Store Connect API key before the build, so that a wrong secret
// fails in seconds with a reason. Prints Apple's answer, never the values.
// Reads ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH, like testflight.sh.
import { createPrivateKey, sign } from 'node:crypto'
import { readFileSync } from 'node:fs'

const BUNDLE_ID = 'com.kaloisi.JigsawPuzzle'
const { ASC_KEY_ID: keyId = '', ASC_ISSUER_ID: issuerId = '', ASC_KEY_PATH: keyPath } = process.env

function fail(message) {
  console.log(`::error::${message}`)
  process.exit(1)
}

if (!/^[A-Z0-9]{10}$/.test(keyId)) {
  fail(`APP_STORE_CONNECT_KEY_ID should be 10 capital letters and digits, with no spaces or line breaks. It is ${keyId.length} characters long.`)
}
if (!/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(issuerId)) {
  fail(`APP_STORE_CONNECT_ISSUER_ID should be a 36-character ID with dashes, with no spaces or line breaks. It is ${issuerId.length} characters long.`)
}
const key = createPrivateKey(readFileSync(keyPath))
if (key.asymmetricKeyDetails?.namedCurve !== 'prime256v1') {
  fail('APP_STORE_CONNECT_PRIVATE_KEY is not an App Store Connect API key (expected a P-256 key).')
}

const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url')
const now = Math.floor(Date.now() / 1000)
const unsigned = [
  encode({ alg: 'ES256', kid: keyId, typ: 'JWT' }),
  encode({ iss: issuerId, iat: now, exp: now + 300, aud: 'appstoreconnect-v1' }),
].join('.')
const signature = sign('sha256', Buffer.from(unsigned), { key, dsaEncoding: 'ieee-p1363' })

const get = (path) =>
  fetch(`https://api.appstoreconnect.apple.com/v1/${path}`, {
    headers: { Authorization: `Bearer ${unsigned}.${signature.toString('base64url')}` },
  })
const response = await get(`apps?filter[bundleId]=${BUNDLE_ID}`)
const body = await response.json().catch(() => ({}))
for (const error of body.errors ?? []) {
  console.log(`Apple says: ${error.status} ${error.code}: ${error.title} ${error.detail ?? ''}`)
}

if (response.status === 401) {
  fail('Apple rejected the API key (401). The key ID, issuer ID and private key do not belong together, or the key was revoked or is not a Team Key.')
}
if (!response.ok) {
  fail(`Apple accepted the key's signature but refused the request (${response.status}). Check the key's role and any agreements waiting in App Store Connect.`)
}
if (!body.data?.some((app) => app.attributes?.bundleId === BUNDLE_ID)) {
  fail(`The API key works, but its account has no app with bundle ID ${BUNDLE_ID}. It may belong to another team.`)
}
console.log(`Apple accepted the API key, and it can see ${BUNDLE_ID}.`)

// Signing needs more access than reading the app. These don't stop the build,
// but a 403 here means that the key's role is too low.
for (const path of ['certificates', 'profiles', 'users']) {
  const { status } = await get(`${path}?limit=1`)
  console.log(`Access to ${path}: ${status}`)
}

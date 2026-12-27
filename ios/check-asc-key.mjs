// Checks the App Store Connect API key before the build, so that a wrong secret
// fails in seconds with a reason. Prints Apple's answer, never the values.
import { BUNDLE_ID, fail, issuerId, keyId, loadKey, request } from './asc-api.mjs'

if (!/^[A-Z0-9]{10}$/.test(keyId)) {
  fail(`APP_STORE_CONNECT_KEY_ID should be 10 capital letters and digits, with no spaces or line breaks. It is ${keyId.length} characters long.`)
}
if (!/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(issuerId)) {
  fail(`APP_STORE_CONNECT_ISSUER_ID should be a 36-character ID with dashes, with no spaces or line breaks. It is ${issuerId.length} characters long.`)
}
if (loadKey().asymmetricKeyDetails?.namedCurve !== 'prime256v1') {
  fail('APP_STORE_CONNECT_PRIVATE_KEY is not an App Store Connect API key (expected a P-256 key).')
}

const { ok, status, body } = await request('GET', `apps?filter[bundleId]=${BUNDLE_ID}`)
if (status === 401) {
  fail('Apple rejected the API key (401). The key ID, issuer ID and private key do not belong together, or the key was revoked or is not a Team Key.')
}
if (!ok) {
  fail(`Apple accepted the key's signature but refused the request (${status}). Check the key's role and any agreements waiting in App Store Connect.`)
}
if (!body.data?.some((app) => app.attributes?.bundleId === BUNDLE_ID)) {
  fail(`The API key works, but its account has no app with bundle ID ${BUNDLE_ID}. It may belong to another team.`)
}
console.log(`Apple accepted the API key, and it can see ${BUNDLE_ID}.`)

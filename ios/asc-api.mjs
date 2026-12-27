// Minimal App Store Connect API client. Reads ASC_KEY_ID, ASC_ISSUER_ID and
// ASC_KEY_PATH, like testflight.sh. Never prints their values.
import { createPrivateKey, sign } from 'node:crypto'
import { readFileSync } from 'node:fs'

export const BUNDLE_ID = 'com.kaloisi.JigsawPuzzle'
export const { ASC_KEY_ID: keyId = '', ASC_ISSUER_ID: issuerId = '', ASC_KEY_PATH: keyPath } = process.env

export function fail(message) {
  console.log(`::error::${message}`)
  process.exit(1)
}

export const loadKey = () => createPrivateKey(readFileSync(keyPath))

function token() {
  const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url')
  const now = Math.floor(Date.now() / 1000)
  const unsigned = [
    encode({ alg: 'ES256', kid: keyId, typ: 'JWT' }),
    encode({ iss: issuerId, iat: now, exp: now + 300, aud: 'appstoreconnect-v1' }),
  ].join('.')
  const signature = sign('sha256', Buffer.from(unsigned), { key: loadKey(), dsaEncoding: 'ieee-p1363' })
  return `${unsigned}.${signature.toString('base64url')}`
}

/** Sends a request, prints any errors from Apple, and returns the status and JSON body. */
export async function request(method, path, data) {
  const response = await fetch(`https://api.appstoreconnect.apple.com/v1/${path}`, {
    method,
    headers: { Authorization: `Bearer ${token()}`, 'Content-Type': 'application/json' },
    body: data && JSON.stringify({ data }),
  })
  const body = await response.json().catch(() => ({}))
  for (const error of body.errors ?? []) {
    console.log(`Apple says: ${error.status} ${error.code}: ${error.title} ${error.detail ?? ''}`)
  }
  return { ok: response.ok, status: response.status, body }
}

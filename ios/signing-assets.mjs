// Creates the distribution certificate and App Store profile for one upload, and
// writes them to the directory given as the argument.
//
// Xcode's automatic signing can't be used: its own request to Apple fails with
// "Authentication failed", although this API accepts the same key.
//
// The private key only exists on this runner, so every run needs a new
// certificate. The one from the previous run is revoked first, so at most one is
// kept. Only certificates in profiles with the name below are ever revoked. Builds
// that are already uploaded are not affected.
import { execFileSync } from 'node:child_process'
import { readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { BUNDLE_ID, fail, request } from './asc-api.mjs'

const PROFILE_NAME = 'GitHub Actions JigsawPuzzle'
const dir = process.argv[2]

async function must(action, method, path, data) {
  const { ok, status, body } = await request(method, path, data)
  if (!ok) throw new Error(`Could not ${action} (${status}).`)
  return body
}

async function main() {
  const bundleIds = await must('look up the app ID', 'GET', `bundleIds?filter[identifier]=${BUNDLE_ID}&limit=200`)
  const bundleId = bundleIds.data.find((item) => item.attributes.identifier === BUNDLE_ID)
  if (!bundleId) throw new Error(`There is no app ID ${BUNDLE_ID}.`)

  // Remove what the previous run left.
  const old = await must('list profiles', 'GET',
    `profiles?filter[name]=${encodeURIComponent(PROFILE_NAME)}&include=certificates&limit=200`)
  for (const profile of old.data.filter((item) => item.attributes.name === PROFILE_NAME)) {
    for (const certificate of profile.relationships?.certificates?.data ?? []) {
      await must('revoke the previous certificate', 'DELETE', `certificates/${certificate.id}`)
    }
    await must('delete the previous profile', 'DELETE', `profiles/${profile.id}`)
  }

  const keyFile = join(dir, 'signing.key')
  const csrFile = join(dir, 'signing.csr')
  execFileSync('openssl', ['req', '-new', '-newkey', 'rsa:2048', '-nodes', '-sha256',
    '-subj', '/CN=GitHub Actions', '-keyout', keyFile, '-out', csrFile], { stdio: 'pipe' })
  const { data: certificate } = await must('create a distribution certificate', 'POST', 'certificates', {
    type: 'certificates',
    attributes: { certificateType: 'DISTRIBUTION', csrContent: readFileSync(csrFile, 'utf8') },
  })
  try {
    const { data: profile } = await must('create the App Store profile', 'POST', 'profiles', {
      type: 'profiles',
      attributes: { name: PROFILE_NAME, profileType: 'IOS_APP_STORE' },
      relationships: {
        bundleId: { data: { type: 'bundleIds', id: bundleId.id } },
        certificates: { data: [{ type: 'certificates', id: certificate.id }] },
      },
    })
    writeFileSync(join(dir, 'signing.cer'), Buffer.from(certificate.attributes.certificateContent, 'base64'))
    writeFileSync(join(dir, 'signing.mobileprovision'), Buffer.from(profile.attributes.profileContent, 'base64'))
    writeFileSync(join(dir, 'profile-uuid'), profile.attributes.uuid)
  } catch (error) {
    // Without a profile the next run could not find this certificate again.
    await request('DELETE', `certificates/${certificate.id}`)
    throw error
  }
  console.log(`Created a distribution certificate and the profile "${PROFILE_NAME}".`)
}

await main().catch((error) => fail(error.message))

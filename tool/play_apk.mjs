// Downloads the APK that Google Play made and signed from an uploaded bundle.
// It has the same signing key as the Play version, so each can update the other.
// Usage: node tool/play_apk.mjs <package> <version code> <certificate SHA-256> <output file>
// Needs a Google service account's JSON key in SERVICE_ACCOUNT_JSON.
import { createSign } from 'node:crypto';
import { writeFileSync } from 'node:fs';
import { setTimeout as sleep } from 'node:timers/promises';
import { pathToFileURL } from 'node:url';

const api = 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications';
const hex = (hash) => (hash ?? '').replace(/[^0-9a-f]/gi, '').toLowerCase();

/** The download ID of the APK for every device signed by `certificate`, or undefined. */
export function universalApk({ generatedApks = [] }, certificate) {
    return generatedApks.find((apks) => hex(apks.certificateSha256Hash) === hex(certificate))
        ?.generatedUniversalApk?.downloadId;
}

async function request(url, options) {
    const response = await fetch(url, { signal: AbortSignal.timeout(300_000), ...options });
    if (response.ok) return response;
    const error = new Error(`HTTP ${response.status}: ${await response.text()}`);
    error.status = response.status;
    throw error;
}

async function signIn(account) {
    const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
    const now = Math.floor(Date.now() / 1000);
    const claim = `${encode({ alg: 'RS256', typ: 'JWT' })}.${encode({
        iss: account.client_email,
        scope: 'https://www.googleapis.com/auth/androidpublisher',
        aud: account.token_uri,
        iat: now,
        exp: now + 3600,
    })}`;
    const signature = createSign('RSA-SHA256').update(claim).sign(account.private_key, 'base64url');
    const response = await request(account.token_uri, {
        method: 'POST',
        body: new URLSearchParams({
            grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
            assertion: `${claim}.${signature}`,
        }),
    });
    return (await response.json()).access_token;
}

/** Google needs a while after the upload, so this keeps asking for `attempts` × `delay` ms. */
export async function downloadApk({ account, packageName, versionCode, certificate, attempts = 40, delay = 30_000 }) {
    const headers = { authorization: `Bearer ${await signIn(account)}` };
    const url = `${api}/${packageName}/generatedApks/${versionCode}`;
    let problem;
    for (let attempt = 1; attempt <= attempts; attempt++) {
        if (attempt > 1) await sleep(delay);
        try {
            const id = universalApk(await (await request(url, { headers })).json(), certificate);
            if (id) {
                const apk = await request(`${url}/downloads/${encodeURIComponent(id)}:download?alt=media`, { headers });
                return Buffer.from(await apk.arrayBuffer());
            }
            problem = new Error('Google Play has no APK for every device with the expected signing key.');
        } catch (error) {
            // Waiting won't fix a missing permission.
            if ([400, 401, 403].includes(error.status)) throw error;
            problem = error;
        }
        console.log(`Not ready (${attempt} of ${attempts}): ${problem.message}`);
    }
    throw problem;
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
    const [packageName, versionCode, certificate, output] = process.argv.slice(2);
    const account = JSON.parse(process.env.SERVICE_ACCOUNT_JSON);
    writeFileSync(output, await downloadApk({ account, packageName, versionCode, certificate }));
}

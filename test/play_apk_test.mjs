// Tests tool/play_apk.mjs. Run with: node --test test/play_apk_test.mjs
import assert from 'node:assert/strict';
import { createVerify, generateKeyPairSync } from 'node:crypto';
import { afterEach, test } from 'node:test';

import { downloadApk, universalApk } from '../tool/play_apk.mjs';

const certificate = Array(32).fill('AB').join(':');
const otherKey = { certificateSha256Hash: Array(32).fill('CD').join(':'), generatedUniversalApk: { downloadId: 'other' } };
const ready = { generatedApks: [otherKey, { certificateSha256Hash: certificate, generatedUniversalApk: { downloadId: 'a/b' } }] };

const { publicKey, privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
const options = {
    account: {
        client_email: 'test@example.com',
        token_uri: 'https://example.com/token',
        private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }),
    },
    packageName: 'net.example.app',
    versionCode: '83',
    certificate,
    attempts: 3,
    delay: 0,
};

const realFetch = globalThis.fetch;
afterEach(() => { globalThis.fetch = realFetch; });

/** Answers sign-in, then each list request with the next of `lists`. */
function fakeGoogle(...lists) {
    const calls = [];
    globalThis.fetch = async (url, init) => {
        calls.push({ url: String(url), ...init });
        if (url === options.account.token_uri) return Response.json({ access_token: 'token' });
        if (String(url).includes(':download')) return new Response('the apk');
        const list = lists.shift();
        return typeof list === 'number' ? new Response('no', { status: list }) : Response.json(list);
    };
    return calls;
}

test('picks the APK by signing key', () => {
    assert.equal(universalApk(ready, certificate), 'a/b');
    assert.equal(universalApk({ generatedApks: [otherKey] }, certificate), undefined);
    assert.equal(universalApk({ generatedApks: [{ certificateSha256Hash: certificate }] }, certificate), undefined);
    assert.equal(universalApk({}, certificate), undefined);
});

test('signs in and downloads the APK', async () => {
    const calls = fakeGoogle(ready);
    assert.equal(String(await downloadApk(options)), 'the apk');

    const [header, claim, signature] = calls[0].body.get('assertion').split('.');
    assert.ok(createVerify('RSA-SHA256').update(`${header}.${claim}`).verify(publicKey, signature, 'base64url'));
    assert.equal(calls[1].url, 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/net.example.app/generatedApks/83');
    assert.equal(calls[2].url, `${calls[1].url}/downloads/a%2Fb:download?alt=media`);
    assert.equal(calls[2].headers.authorization, 'Bearer token');
});

test('waits until the APK is ready', async () => {
    fakeGoogle(404, {}, ready);
    assert.equal(String(await downloadApk(options)), 'the apk');
});

test('gives up in the end', async () => {
    fakeGoogle({}, {}, {});
    await assert.rejects(downloadApk(options), /no APK/);
});

test("doesn't wait when access is refused", async () => {
    const calls = fakeGoogle(403, ready);
    await assert.rejects(downloadApk(options), /HTTP 403/);
    assert.equal(calls.length, 2);
});

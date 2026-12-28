// Runs assets/scripts/find_game.js against a stand-in for the game page.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import vm from "node:vm";

const script = readFileSync(new URL("../assets/scripts/find_game.js", import.meta.url), "utf8");

/** Each database is { stores: { name: { key: value } } }. */
async function run(databases, page = {}) {
    const messages = [];
    const listeners = {};
    const later = (fn) => setTimeout(fn, 0);
    const indexedDB = {
        open(name) {
            const request = {};
            later(() => {
                const found = databases[name];
                if (!found) {
                    request.transaction = { abort: () => later(() => request.onerror()) };
                    databases[name] = "created";
                    const abort = request.transaction.abort;
                    request.transaction.abort = () => { delete databases[name]; abort(); };
                    request.onupgradeneeded();
                    return;
                }
                request.result = {
                    close() {},
                    objectStoreNames: { contains: (store) => store in found },
                    transaction: (store) => ({ objectStore: () => ({ get(key) {
                        const entry = { result: found[store][key] };
                        later(() => entry.onsuccess());
                        return entry;
                    } }) }),
                };
                request.onsuccess();
            });
            return request;
        },
    };
    const window = { NeptunesPride: {
        gameNumber: 9,
        universe: { galaxy: { name: "Mu Test", config: {} }, player: { uid: 5 } },
        crux: { ui: { on: (event, fn) => { listeners[event] = fn; } } },
        ...page,
    } };
    vm.runInNewContext(script, {
        window, indexedDB,
        location: { origin: "https://np.ironhelmet.com", pathname: "/game/9" },
        NpamGame: { postMessage: (message) => messages.push(JSON.parse(message)) },
    });
    // It always answers, but not at once, and a busy computer takes longer.
    for (let i = 0; i < 200 && !messages.length; i++) await new Promise((resolve) => setTimeout(resolve, 10));
    return { messages, listeners };
}

test("finds the player's own key", async () => {
    const { messages } = await run({ 9: { 9: { "API:5": "mine", "API:6": "theirs" } } });
    assert.deepEqual(messages, [{ id: "9", url: "https://np.ironhelmet.com/game/9", name: "Mu Test", key: "mine", hasApi: true }]);
});

test("uses the player's own key while viewing as an ally", async () => {
    const { messages } = await run({ 9: { 9: { "API:5": "ally", "API:6": "mine" } } }, { originalPlayer: 6 });
    assert.equal(messages[0].key, "mine");
});

test("doesn't create the Agent's database", async () => {
    const databases = {};
    const { messages } = await run(databases);
    assert.equal(messages[0].key, null);
    assert.deepEqual(databases, {});
});

test("ignores a key that stopped working", async () => {
    const { messages } = await run({ 9: { 9: { "API:5": "badkey" } } });
    assert.equal(messages[0].key, null);
});

test("reports a new key straight away", async () => {
    const { messages, listeners } = await run({ 9: { 9: {} } });
    listeners["order:api_code"]({}, "fresh");
    assert.equal(messages[1].key, "fresh");
});

test("says when no game has loaded", async () => {
    const { messages } = await run({}, { universe: undefined });
    assert.deepEqual(messages, [null]);
});

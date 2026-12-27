// Runs in the game page. Tells the app which game is open and the player's own
// API key, which the Agent keeps in a database named after the game.
(async function () {
    const page = window.NeptunesPride;
    const id = String(page?.gameNumber || page?.gameId || "");
    const galaxy = page?.universe?.galaxy;
    // While viewing the game as an ally, the player's own ID is kept here.
    const player = page?.originalPlayer || page?.universe?.player?.uid;

    const send = (key) => NpamGame.postMessage(JSON.stringify({
        id,
        url: location.origin + location.pathname,
        name: galaxy.name,
        key,
        hasApi: galaxy.config?.apiAccess !== 0,
    }));

    function readKey() {
        return new Promise((resolve) => {
            const request = indexedDB.open(id);
            // The Agent hasn't made it yet. Making it here would break the Agent.
            request.onupgradeneeded = () => request.transaction.abort();
            request.onerror = () => resolve(null);
            request.onsuccess = () => {
                const database = request.result;
                const finish = (key) => {
                    database.close();
                    resolve(key);
                };
                if (!database.objectStoreNames.contains(id)) return finish(null);
                const entry = database.transaction(id).objectStore(id).get(`API:${player}`);
                entry.onerror = () => finish(null);
                // The Agent marks keys that stopped working as "badkey".
                entry.onsuccess = () => finish(typeof entry.result === "string" && entry.result !== "badkey" ? entry.result : null);
            };
        });
    }

    if (!id || !galaxy?.name || !player) {
        NpamGame.postMessage("null");
        return;
    }
    // A new key works as soon as the game makes it.
    if (!window.npamKeyListener) {
        window.npamKeyListener = true;
        page.crux.ui.on("order:api_code", (_event, key) => {
            if (typeof key === "string" && key) send(key);
        });
    }
    send(await readKey());
})();

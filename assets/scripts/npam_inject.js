// Runs in the game page, straight after the Agent.
(function () {
    // The Agent's "merge all" hotkey: combines the scans from every known API key.
    const mergeAll = () => Mousetrap.trigger("(");

    // How many ticks a cycle has. Not known until the game has loaded.
    const cycleTicks = () => NP.universe?.galaxy?.config?.prodTicks;

    // The Agent keeps its hotkeys private, but turns [[goto:key]] into a button
    // labelled with what the key does. So try every key and read the labels.
    function findHotkeys() {
        const hotkeys = [];
        for (const modifier of ["", "ctrl+", "shift+", "ctrl+shift+", "shift+ctrl+"]) {
            for (let code = 33; code < 127; code++) {
                const key = String.fromCharCode(code);
                // Brackets and colons are part of the [[goto:key]] syntax.
                if ("[]:".includes(key)) continue;
                const hotkey = modifier + key;
                // If the Agent started before the game had loaded, it left out the cycle.
                const label = Crux.format(`[[goto:${hotkey}]]`, {}).match(/([^<>]+)<\/span>$/)?.[1]
                    ?.replace("undefined ticks", `${cycleTicks() ?? 24} ticks`);
                if (!label || label.startsWith("Trigger goto")) continue;
                // The same as a normal step, unless the game is turn based.
                if (label.includes("Micro-") && !NP.universe?.galaxy?.turnBased) continue;
                hotkeys.push({ label, hotkey });
            }
        }
        return hotkeys;
    }

    // Slow connections can need longer than the first second to get ready.
    let attempts = 0;
    let merging = false;
    const timer = window.setInterval(function () {
        if (++attempts > 60) {
            window.clearInterval(timer);
            console.warn("NPA Mobile: gave up waiting for the game and the Agent.");
            return;
        }
        if (typeof NP === "undefined" || !NP.np || !window.NeptunesPride?.crux || !window.Mousetrap) return;

        // Merge now, and again whenever the game reloads the whole universe.
        if (!merging) {
            merging = true;
            NP.np.listen(window.NeptunesPride.crux, "order:full_universe", mergeAll);
            mergeAll();
        }

        // The labels depend on the game, so give it time to load.
        if (!cycleTicks() && attempts < 30) return;

        // Tell the app which hotkeys it can offer as buttons.
        const hotkeys = findHotkeys();
        if (hotkeys.length > 0) {
            window.clearInterval(timer);
            NpamHotkeys.postMessage(JSON.stringify(hotkeys));
        }
    }, 1000);
})();

// Runs in the game page, straight after the Agent.
(function () {
    // TODO: This solves the zoom issue (kinda). Still is too zoomed on load for the top bar and such. Need to figure that out.
    const viewport = document.createElement("meta");
    viewport.name = "viewport";
    viewport.content = "width=device-width, initial-scale=0.75";
    document.head.appendChild(viewport);

    // The Agent's "merge all" hotkey: combines the scans from every known API key.
    const mergeAll = () => Mousetrap.trigger("(");

    // The Agent keeps its hotkeys private, but turns [[goto:key]] into a button
    // labelled with what the key does. So try every key and read the labels.
    function findHotkeys() {
        const hotkeys = [];
        for (const modifier of ["", "ctrl+", "shift+"]) {
            for (let code = 33; code < 127; code++) {
                const key = String.fromCharCode(code);
                // Brackets and colons are part of the [[goto:key]] syntax.
                if ("[]:".includes(key)) continue;
                const hotkey = modifier + key;
                const label = Crux.format(`[[goto:${hotkey}]]`, {}).match(/([^<>]+)<\/span>$/)?.[1];
                if (label && !label.startsWith("Trigger goto")) hotkeys.push({ label, hotkey });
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

        // Tell the app which hotkeys it can offer as buttons.
        const hotkeys = findHotkeys();
        if (hotkeys.length > 0) {
            window.clearInterval(timer);
            NpamHotkeys.postMessage(JSON.stringify(hotkeys));
        }
    }, 1000);
})();

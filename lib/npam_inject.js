// Runs in the game page, straight after the Agent.
(function () {
    // TODO: This solves the zoom issue (kinda). Still is too zoomed on load for the top bar and such. Need to figure that out.
    const viewport = document.createElement("meta");
    viewport.name = "viewport";
    viewport.content = "width=device-width, initial-scale=0.75";
    document.head.appendChild(viewport);

    // The Agent's "merge all" hotkey: combines the scans from every known API key.
    const mergeAll = () => Mousetrap.trigger("(");

    // Merge now, and again whenever the game reloads the whole universe.
    // Slow connections can need longer than the first second to get ready.
    let attempts = 0;
    const timer = window.setInterval(function () {
        const ready = typeof NP !== "undefined" && NP.np && window.NeptunesPride?.crux && window.Mousetrap;
        if (ready) {
            window.clearInterval(timer);
            NP.np.listen(window.NeptunesPride.crux, "order:full_universe", mergeAll);
            mergeAll();
        } else if (++attempts >= 60) {
            window.clearInterval(timer);
            console.warn("NPA Mobile: the game never became ready, so scans won't merge automatically.");
        }
    }, 1000);
})();

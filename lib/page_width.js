// Runs in every page of the game's site. The game makes itself at least 480
// wide, but only checks the screen when a page loads. Check again on rotation.
(function () {
    const viewport = document.querySelector("meta[name=viewport]");
    if (!viewport || window.npamPageWidth) return;
    window.npamPageWidth = true;

    function fit() {
        const width = window.screen.width < 480 ? "480" : "device-width";
        const content = `width=${width}, shrink-to-fit=no, user-scalable=no`;
        if (viewport.content !== content) viewport.content = content;
    }
    window.addEventListener("resize", fit);
    fit();
})();

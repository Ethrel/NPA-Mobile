// Runs in every page of the game's site. Google Play doesn't allow the game's
// own shop inside the app, so this keeps players out of it and removes the
// buttons and links that lead there. Spending credits already owned is fine.
(function () {
    if (window.npamShopBlocked) return;
    window.npamShopBlocked = true;

    // Keep in step with isShopPage in game_controller.dart.
    const isShopScreen = (name) => /^(buy_premium|buy_credits)$/.test(name);

    // The game's buttons and links all work by triggering jQuery events.
    function blockEvents() {
        const trigger = jQuery.event.trigger;
        jQuery.event.trigger = function (event, data) {
            const type = event?.type ?? event;
            const target = String([].concat(data)[0]);
            // A full-screen advert for premium, with nothing else on it.
            if (type === "show_nag") return;
            if (type === "store_buy_item" ||
                (type === "show_screen" && isShopScreen(target)) ||
                (type === "browse_to" && isShopScreen(target.split("#")[1]))) {
                NpamShop.postMessage("blocked");
                return;
            }
            return trigger.apply(this, arguments);
        };
    }

    // Buttons can only be told apart by their label, so mark those.
    // Any shop link that isn't in the game's text, such as in the help, is hidden.
    function hideButtons() {
        const style = document.createElement("style");
        style.textContent = `
            .button_flex:has(.npam-shop),
            a[onpointerup*="buy_premium'"], a[onpointerup*='buy_premium"'],
            a[onpointerup*="buy_credits'"], a[onpointerup*='buy_credits"'],
            a[href$="#buy_premium"], a[href$="#buy_credits"] { display: none !important; }`;
        document.head.appendChild(style);
    }

    function cleanText(text) {
        const link = `<a [^>]*\\bbuy_(?:premium|credits)\\b[^>]*>(.*?)</a>`;
        return text
            .replace(new RegExp(`(?:<br>)?\\s*Read more about[^<]*${link}\\.?`, "gi"), "")
            // Keep the words that sentences need, but not "Add More" or "Go Premium Today!".
            .replace(new RegExp(link, "gi"), (_, words) => /^(Premium Membership|Galactic Credits)/.test(words) ? words : "");
    }

    function editText(templates) {
        for (const id of ["premium_store", "go_premium", "go_premium_today", "buy_credits"]) {
            if (templates[id]) templates[id] = `<span class="npam-shop">${templates[id]}</span>`;
        }
        // Shown in the account settings of players without premium.
        templates.buy_premium = "You don't have a Premium Membership.";
        for (const id of Object.keys(templates)) templates[id] = cleanText(templates[id]);
    }

    // This can start before the page's own scripts have run. The game draws its
    // first screen after a server request, which leaves time to edit the text.
    let blocked = false;
    let attempts = 0;
    const timer = window.setInterval(function () {
        if (!blocked && window.jQuery && document.head) {
            blocked = true;
            blockEvents();
            hideButtons();
        }
        if (blocked && window.Crux?.templates) {
            window.clearInterval(timer);
            editText(window.Crux.templates);
        } else if (++attempts > 6000) {
            window.clearInterval(timer);
        }
    }, 10);
})();

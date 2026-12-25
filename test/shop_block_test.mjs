// Tests assets/scripts/shop_block.js. Run with: node --test test/shop_block_test.mjs
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import vm from 'node:vm';

const script = readFileSync(new URL('../assets/scripts/shop_block.js', import.meta.url), 'utf8');

// Wording and quoting copied from the game's templates.js.
const gameText = () => ({
    premium_store: 'Premium Store',
    go_premium: 'Go Premium Today!',
    buy_credits: 'Buy Credits',
    login: 'Login',
    buy_premium: `Enjoying the game? Please upgrade!<br> Read more about the benefits of a <a onpointerup='NP.trigger("show_screen", "buy_premium")'>Premium Membership</a>`,
    premium_untill: `Premium Member Until<br>[[date]]<br> <a onpointerup='NP.trigger("show_screen", "buy_premium")'>Add More</a>`,
    failed_order_premium_players_only: `This game is reserved for premium players.<br>Read more about the benefits of a <a href='/#buy_premium'>Premium Membership</a>`,
    premium_features_star_body: `Premium players may give stars unique names.<br>Read more about <a onpointerup="NP.trigger('browse_to', 'https://np.ironhelmet.com/#buy_premium')">Premium Membership</a>.`,
    join_game_ppo: `This race requires a <a onpointerup="NP.trigger('browse_to', 'https://np.ironhelmet.com/#buy_premium')">Premium Membership</a>!`,
    badges_body: `Buy this player a <a onpointerup="NP.trigger('show_screen', 'buy_gift')">Badge of Honor</a> or <a onpointerup="NP.trigger('show_screen', 'buy_premium_gift')">Premium Membership!</a>`,
});

function loadPage() {
    const page = { triggered: [], messages: [], styles: [], timers: [] };
    const window = {
        setInterval: (callback) => page.timers.push(callback),
        clearInterval: () => { page.timers = []; },
    };
    page.window = window;
    page.context = vm.createContext({
        window,
        document: { head: { appendChild: (e) => page.styles.push(e) }, createElement: () => ({}) },
        NpamShop: { postMessage: (m) => page.messages.push(m) },
    });
    page.run = () => vm.runInContext(script, page.context);
    page.tick = () => page.timers.forEach((callback) => callback());
    page.gameLoads = () => {
        window.jQuery = page.context.jQuery = {
            event: { trigger: (event, data) => { page.triggered.push([event, data]); return 'result'; } },
        };
        window.Crux = { templates: gameText() };
    };
    page.trigger = (event, data) => window.jQuery.event.trigger(event, data, {}, false);
    return page;
}

function readyPage() {
    const page = loadPage();
    page.run();
    page.gameLoads();
    page.tick();
    return page;
}

test('blocks every way into the shop', () => {
    const events = [
        ['show_screen', 'buy_premium'],
        ['show_screen', 'buy_credits'],
        ['show_screen', ['buy_premium']],
        ['browse_to', '/#buy_premium'],
        ['browse_to', '../#buy_credits'],
        ['browse_to', 'https://np.ironhelmet.com/#buy_premium'],
        ['store_buy_item', [{ price: 48 }, 'user']],
        [{ type: 'show_screen' }, 'buy_premium'],
    ];
    for (const [event, data] of events) {
        const page = readyPage();
        page.trigger(event, data);
        assert.deepEqual(page.triggered, [], JSON.stringify([event, data]));
        assert.equal(page.messages.length, 1);
    }
});

test('drops the premium advert without a message', () => {
    const page = readyPage();
    page.trigger('show_nag');
    assert.deepEqual(page.triggered, []);
    assert.deepEqual(page.messages, []);
});

test('leaves the rest of the game alone', () => {
    const page = readyPage();
    const events = [
        ['show_screen', 'main_menu'],
        ['show_screen', undefined],
        ['show_screen', 'buy_gift'],
        ['show_screen', 'buy_premium_gift'],
        ['buy_gift', { icon: 'trek', amount: 1 }],
        ['browse_to', '/game/123'],
        ['browse_to', '/logout'],
        ['buy_cheapest', 'economy'],
        ['login', { alias: 'a', pass: 'b' }],
    ];
    for (const [event, data] of events) assert.equal(page.trigger(event, data), 'result');
    assert.deepEqual(page.triggered, events);
    assert.deepEqual(page.messages, []);
});

test('takes shop links out of the text', () => {
    const { templates } = readyPage().window.Crux;
    assert.equal(templates.buy_premium, "You don't have a Premium Membership.");
    assert.equal(templates.premium_untill.trim(), 'Premium Member Until<br>[[date]]<br>');
    assert.equal(templates.failed_order_premium_players_only, 'This game is reserved for premium players.');
    assert.equal(templates.premium_features_star_body, 'Premium players may give stars unique names.');
    assert.equal(templates.join_game_ppo, 'This race requires a Premium Membership!');
    assert.equal(templates.badges_body, gameText().badges_body);
});

test('marks only the shop buttons to be hidden', () => {
    const page = readyPage();
    const { templates } = page.window.Crux;
    for (const id of ['premium_store', 'go_premium', 'buy_credits']) assert.match(templates[id], /npam-shop/);
    assert.equal(templates.login, 'Login');
    assert.match(page.styles[0].textContent, /\.button_flex:has\(\.npam-shop\)/);
});

test('waits for the game, and only runs once per page', () => {
    const page = loadPage();
    page.run();
    page.tick();
    assert.equal(page.styles.length, 0);
    page.gameLoads();
    page.run();
    page.tick();
    page.run();
    page.tick();
    assert.equal(page.styles.length, 1);
    page.trigger('show_screen', 'buy_premium');
    assert.equal(page.messages.length, 1);
});

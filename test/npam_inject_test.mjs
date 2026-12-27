import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const script = readFileSync('assets/scripts/npam_inject.js', 'utf8');

/** Runs the script in a page where the Agent named its hotkeys `labels`. */
function open(labels, galaxy) {
  const page = { sent: null, tick: null };
  const window = {
    setInterval: (callback) => (page.tick = callback, 1),
    clearInterval: () => (page.tick = () => {}),
    NeptunesPride: { crux: {} },
    Mousetrap: { trigger() {} },
  };
  const NP = { np: { listen() {} }, universe: { galaxy } };
  vm.runInNewContext(script, {
    window, NP, Mousetrap: window.Mousetrap, console,
    Crux: { format: (text) => { const key = text.slice(7, -2); return `<span>${labels[key] ?? `Trigger goto:${key}`}</span>`; } },
    NpamHotkeys: { postMessage: (json) => (page.sent = Object.fromEntries(JSON.parse(json).map((action) => [action.hotkey, action.label]))) },
  });
  page.game = NP.universe;
  return page;
}

test('waits for the game, then names the cycle buttons', () => {
  const page = open({ 'ctrl+m': 'Time Machine: -undefined ticks', '%': 'Timebase' }, {});
  page.tick();
  assert.equal(page.sent, null);
  page.game.galaxy = { config: { prodTicks: 20 } };
  page.tick();
  assert.deepEqual(page.sent, { '%': 'Timebase', 'ctrl+m': 'Time Machine: -20 ticks' });
});

test('keeps names that the Agent got right, and small steps for turn-based games only', () => {
  const labels = { 'ctrl+m': 'Time Machine: -24 ticks', 'shift+ctrl+,': 'Time Machine: Micro-Back' };
  const page = open(labels, { config: { prodTicks: 24 } });
  page.tick();
  assert.deepEqual(page.sent, { 'ctrl+m': 'Time Machine: -24 ticks' });
  const turns = open(labels, { turnBased: true, config: { prodTicks: 24 } });
  turns.tick();
  assert.equal(turns.sent['shift+ctrl+,'], 'Time Machine: Micro-Back');
});

test('still offers the hotkeys if the cycle never turns up', () => {
  const page = open({ '%': 'Timebase' }, undefined);
  for (let i = 0; i < 30; i++) page.tick();
  assert.deepEqual(page.sent, { '%': 'Timebase' });
});

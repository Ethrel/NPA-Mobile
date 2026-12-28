import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { fill, publish } from '../tool/publish_policy.mjs';

function website(t) {
  const root = mkdtempSync(join(tmpdir(), 'policy-'));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const git = (...args) => execFileSync('git', ['-C', root, ...args], { encoding: 'utf8' }).trim();
  git('init', '--quiet');
  git('config', 'user.name', 'Test');
  git('config', 'user.email', 'test@example.com');
  git('config', 'core.autocrlf', 'false');
  writeFileSync(join(root, 'Account Deletion.md'), 'Keep me');
  git('add', '.');
  git('commit', '--quiet', '-m', 'Start');
  return { root, git, read: (name) => readFileSync(join(root, name), 'utf8') };
}

test('publishes the policy with a comparison to the one before', (t) => {
  const { root, git, read } = website(t);
  assert.equal(publish('site', root, 'January 2, 2027'), true);

  const policy = read('Privacy Policy.md');
  assert.match(policy, /In effect from: January 2, 2027\./);
  assert.doesNotMatch(policy, /\{\{/);
  const [, commit] = policy.match(/commit\/([0-9a-f]{40})\?diff=split/);
  const change = git('show', commit, '--', 'Privacy Policy.md');
  assert.match(change, /^-\*In effect from: December 28, 2026\./m);
  assert.match(change, /^\+\*In effect from: January 2, 2027\./m);
  assert.match(read('Privacy Policy 2023-06-30.md'), /has been replaced[\s\S]*Last updated: June 30, 2023/);
  assert.match(read('Privacy Policy 2026-12-28.md'), /has been replaced[\s\S]*In effect from: December 28, 2026/);
  assert.equal(read('Account Deletion.md'), 'Keep me');
  assert.equal(git('status', '--porcelain'), '');
});

test('leaves an up-to-date website alone, and updates a changed one', (t) => {
  const { root, git, read } = website(t);
  publish('site', root, 'January 2, 2027');
  const before = git('rev-parse', 'HEAD');
  assert.equal(publish('site', root, 'March 4, 2027'), false);
  assert.equal(git('rev-parse', 'HEAD'), before);

  const changed = join(root, '.git', 'site');
  cpSync('site', changed, { recursive: true });
  const template = join(changed, 'Privacy Policy.md');
  writeFileSync(template, readFileSync(template, 'utf8') + '\nMore.\n');
  assert.equal(publish(changed, root, 'March 4, 2027'), true);
  assert.match(read('Privacy Policy.md'), /In effect from: March 4, 2027\.[\s\S]*More\.\n$/);
});

test('refuses to publish a placeholder', () => {
  const values = { date: 'today', comparison: 'link' };
  assert.equal(fill('{{date}} {{comparison}}', values), 'today link');
  for (const left of ['{{other}}', "[date it's published]", '[Read it]([link to the copy])']) {
    assert.throws(() => fill(left, values), /placeholder/);
  }
});

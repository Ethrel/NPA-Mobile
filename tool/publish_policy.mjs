// Puts the privacy policy pages in site/ on the website, in a checkout of gh-pages.
// Commits there, but doesn't push. Does nothing if the website is up to date.
// Usage: node tool/publish_policy.mjs <checkout of gh-pages>
import { execFileSync } from 'node:child_process';
import { existsSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const page = 'Privacy Policy.md';
const repository = 'https://github.com/Ethrel/NPA-Mobile';

/** Fills in what's only known once it's published. Fails if anything is left. */
export function fill(template, { date, comparison }) {
  const text = template.replaceAll('{{date}}', date).replaceAll('{{comparison}}', comparison);
  const left = text.match(/\{\{.*?\}\}|\]\(\[.*?\]\)|\[(date|link) .*?\]/);
  if (left) throw new Error(`The privacy policy still has a placeholder: ${left[0]}`);
  return text;
}

/** The date and link that a published copy of `template` was filled in with. Null if it's from another. */
export function filledIn(template, published) {
  const date = published.match(/^\*In effect from: (.+?)\. \[/m)?.[1];
  const comparison = published.match(/\]\((https:\/\/github\.com\/[^)]*\/commit\/[0-9a-f]{40}\?diff=split)\)/)?.[1];
  if (!date || !comparison) return null;
  const values = { date, comparison };
  return fill(template, values) === published ? values : null;
}

export function publish(site, checkout, today) {
  const read = (path) => readFileSync(path, 'utf8').replaceAll('\r\n', '\n');
  const git = (...args) => execFileSync('git', ['-C', checkout, ...args], { encoding: 'utf8' }).trim();
  const target = join(checkout, page);
  const commit = (path, text, message) => {
    writeFileSync(join(checkout, path), text);
    git('add', '--', path);
    if (git('status', '--porcelain', '--', path)) git('commit', '--quiet', '-m', message, '--', path);
  };

  const template = read(join(site, page));
  // Before changing anything, so a mistake leaves the website alone.
  fill(template, { date: today, comparison: 'x' });

  const older = readdirSync(site).filter((name) => /^Privacy Policy \d{4}-\d\d-\d\d\.md$/.test(name)).sort();
  for (const name of older) commit(name, read(join(site, name)), `Keep the ${name.slice(15, 25)} privacy policy`);

  if (!existsSync(target)) {
    // So that GitHub can compare the first version here with the one before it.
    const [, previous] = read(join(site, older.at(-1))).match(/^\*This policy has been replaced\..*\n\n([\s\S]*)$/);
    commit(page, previous, 'Add the privacy policy as it was until now');
  } else if (filledIn(template, read(target))) {
    return false;
  }

  commit(page, fill(template, { date: today, comparison: `${repository}/commits/gh-pages/Privacy%20Policy.md` }), 'Update the privacy policy');
  const comparison = `${repository}/commit/${git('rev-parse', 'HEAD')}?diff=split`;
  commit(page, fill(template, { date: today, comparison }), 'Link to the comparison with the previous policy');
  return true;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const today = new Date().toLocaleDateString('en-US', { dateStyle: 'long', timeZone: 'America/Edmonton' });
  console.log(publish('site', process.argv[2], today) ? 'The privacy policy was updated.' : 'The privacy policy is up to date.');
}

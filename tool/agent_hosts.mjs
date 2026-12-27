// Fails if the Agent names a web address that the privacy policy doesn't cover.
// The Agent updates by itself, so this runs on a schedule and blocks no release.
import { pathToFileURL } from 'node:url';

const agent = 'https://bitbucket.org/osrictheknight/iosnpagent/raw/HEAD/intel.js';

const known = new Set([
  // Neptune's Pride.
  'np.ironhelmet.com', 'np4.ironhelmet.com',
  // The Agent's own server, on Google Firebase.
  'npaserver.firebaseapp.com', 'npaserver.appspot.com', 'firestore.googleapis.com',
  // Screenshots, with the player's own key.
  'api.imgbb.com',
  // The Agent's code.
  'bitbucket.org',
  // Only in licence notices.
  'www.apache.org',
]);

export function hostsIn(code) {
  const links = code.matchAll(/(?:https?|wss?):\/\/([a-z0-9-]+(?:\.[a-z0-9-]+)+)/gi);
  const names = code.matchAll(/["'`]([a-z0-9-]+(?:\.[a-z0-9-]+)*\.(?:app|com|dev|io|net|org))["'`/]/gi);
  return new Set([...links, ...names].map((match) => match[1].toLowerCase()));
}

export const unknownHosts = (code) => [...hostsIn(code)].filter((host) => !known.has(host));

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const response = await fetch(agent);
  if (!response.ok) throw new Error(`Couldn't download the Agent: HTTP ${response.status}`);
  const code = await response.text();
  if (!hostsIn(code).has('np.ironhelmet.com')) throw new Error("That doesn't look like the Agent.");
  console.log(`The Agent names: ${[...hostsIn(code)].join(', ')}`);
  const unknown = unknownHosts(code);
  if (unknown.length) {
    console.log(`::error::The Agent names a new address: ${unknown.join(', ')}. Find out what it sends there, update the privacy policy if needed, then add it to tool/agent_hosts.mjs.`);
    process.exitCode = 1;
  }
}

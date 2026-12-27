import assert from 'node:assert/strict';
import test from 'node:test';
import { unknownHosts } from '../tool/agent_hosts.mjs';

test('finds addresses that the policy does not cover', () => {
  assert.deepEqual(unknownHosts('get("https://np.ironhelmet.com/x");host="firestore.googleapis.com"'), []);
  assert.deepEqual(unknownHosts('get("https://Stats.example.com/x");host="tracker.example.net"'), ['stats.example.com', 'tracker.example.net']);
});

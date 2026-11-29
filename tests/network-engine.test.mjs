import assert from 'node:assert/strict';
import { blockSize, broadcastOf, formatIPv4, networkOf, overlaps, parseCIDR, parseIPv4, requiredPrefix, solveTicket, usableHosts, validateTicket } from '../dist/network-engine.js';

let passed = 0;
function test(name, fn) { try { fn(); passed += 1; console.log(`✓ ${name}`); } catch (error) { console.error(`✗ ${name}`); throw error; } }

test('parsea IPv4 de forma estricta', () => {
  assert.equal(parseIPv4('0.0.0.0'), 0); assert.equal(formatIPv4(4294967295), '255.255.255.255');
  for (const bad of ['256.1.1.1', '1.2.3', 'a.b.c.d', '01.2.3.4', '1.2.3.4 ']) assert.equal(parseIPv4(bad), null);
});
test('calcula red, broadcast y usables', () => {
  const ip = parseIPv4('192.168.10.77');
  assert.equal(formatIPv4(networkOf(ip, 26)), '192.168.10.64');
  assert.equal(formatIPv4(broadcastOf(networkOf(ip, 26), 26)), '192.168.10.127');
  assert.equal(usableHosts(26), 62); assert.equal(blockSize(30), 4);
});
test('detecta solapamiento y adyacencia', () => {
  const a = parseIPv4('10.0.0.0'), b = parseIPv4('10.0.0.64');
  assert.equal(overlaps(a, 26, a + 32, 27), true); assert.equal(overlaps(a, 26, b, 26), false);
});
test('dimensiona contando el gateway', () => { assert.equal(requiredPrefix(60), 26); assert.equal(requiredPrefix(62), 25); assert.equal(requiredPrefix(2, false), 30); });
test('solver VLSM produce una propuesta validada', () => {
  const ticket = { possible: true, block: '192.168.1.0/24', requirements: [{ name: 'A', hosts: 100 }, { name: 'B', hosts: 50 }, { name: 'C', hosts: 10 }] };
  const solution = solveTicket(ticket); assert.ok(solution);
  assert.deepEqual(validateTicket(ticket, { decision: 'approve', subnets: solution }), []);
});
test('solver rechaza una solicitud imposible', () => {
  assert.equal(solveTicket({ block: '10.0.0.0/24', requirements: [{ name: 'A', hosts: 300 }] }), null);
});
test('validador acepta un rechazo correcto', () => {
  const ticket = { possible: false, rejectReason: 'CAPACITY', block: '10.0.0.0/24', requirements: [] };
  assert.deepEqual(validateTicket(ticket, { decision: 'reject', rejectReason: 'CAPACITY', subnets: [] }), []);
});
test('validador explica alineación, capacidad y gateway', () => {
  const ticket = { possible: true, block: '192.168.0.0/24', requirements: [{ name: 'LAN', hosts: 60 }] };
  const errors = validateTicket(ticket, { decision: 'approve', subnets: [{ name: 'LAN', network: '192.168.0.16', prefix: 27, gateway: '192.168.0.47' }] });
  const codes = errors.map((e) => e.code); assert.ok(codes.includes('MISALIGNED')); assert.ok(codes.includes('NOT_ENOUGH_HOSTS')); assert.ok(codes.includes('GW_IS_NET_OR_BCAST'));
});
test('parsea CIDR con rango completo', () => { const cidr = parseCIDR('172.16.0.0/16'); assert.equal(cidr.size, 65536); assert.equal(formatIPv4(cidr.broadcast), '172.16.255.255'); });

console.log(`\n${passed} pruebas superadas.`);

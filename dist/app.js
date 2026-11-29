import { blockSize, broadcastOf, formatIPv4, parseCIDR, parseIPv4, solveTicket, validateTicket } from './network-engine.js';

const tickets = [
  {
    id: 'D1-01', day: 1, guided: true, possible: true, client: 'Supermercado Alborada',
    story: 'Abrimos cuatro zonas. Necesitamos el mismo espacio para cada una y queremos dejar todo bien ordenado.',
    block: '192.168.10.0/24',
    requirements: ['Cajas', 'Oficina', 'Bodega', 'Visitas'].map((name) => ({ name, hosts: 60, exactPrefix: 26 })),
    hints: ['Un /24 tiene 256 direcciones. Al dividirlo en cuatro partes iguales, cada parte recibe 64.', '64 direcciones corresponden a /26 y dejan 62 IP usables.', 'Las redes /26 empiezan en .0, .64, .128 y .192. El gateway es la primera usable.']
  },
  {
    id: 'D1-02', day: 1, possible: true, client: 'Instituto Horizonte',
    story: 'El laboratorio es grande, pero administración y los sensores necesitan mucho menos. No desperdicie el bloque.',
    block: '192.168.20.0/24',
    requirements: [
      { name: 'Laboratorio', hosts: 90 }, { name: 'Aulas', hosts: 45 }, { name: 'Administración', hosts: 20 }, { name: 'Sensores', hosts: 8 }
    ],
    hints: ['En VLSM se calcula primero la red más grande.', 'Necesitas, en orden, bloques /25, /26, /27 y /28.', 'Una solución comienza en .0, .128, .192 y .224; otras soluciones alineadas también sirven.']
  },
  {
    id: 'D1-03', day: 1, possible: false, rejectReason: 'CAPACITY', client: 'Festival Ciudadano',
    story: 'Nos dieron un /24 y queremos conectar 300 terminales, además del gateway. Apruébelo rápido, por favor.',
    block: '10.44.8.0/24', requirements: [{ name: 'Zona única', hosts: 300 }],
    hints: ['Antes de diseñar, compara la capacidad total con la solicitud.', 'Un /24 tiene 256 direcciones totales, 254 usables.', '300 equipos y un gateway no caben: rechaza por capacidad insuficiente.']
  },
  {
    id: 'D2-01', day: 2, possible: true, client: 'Mensajería Colibrí',
    story: 'Tenemos dos sedes y un cable entre sus routers. Recuerde que ese cable también necesita su propia red.',
    block: '10.20.0.0/24',
    requirements: [
      { name: 'Sede Norte', hosts: 100 }, { name: 'Sede Sur', hosts: 50 },
      { name: 'Enlace R-Norte ↔ R-Sur', hosts: 2, gatewayRequired: false, exactPrefix: 30, p2p: true }
    ],
    hints: ['Reserva primero las LAN grandes y deja un bloque para el enlace.', 'Las LAN requieren /25 y /26. El enlace usa /30: red, dos extremos y broadcast.', 'Prueba 10.20.0.0/25, 10.20.0.128/26 y 10.20.0.192/30.']
  },
  {
    id: 'D3-01', day: 3, possible: true, client: 'Centro Creativo Prisma',
    story: 'Ventas, Soporte e Invitados comparten switches, pero no deben compartir el mismo dominio de broadcast.',
    block: '172.16.40.0/24', vlanChallenge: true,
    requirements: [
      { name: 'Ventas', hosts: 50, vlan: 10 }, { name: 'Soporte', hosts: 25, vlan: 20 }, { name: 'Invitados', hosts: 60, vlan: 30 }
    ],
    hints: ['Cada VLAN necesita su propia subred y su propio gateway.', 'Ventas e Invitados requieren /26; Soporte requiere /27.', 'Configura VLAN 10, 20 y 30; permítelas en el trunk y agrega una subinterfaz por VLAN en el router.']
  }
];

const manualPages = {
  fundamentos: { title: 'IP, red y broadcast', day: 1, body: `<p>Una IPv4 tiene cuatro octetos. El prefijo <strong>/n</strong> indica cuántos bits identifican la red.</p><div class="manual-example"><code>192.168.10.0/24</code><span>Red: .0 · Usables: .1–.254 · Broadcast: .255</span></div><p>La dirección de red identifica el bloque y la de broadcast habla con todos sus hosts. Ninguna se asigna a un equipo.</p>` },
  dimensionamiento: { title: 'Tamaños y alineación', day: 1, body: `<p>Elige el bloque más pequeño que alcance para equipos y gateway. Los inicios válidos dependen del tamaño.</p><table><tr><th>Prefijo</th><th>Total</th><th>Usables</th><th>Saltos</th></tr><tr><td>/25</td><td>128</td><td>126</td><td>0, 128</td></tr><tr><td>/26</td><td>64</td><td>62</td><td>0, 64, 128, 192</td></tr><tr><td>/27</td><td>32</td><td>30</td><td>0, 32, 64…</td></tr><tr><td>/28</td><td>16</td><td>14</td><td>0, 16, 32…</td></tr><tr><td>/30</td><td>4</td><td>2</td><td>0, 4, 8…</td></tr></table><p>En VLSM ubica primero los bloques grandes. Pueden aparecer en cualquier orden si están alineados, dentro del padre y no se solapan.</p>` },
  gateway: { title: 'El gateway', day: 1, body: `<p>El gateway es la salida de una LAN hacia otras redes y ocupa una IP usable.</p><p>En esta empresa usamos la <strong>primera IP usable</strong>. Es una convención operativa, no una ley universal de redes.</p><div class="manual-example"><code>Red 10.0.0.64/26</code><span>Gateway: 10.0.0.65</span></div>` },
  'punto-a-punto': { title: 'Enlaces /30', day: 2, body: `<p>El cable entre dos routers también forma una red. Un /30 entrega cuatro direcciones: red, dos IP usables para los extremos y broadcast.</p><p>Direccionar no crea las rutas: después, el equipo de core configura rutas estáticas u OSPF.</p>` },
  vlans: { title: 'VLAN y trunk', day: 3, body: `<p>Una VLAN separa dominios de broadcast en capa 2. <strong>Cada VLAN usa su propia subred</strong>; no son alternativas excluyentes.</p><p>Un puerto access pertenece a una VLAN. Un trunk 802.1Q transporta varias VLAN. Para comunicar VLAN distintas se necesita capa 3, por ejemplo router-on-a-stick.</p>` }
};

const state = {
  current: Math.min(Number(localStorage.getItem('red-en-regla-progress') || 0), tickets.length - 1),
  score: Number(localStorage.getItem('red-en-regla-score') || 1000), hints: 0, attempts: 0
};
const $ = (selector) => document.querySelector(selector);
const subnetRows = $('#subnetRows');

function inputFor(name, field, value = '', type = 'text') {
  return `<input type="${type}" data-name="${name}" data-field="${field}" value="${value}" autocomplete="off" spellcheck="false">`;
}

function renderTicket() {
  const ticket = tickets[state.current];
  state.hints = 0; state.attempts = 0;
  $('#dayValue').textContent = ticket.day;
  $('#caseValue').textContent = `${state.current + 1}/${tickets.length}`;
  $('#scoreValue').textContent = state.score;
  $('#ticketCode').textContent = `EXP. ${ticket.id}`;
  $('#clientTitle').textContent = ticket.client;
  $('#clientStory').textContent = `“${ticket.story}”`;
  $('#parentBlock').textContent = ticket.block;
  $('#guidedBadge').hidden = !ticket.guided;
  $('#hintCount').textContent = '0/3';
  $('#hintBox').hidden = true;
  $('#feedback').hidden = true;
  $('#vlanBoard').hidden = !ticket.vlanChallenge;
  $('#trunkCheck').checked = false; $('#l3Check').checked = false;
  $('#requirementsList').innerHTML = ticket.requirements.map((r) => `<div class="requirement"><strong>${r.name}</strong><span>${r.hosts} ${r.p2p ? 'extremos' : 'equipos'}${r.vlan ? ` · VLAN ${r.vlan}` : ''}</span></div>`).join('');
  const hasVlan = ticket.requirements.some((r) => r.vlan !== undefined);
  $('#gridHead').classList.toggle('with-vlan', hasVlan);
  $('#gridHead').innerHTML = `<span>Área / red</span><span>Dirección de red</span><span>Prefijo</span><span>Gateway</span>${hasVlan ? '<span>VLAN</span>' : ''}`;
  subnetRows.innerHTML = ticket.requirements.map((r) => `<div class="subnet-grid subnet-row ${hasVlan ? 'with-vlan' : ''}" data-row="${r.name}">
    <label><strong>${r.name}</strong><small>${r.hosts} ${r.p2p ? 'IPs usables' : 'equipos'}</small></label>
    ${inputFor(r.name, 'network', '', 'text')}
    <label class="prefix-input"><span>/</span>${inputFor(r.name, 'prefix', '', 'number')}</label>
    ${r.gatewayRequired === false ? '<span class="not-needed">Dos extremos usables</span>' : inputFor(r.name, 'gateway', '', 'text')}
    ${hasVlan ? inputFor(r.name, 'vlan', r.vlan ?? '', 'number') : ''}
  </div>`).join('');
  renderRuler(); renderCaseList(); renderManualTabs();
  const parent = parseCIDR(ticket.block);
  $('#rulerRange').textContent = `${formatIPv4(parent.network)} — ${formatIPv4(parent.broadcast)}`;
  $('#supervisorText').textContent = ticket.guided ? 'Este primero lo hacemos juntos: tamaño, alineación y gateway.' : ticket.day === 2 ? 'Un cable entre routers también es una red.' : ticket.day === 3 ? 'VLAN y subred trabajan juntas; una no reemplaza a la otra.' : 'Primero calcula el tamaño; después ubica cada red.';
  document.querySelector('input[name="decision"][value="approve"]').checked = true;
  $('#rejectReason').disabled = true; $('#rejectReason').value = '';
}

function collectAnswer() {
  const ticket = tickets[state.current];
  return {
    decision: document.querySelector('input[name="decision"]:checked').value,
    rejectReason: $('#rejectReason').value,
    subnets: ticket.requirements.map((r) => {
      const get = (field) => document.querySelector(`[data-name="${CSS.escape(r.name)}"][data-field="${field}"]`)?.value.trim() ?? '';
      return { name: r.name, network: get('network'), prefix: Number(get('prefix')), gateway: get('gateway'), vlan: get('vlan') };
    }),
    trunkReady: $('#trunkCheck').checked, l3Ready: $('#l3Check').checked
  };
}

function renderRuler() {
  const ticket = tickets[state.current];
  const parent = parseCIDR(ticket.block);
  const colors = ['#66d9c1', '#ffc857', '#ee6c7a', '#70a5ff', '#bd93f9'];
  const rows = collectAnswer().subnets.filter((row) => parseIPv4(row.network) !== null && row.prefix >= 8 && row.prefix <= 30);
  $('#addressRuler').innerHTML = rows.map((row, index) => {
    const network = parseIPv4(row.network); const size = blockSize(row.prefix);
    const left = ((network - parent.network) / parent.size) * 100; const width = (size / parent.size) * 100;
    if (left < 0 || left >= 100) return '';
    return `<div class="ruler-segment" style="left:${left}%;width:${Math.min(width, 100 - left)}%;--segment:${colors[index % colors.length]}" title="${row.name}: ${row.network}/${row.prefix}"><span>${row.name}</span><small>/${row.prefix}</small></div>`;
  }).join('');
}

function renderCaseList() {
  $('#caseList').innerHTML = tickets.map((ticket, index) => `<li class="${index === state.current ? 'active' : ''} ${index < state.current ? 'done' : ''}"><span>${index < state.current ? '✓' : index + 1}</span><div><strong>${ticket.id}</strong><small>${ticket.day === 1 ? 'Subnetting' : ticket.day === 2 ? 'Enlace /30' : 'VLANs'}</small></div></li>`).join('');
}

function renderManualTabs(active = 'fundamentos') {
  const day = tickets[state.current].day;
  const available = Object.entries(manualPages).filter(([, page]) => page.day <= day);
  $('#manualTabs').innerHTML = available.map(([key, page]) => `<button data-page="${key}" class="${key === active ? 'active' : ''}">${page.title}</button>`).join('');
  showManualPage(active);
}

function showManualPage(key) {
  const page = manualPages[key] || manualPages.fundamentos;
  $('#manualContent').innerHTML = `<p class="chapter-tag">CAPÍTULO ${page.day}</p><h3>${page.title}</h3>${page.body}`;
  document.querySelectorAll('#manualTabs button').forEach((button) => button.classList.toggle('active', button.dataset.page === key));
}

function showErrors(errors) {
  const feedback = $('#feedback');
  feedback.hidden = false;
  feedback.innerHTML = `<div class="feedback-title"><span>⚠</span><div><strong>${errors.length} ${errors.length === 1 ? 'observación' : 'observaciones'}</strong><small>Corrige el diseño y vuelve a entregarlo.</small></div></div>${errors.map((error) => `<button class="citation" data-manual="${error.manualPage}"><code>${error.code}</code><span>${error.message}</span><b>Consultar manual</b></button>`).join('')}`;
  feedback.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
}

function persist() {
  localStorage.setItem('red-en-regla-progress', state.current);
  localStorage.setItem('red-en-regla-score', state.score);
}

$('#designForm').addEventListener('input', renderRuler);
$('#designForm').addEventListener('submit', (event) => {
  event.preventDefault(); state.attempts += 1;
  const errors = validateTicket(tickets[state.current], collectAnswer());
  if (errors.length) {
    state.score = Math.max(0, state.score - Math.min(errors.length * 8, 40)); $('#scoreValue').textContent = state.score;
    showErrors(errors); persist(); return;
  }
  const bonus = Math.max(20, 100 - state.hints * 15 - (state.attempts - 1) * 10);
  state.score += bonus; $('#scoreValue').textContent = state.score;
  $('#successTitle').textContent = tickets[state.current].possible ? '¡Diseño aprobado!' : '¡Rechazo bien fundamentado!';
  $('#successText').textContent = `Sumaste ${bonus} puntos. ${state.attempts === 1 ? 'Resolviste el caso al primer intento.' : `Necesitaste ${state.attempts} intentos; las correcciones también son aprendizaje.`}`;
  $('#nextButton').textContent = state.current === tickets.length - 1 ? 'VER RESULTADO FINAL' : 'SIGUIENTE EXPEDIENTE';
  persist(); $('#successDialog').showModal();
});

document.querySelectorAll('input[name="decision"]').forEach((radio) => radio.addEventListener('change', () => {
  const rejected = radio.value === 'reject' && radio.checked;
  $('#rejectReason').disabled = !rejected;
  subnetRows.classList.toggle('disabled-rows', rejected);
}));

$('#hintButton').addEventListener('click', () => {
  const ticket = tickets[state.current];
  if (state.hints >= 3) return;
  state.hints += 1; state.score = Math.max(0, state.score - 5);
  $('#scoreValue').textContent = state.score; $('#hintCount').textContent = `${state.hints}/3`;
  $('#hintBox').hidden = false; $('#hintBox').innerHTML = `<strong>PISTA ${state.hints}</strong><p>${ticket.hints[state.hints - 1]}</p>`; persist();
});

$('#nextButton').addEventListener('click', () => {
  $('#successDialog').close();
  if (state.current < tickets.length - 1) { state.current += 1; persist(); renderTicket(); window.scrollTo({ top: 0, behavior: 'smooth' }); }
  else {
    $('#successDialog').showModal(); $('#successTitle').textContent = 'Turno completado';
    $('#successText').textContent = `Resolviste los cinco expedientes con ${state.score} puntos. Ya puedes dimensionar subredes, justificar un rechazo, reservar un /30 y relacionar VLAN con subnetting.`;
    $('#nextButton').hidden = true;
  }
});

$('#manualButton').addEventListener('click', () => $('#manualDialog').showModal());
$('#closeManual').addEventListener('click', () => $('#manualDialog').close());
$('#manualTabs').addEventListener('click', (event) => { if (event.target.dataset.page) showManualPage(event.target.dataset.page); });
$('#feedback').addEventListener('click', (event) => { const button = event.target.closest('[data-manual]'); if (button) { renderManualTabs(button.dataset.manual); $('#manualDialog').showModal(); } });
$('#startButton').addEventListener('click', () => { localStorage.setItem('red-en-regla-seen', '1'); $('#introDialog').close(); });
$('#homeButton').addEventListener('click', () => $('#introDialog').showModal());
$('#resetButton').addEventListener('click', () => { if (confirm('¿Reiniciar todos los expedientes y el puntaje?')) { localStorage.removeItem('red-en-regla-progress'); localStorage.removeItem('red-en-regla-score'); state.current = 0; state.score = 1000; renderTicket(); } });
document.addEventListener('keydown', (event) => { if (event.key.toLowerCase() === 'm' && !$('#manualDialog').open) $('#manualDialog').showModal(); if (event.key === 'Escape' && $('#manualDialog').open) $('#manualDialog').close(); });

renderTicket();
if (!localStorage.getItem('red-en-regla-seen')) $('#introDialog').showModal();

// Expose a reference solution only in development tools; the validator accepts any valid design.
window.subnettingMision24 = { solveCurrent: () => solveTicket(tickets[state.current]) };

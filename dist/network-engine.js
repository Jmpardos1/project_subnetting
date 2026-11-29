const MAX_IP = 2 ** 32 - 1;

export function parseIPv4(value) {
  if (typeof value !== 'string' || !/^(0|[1-9]\d{0,2})(\.(0|[1-9]\d{0,2})){3}$/.test(value)) return null;
  const octets = value.split('.').map(Number);
  if (octets.some((part) => part > 255)) return null;
  return octets.reduce((total, part) => total * 256 + part, 0);
}

export function formatIPv4(value) {
  if (!Number.isInteger(value) || value < 0 || value > MAX_IP) return null;
  return [24, 16, 8, 0].map((shift) => Math.floor(value / (2 ** shift)) % 256).join('.');
}

export function blockSize(prefix) {
  return Number.isInteger(prefix) && prefix >= 0 && prefix <= 32 ? 2 ** (32 - prefix) : null;
}

export function networkOf(ip, prefix) {
  const size = blockSize(prefix);
  return size && Number.isInteger(ip) && ip >= 0 && ip <= MAX_IP ? Math.floor(ip / size) * size : null;
}

export function broadcastOf(network, prefix) {
  const size = blockSize(prefix);
  return size && Number.isInteger(network) ? network + size - 1 : null;
}

export function usableHosts(prefix) {
  const size = blockSize(prefix);
  return size && prefix <= 30 ? size - 2 : 0;
}

export function parseCIDR(cidr) {
  if (typeof cidr !== 'string') return null;
  const [ipText, prefixText, ...rest] = cidr.split('/');
  const ip = parseIPv4(ipText);
  const prefix = /^\d{1,2}$/.test(prefixText || '') ? Number(prefixText) : null;
  if (rest.length || ip === null || prefix === null || prefix < 0 || prefix > 32) return null;
  const network = networkOf(ip, prefix);
  return { ip, prefix, network, broadcast: broadcastOf(network, prefix), size: blockSize(prefix) };
}

export function overlaps(aNetwork, aPrefix, bNetwork, bPrefix) {
  return aNetwork <= broadcastOf(bNetwork, bPrefix) && bNetwork <= broadcastOf(aNetwork, aPrefix);
}

export function requiredPrefix(hosts, gatewayCounts = true) {
  const neededUsable = Number(hosts) + (gatewayCounts ? 1 : 0);
  for (let prefix = 30; prefix >= 8; prefix -= 1) {
    if (usableHosts(prefix) >= neededUsable) return prefix;
  }
  return null;
}

export function solveTicket(ticket) {
  const parent = parseCIDR(ticket.block);
  if (!parent) return null;
  const planned = ticket.requirements.map((requirement, index) => {
    const prefix = requirement.exactPrefix ?? requiredPrefix(requirement.hosts, requirement.gatewayRequired !== false);
    return { ...requirement, prefix, order: index, size: prefix === null ? Infinity : blockSize(prefix) };
  }).sort((a, b) => b.size - a.size);
  if (planned.some((item) => !Number.isFinite(item.size)) || planned.reduce((sum, item) => sum + item.size, 0) > parent.size) return null;
  let cursor = parent.network;
  const rows = planned.map((item) => {
    const row = {
      name: item.name,
      network: formatIPv4(cursor),
      prefix: item.prefix,
      gateway: item.gatewayRequired === false ? '' : formatIPv4(cursor + 1),
      vlan: item.vlan ?? ''
    };
    cursor += item.size;
    return { ...row, order: item.order };
  });
  return rows.sort((a, b) => a.order - b.order).map(({ order, ...row }) => row);
}

function citation(code, message, manualPage = 'fundamentos', target = '') {
  return { code, message, manualPage, target };
}

export function validateTicket(ticket, answer) {
  if (answer.decision === 'reject') {
    if (ticket.possible) return [citation('WRONG_REJECT', 'El expediente sí tiene una solución válida. Calcula el bloque mínimo de cada área antes de rechazarlo.', 'dimensionamiento')];
    if (answer.rejectReason !== ticket.rejectReason) return [citation('WRONG_REJECT_REASON', 'El rechazo es correcto, pero el motivo no corresponde al problema real del expediente.', 'dimensionamiento')];
    return [];
  }
  if (!ticket.possible) return [citation('WRONG_APPROVE', 'La solicitud no cabe en el bloque disponible. Un diseño aprobado debe ser realizable.', 'dimensionamiento')];

  const parent = parseCIDR(ticket.block);
  const errors = [];
  const validRows = [];
  for (const requirement of ticket.requirements) {
    const row = answer.subnets.find((candidate) => candidate.name === requirement.name);
    if (!row) {
      errors.push(citation('MISSING_SUBNET', `Falta una subred para ${requirement.name}.`, 'fundamentos', requirement.name));
      continue;
    }
    const network = parseIPv4(row.network);
    const prefix = Number(row.prefix);
    if (network === null || !Number.isInteger(prefix) || prefix < 8 || prefix > 30) {
      errors.push(citation('BAD_FORMAT', `${requirement.name}: escribe una IPv4 válida y un prefijo entre /8 y /30.`, 'fundamentos', requirement.name));
      continue;
    }
    const size = blockSize(prefix);
    const broadcast = broadcastOf(network, prefix);
    if (networkOf(network, prefix) !== network) {
      errors.push(citation('MISALIGNED', `${formatIPv4(network)}/${prefix} no está alineada: un /${prefix} empieza cada ${size} direcciones.`, 'dimensionamiento', requirement.name));
    }
    if (network < parent.network || broadcast > parent.broadcast) {
      errors.push(citation('OUT_OF_BLOCK', `${requirement.name} sale del bloque ${ticket.block}.`, 'fundamentos', requirement.name));
    }
    const needed = requirement.hosts + (requirement.gatewayRequired === false ? 0 : 1);
    if (usableHosts(prefix) < needed) {
      errors.push(citation('NOT_ENOUGH_HOSTS', `${requirement.name} necesita ${needed} IP usables (${requirement.hosts} equipos${requirement.gatewayRequired === false ? '' : ' + gateway'}), pero /${prefix} solo ofrece ${usableHosts(prefix)}.`, 'dimensionamiento', requirement.name));
    }
    if (requirement.exactPrefix && prefix !== requirement.exactPrefix) {
      const code = requirement.p2p ? 'WASTEFUL_P2P' : 'WRONG_PREFIX';
      errors.push(citation(code, `${requirement.name} debe usar /${requirement.exactPrefix}${requirement.p2p ? ': es la regla de diseño para enlaces punto a punto de esta empresa' : ''}.`, requirement.p2p ? 'punto-a-punto' : 'dimensionamiento', requirement.name));
    }
    if (requirement.gatewayRequired !== false) {
      const gateway = parseIPv4(row.gateway);
      if (gateway === null) {
        errors.push(citation('BAD_FORMAT', `${requirement.name}: el gateway no tiene un formato IPv4 válido.`, 'gateway', requirement.name));
      } else if (gateway === network || gateway === broadcast) {
        errors.push(citation('GW_IS_NET_OR_BCAST', `${formatIPv4(gateway)} está reservada como dirección de ${gateway === network ? 'red' : 'broadcast'}.`, 'gateway', requirement.name));
      } else if (gateway < network || gateway > broadcast) {
        errors.push(citation('GW_OUTSIDE_SUBNET', `El gateway de ${requirement.name} no pertenece a su propia subred.`, 'gateway', requirement.name));
      } else if (gateway !== network + 1) {
        errors.push(citation('GW_NOT_FIRST', `La red funcionaría con otra IP usable, pero la convención de la empresa exige ${formatIPv4(network + 1)} como gateway.`, 'gateway', requirement.name));
      }
    }
    if (requirement.vlan !== undefined) {
      const vlan = Number(row.vlan);
      if (!Number.isInteger(vlan) || vlan < 2 || vlan > 4094) {
        errors.push(citation('VLAN_INVALID_ID', `${requirement.name}: usa un ID entre 2 y 4094; la VLAN 1 no se asigna a usuarios.`, 'vlans', requirement.name));
      } else if (vlan !== requirement.vlan) {
        errors.push(citation('PORT_WRONG_VLAN', `${requirement.name} debe conservar la VLAN ${requirement.vlan} indicada en el plano.`, 'vlans', requirement.name));
      }
    }
    validRows.push({ name: requirement.name, network, prefix });
  }
  for (let i = 0; i < validRows.length; i += 1) {
    for (let j = i + 1; j < validRows.length; j += 1) {
      if (overlaps(validRows[i].network, validRows[i].prefix, validRows[j].network, validRows[j].prefix)) {
        errors.push(citation('OVERLAP', `${validRows[i].name} y ${validRows[j].name} ocupan direcciones que se solapan.`, 'dimensionamiento'));
      }
    }
  }
  if (ticket.vlanChallenge) {
    if (!answer.trunkReady) errors.push(citation('TRUNK_MISSING_VLAN', 'El trunk debe transportar todas las VLAN que cruzan entre switches.', 'vlans'));
    if (!answer.l3Ready) errors.push(citation('NO_L3_FOR_INTERVLAN', 'Las VLAN separan capa 2; para comunicarlas hace falta un router o switch de capa 3.', 'vlans'));
  }
  return errors;
}

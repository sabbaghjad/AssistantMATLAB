'use strict';

// Grille rectiligne aux limites des blocs et aux ports, en coordonnées du modèle.
function routeWires(blocks, links) {
  const clearance = 5;
  const boxes = blocks.map(({ x, y, width, height }) =>
    [x - clearance, y - clearance, x + width + clearance, y + height + clearance]);
  const xTracks = new Set();
  const yTracks = new Set();
  for (const [left, top, right, bottom] of boxes) {
    for (const x of [left - 14, left, right, right + 14]) xTracks.add(x);
    for (const y of [top - 14, top, bottom, bottom + 14]) yTracks.add(y);
  }
  for (const { start, end } of links) {
    xTracks.add(start[0]); xTracks.add(end[0]);
    yTracks.add(start[1]); yTracks.add(end[1]);
  }
  const xs = [...xTracks].sort((a, b) => a - b);
  const ys = [...yTracks].sort((a, b) => a - b);
  if (xs.length * ys.length > 50000) return links.map(() => null);
  const stride = xs.length;
  const size = stride * ys.length;
  const blocked = [new Uint8Array(size), new Uint8Array(size)];
  for (let row = 0; row < ys.length; row++) {
    const y = ys[row];
    for (let column = 0; column < stride; column++) {
      const x = xs[column];
      const vertex = row * stride + column;
      for (const [left, top, right, bottom] of boxes) {
        if (y > top && y < bottom && x < right && xs[column + 1] > left) blocked[0][vertex] = 1;
        if (x > left && x < right && y < bottom && ys[row + 1] > top) blocked[1][vertex] = 1;
      }
    }
  }
  const usedEdges = new Map();
  const usedPorts = new Uint8Array(size);
  const routes = links.map(() => null);
  const ordered = links.map((link, index) => ({ ...link, index })).sort((a, b) =>
    Number(a.end[0] < a.start[0]) - Number(b.end[0] < b.start[0]));
  const steps = [[1, 0], [-1, 0], [0, 1], [0, -1]];

  for (const link of ordered) {
    const vertexAt = ([x, y]) => ys.indexOf(y) * stride + xs.indexOf(x);
    const start = vertexAt(link.start);
    const end = vertexAt(link.end);
    const [sourceX, sourceY] = link.startDirection;
    const [targetX, targetY] = link.endDirection;
    const targetAxis = targetX ? 0 : 1;
    const first = start * 2 + (sourceX ? 0 : 1);
    const previous = new Int32Array(size * 2).fill(-1);
    const costs = new Float64Array(size * 2).fill(Infinity);
    const queue = [];
    costs[first] = 0;
    const heuristic = vertex => Math.abs(xs[vertex % stride] - link.end[0]) +
      Math.abs(ys[Math.floor(vertex / stride)] - link.end[1]);
    enqueue(queue, { state: first, priority: heuristic(start), cost: 0 });
    let found = -1;
    while (queue.length) {
      const { state, cost } = dequeue(queue);
      if (cost !== costs[state]) continue;
      const vertex = Math.floor(state / 2);
      if (vertex === end) { found = state; break; }
      const column = vertex % stride;
      const row = Math.floor(vertex / stride);
      for (const [dx, dy] of steps) {
        const x = column + dx;
        const y = row + dy;
        if (x < 0 || x >= stride || y < 0 || y >= ys.length) continue;
        const next = y * stride + x;
        if ((vertex === start && dx * sourceX + dy * sourceY < 0) ||
            (next === end && dx * targetX + dy * targetY > 0)) continue;
        const axis = dx ? 0 : 1;
        const segment = Math.min(vertex, next);
        if (blocked[axis][segment]) continue;
        const occupied = usedEdges.get(segment * 2 + axis);
        const length = Math.abs(xs[x] - xs[column]) + Math.abs(ys[y] - ys[row]);
        // Un tronc commun est permis seulement pour des départs du même port.
        const overlap = occupied && occupied !== link.signal ? 300 + length : 0;
        const crossing = next !== end && (usedPorts[next] & (axis ? 1 : 2)) ? 140 : 0;
        const turn = Number(axis !== state % 2) + Number(next === end && axis !== targetAxis);
        const total = cost + length + overlap + crossing + 24 * turn;
        const nextState = next * 2 + axis;
        if (total >= costs[nextState]) continue;
        costs[nextState] = total;
        previous[nextState] = state;
        enqueue(queue, { state: nextState, priority: total + heuristic(next), cost: total });
      }
    }
    if (found < 0) continue;
    const vertices = [];
    for (let state = found; state >= 0; state = previous[state]) {
      const vertex = Math.floor(state / 2);
      vertices.push(vertex);
      if (previous[state] < 0) break;
      const before = Math.floor(previous[state] / 2);
      const axis = state % 2;
      const key = Math.min(vertex, before) * 2 + axis;
      if (!usedEdges.has(key)) usedEdges.set(key, link.signal);
      usedPorts[vertex] |= 1 << axis;
      usedPorts[before] |= 1 << axis;
    }
    vertices.reverse();
    routes[link.index] = vertices.filter((vertex, i) =>
      i === 0 || i === vertices.length - 1 ||
      Math.abs(vertices[i - 1] - vertex) !== Math.abs(vertices[i + 1] - vertex))
      .map(vertex => [xs[vertex % stride], ys[Math.floor(vertex / stride)]]);
  }
  return routes;
}

function enqueue(queue, item) {
  let index = queue.length;
  queue.push(item);
  while (index > 0) {
    const parent = (index - 1) >> 1;
    if (queue[parent].priority <= item.priority) break;
    queue[index] = queue[parent];
    index = parent;
  }
  queue[index] = item;
}

function dequeue(queue) {
  const head = queue[0];
  const tail = queue.pop();
  if (!queue.length) return head;
  let index = 0;
  while (index * 2 + 1 < queue.length) {
    let child = index * 2 + 1;
    if (child + 1 < queue.length && queue[child + 1].priority < queue[child].priority) child++;
    if (queue[child].priority >= tail.priority) break;
    queue[index] = queue[child];
    index = child;
  }
  queue[index] = tail;
  return head;
}

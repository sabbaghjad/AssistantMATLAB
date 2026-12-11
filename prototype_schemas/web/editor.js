'use strict';

function setup(bridge) {
  try {
    openEditor(bridge);
  } catch (error) {
    document.getElementById('status').textContent = 'Ouverture impossible · ' + error.message;
    bridge.sendEventToMATLAB('diagnosticErreur', { message: error.message });
  }
}

function openEditor(bridge) {
  const { Client, Graph, Point, UndoManager, InternalEvent, gestureUtils } = SchemaGraph;
  const byId = id => document.getElementById(id);
  const canvas = byId('canvas');
  const status = message => { byId('status').textContent = message; };
  const started = performance.now();
  const definitions = {
    input: ['Entrée X', 'X', 0], output: ['Sortie Y', 'Y', 1],
    gain: ['Gain', 'K', 1], transfer: ['Fonction de transfert', '', 1],
    sum: ['Sommateur', 'Σ', 2], junction: ['Jonction', '', 1],
    integrator: ['Intégrateur', '1/s', 1], derivative: ['Dérivateur', 's', 1],
    delay: ['Retard', 'z^(-1)', 1]
  };
  const sides = {
    west: ['Gauche', -1, 0], east: ['Droite', 1, 0],
    north: ['Haut', 0, -1], south: ['Bas', 0, 1]
  };
  Client.imageBasePath = 'vendor/images';
  const graph = new Graph(canvas);
  const model = graph.getDataModel();
  const parent = graph.getDefaultParent();
  const configuration = bridge.Data ?? {};
  let domain = configuration.domain ?? 'laplace';
  let inspectedBlock = null;
  let inspectedValue = null;
  const saved = new Map();
  const history = new UndoManager(80);
  graph.setConnectable(true);
  graph.setAllowDanglingEdges(false);
  graph.setMultigraph(true);
  graph.setCellsResizable(false);
  graph.setCellsEditable(false);
  graph.isCellFoldable = () => false;
  graph.setPanning(true);
  graph.setGridSize(16);
  graph.getPlugin('PanningHandler').usePopupTrigger = true;
  graph.getPlugin('ConnectionHandler').movePreviewAway = true;
  Object.assign(graph.getStylesheet().getDefaultEdgeStyle(), {
    edgeStyle: 'orthogonalEdgeStyle', rounded: false, strokeColor: '#36566e',
    strokeWidth: 1.5, endArrow: 'classic', jettySize: 16
  });
  const connectionConstraint = graph.getConnectionConstraint.bind(graph);
  graph.getConnectionConstraint = (edge, terminal, source) => {
    const constraint = connectionConstraint(edge, terminal, source);
    const direction = sides[terminal?.cell.value?.side];
    if (direction) {
      constraint.point = new Point((direction[1] + 1) / 2, (direction[2] + 1) / 2);
      constraint.perimeter = false;
    }
    return constraint;
  };
  graph.convertValueToString = cell => {
    const item = cell.value;
    if (!item) return '';
    return item.port ? (item.sign === -1 ? '−' : item.sign === 1 ? '+' : '') : item.expression ?? '';
  };
  const defaultLabel = graph.getLabel.bind(graph);
  const mathLabels = new WeakMap();
  graph.getLabel = cell => {
    const item = cell.value;
    if (!item?.expression || item.type === 'sum') return defaultLabel(cell);
    if (!mathLabels.has(item)) mathLabels.set(item, mathLabel(item.expression));
    return mathLabels.get(item);
  };
  graph.isValidSource = cell => cell?.value?.port === 'out';
  graph.isValidTarget = cell => cell?.value?.port === 'in';
  graph.getEdgeValidationError = (edge, source, target) => {
    if (!graph.isValidSource(source) || !graph.isValidTarget(target)) return 'Relier une sortie à une entrée.';
    if (target.getEdges().some(wire => wire !== edge && wire.getTerminal(false) === target)) {
      return 'Ce port reçoit déjà un signal.';
    }
    return null;
  };
  const movable = graph.isCellMovable.bind(graph);
  graph.isCellMovable = cell => !cell?.value?.port && movable(cell);
  const remember = (_, event) => { history.undoableEditHappened(event.getProperty('edit')); updateButtons(); };
  model.addListener(InternalEvent.UNDO, remember);
  history.addListener(InternalEvent.UNDO, updateButtons);
  history.addListener(InternalEvent.REDO, updateButtons);
  graph.getSelectionModel().addListener(InternalEvent.CHANGE, inspect);

  function selectedBlocks() {
    return [...new Set(graph.getSelectionCells().map(cell => cell.value?.port ? cell.parent : cell)
      .filter(cell => cell.value?.type))];
  }

  function addBlock(type, x, y, expression, ports = []) {
    const [, label, defaultInputs] = definitions[type];
    const inputs = type === 'sum' ? ports.filter(port => port.direction === 'in').length || defaultInputs : defaultInputs;
    const compact = type === 'junction';
    const round = compact || type === 'sum';
    const block = graph.insertVertex({
      parent, value: { type, expression: expression ?? (type === 'transfer' ? (domain === 'z' ? '1/(1-z^(-1)/2)' : '1/(s+1)') : label) },
      position: [x, y], size: compact ? [34, 28] : round ? [52, Math.max(56, 18 * (inputs + 1))] : [120, 48],
      style: { shape: round ? 'ellipse' : 'rectangle', rounded: !round, arcSize: 10,
        fillColor: compact ? '#d3e5ed' : '#e8f4f4', strokeColor: '#416e7d', fontColor: '#142b40', fontSize: 13 }
    });
    block.setConnectable(false);
    for (let i = 0; i < inputs; i++) {
      const saved = ports.find(port => port.direction === 'in' && port.index === i);
      addPort(block, 'in', i, saved?.side ?? (type === 'sum' && i === 1 ? 'south' : 'west'),
        type === 'sum' ? saved?.sign ?? 1 : 0);
    }
    if (type !== 'output') addPort(block, 'out', 0, ports.find(port => port.direction === 'out')?.side ?? 'east', 0);
    arrangePorts(block);
    return block;
  }

  function addPort(block, port, index, side, sign) {
    const cell = graph.insertVertex({
      parent: block, value: { port, index, sign, side }, relative: true, position: [0, 0], size: [14, 14],
      style: { shape: 'ellipse', fillColor: port === 'out' ? '#116576' : '#fff', strokeColor: '#116576',
        fontColor: '#142b40', fontStyle: 1, fontSize: 11, movable: false, resizable: false, portConstraint: side }
    });
    const geometry = cell.getGeometry().clone();
    geometry.offset = new Point(-7, -7);
    model.setGeometry(cell, geometry);
  }

  function arrangePorts(block) {
    const ports = block.getChildren();
    if (block.value.type === 'sum') {
      const count = side => ports.filter(port => port.value.side === side).length;
      const width = Math.max(52, 18 * (1 + Math.max(count('north'), count('south'))));
      const height = Math.max(56, 18 * (1 + Math.max(count('west'), count('east'))));
      const old = block.getGeometry();
      if (width !== old.width || height !== old.height) {
        const geometry = old.clone();
        geometry.width = width;
        geometry.height = height;
        model.setGeometry(block, geometry);
      }
    }
    for (const [side, [, dx, dy]] of Object.entries(sides)) {
      const group = ports.filter(port => port.value.side === side);
      group.forEach((port, index) => {
        const position = (index + 1) / (group.length + 1);
        const old = port.getGeometry();
        const x = dx ? (dx + 1) / 2 : position;
        const y = dy ? (dy + 1) / 2 : position;
        if (old.x === x && old.y === y) return;
        const geometry = old.clone();
        geometry.x = x;
        geometry.y = y;
        model.setGeometry(port, geometry);
      });
    }
  }

  const portAt = (block, direction, index = 0) =>
    block.getChildren().find(cell => cell.value?.port === direction && cell.value.index === index);
  function wire(source, target, points) {
    const edge = graph.insertEdge({ parent, source, target });
    if (points?.length) setRoute(edge, points);
    return edge;
  }

  function setRoute(edge, points) {
    const current = edge.getGeometry();
    const previous = current.points ?? [];
    if (previous.length === (points?.length ?? 0) &&
        previous.every((point, index) => point.x === points[index][0] && point.y === points[index][1]) &&
        !!edge.getStyle().noEdgeStyle === !!points?.length) return;
    const geometry = current.clone();
    geometry.points = points?.map(([x, y]) => new Point(x, y)) ?? null;
    model.setGeometry(edge, geometry);
    model.setStyle(edge, { ...edge.getStyle(), noEdgeStyle: !!points?.length });
  }

  function reroute() {
    const edges = graph.getChildEdges(parent);
    if (!edges.length) return;
    const blocks = graph.getChildVertices(parent).map(block => block.getGeometry());
    const exitPoint = port => {
      const block = port.parent.getGeometry();
      const position = port.getGeometry();
      const [, dx, dy] = sides[port.value.side];
      return [block.x + block.width * position.x + dx * 10, block.y + block.height * position.y + dy * 10];
    };
    const links = edges.map(edge => {
      const source = edge.getTerminal(true);
      const target = edge.getTerminal(false);
      return { start: exitPoint(source), end: exitPoint(target),
        startDirection: sides[source.value.side].slice(1), endDirection: sides[target.value.side].slice(1),
        signal: source.id };
    });
    const routes = routeWires(blocks, links);
    graph.batchUpdate(() => edges.forEach((edge, index) => setRoute(edge, routes[index])));
    status(routes.every(Boolean) ? 'Fils réorganisés. Les blocs gardent leur place.'
      : 'Certains fils gardent un tracé automatique. Espace les blocs concernés.');
  }
  function resetBlockRoutes(blocks) {
    for (const edge of graph.getChildEdges(parent)) {
      if (edge.getGeometry().points?.length && [true, false].some(source => blocks.has(edge.getTerminal(source)?.parent))) {
        setRoute(edge, null);
      }
    }
  }
  graph.addListener(InternalEvent.MOVE_CELLS, (_, event) => resetBlockRoutes(new Set(event.getProperty('cells'))));

  function palette() {
    const zone = byId('palette');
    zone.replaceChildren();
    const available = ['input', 'output', 'gain', 'transfer', 'sum', domain === 'z' ? 'delay' : 'integrator',
      ...(domain === 'laplace' ? ['derivative'] : [])];
    for (const type of available) {
      const button = document.createElement('button');
      button.className = 'palette-item';
      button.textContent = definitions[type][0];
      zone.append(button);
      const dragSource = gestureUtils.makeDraggable(button, graph, (g, event, target, x, y) => {
        let block;
        graph.batchUpdate(() => { block = addBlock(type, x, y); });
        graph.setSelectionCell(block);
        if (inspectedBlock === block && !byId('properties').hidden) {
          // Attendre la fin du geste maxGraph avant de transférer le focus.
          requestAnimationFrame(() => focusExpression(block));
          status('Saisis l’expression du nouveau bloc, puis valide avec Entrée ou Appliquer.');
        } else {
          canvas.focus();
          status(definitions[type][0] + ' ajouté.');
        }
      });
      dragSource.checkEventSource = false;
    }
  }

  function inspect() {
    const blocks = selectedBlocks();
    const block = blocks.length === 1 ? blocks[0] : null;
    const editable = block && ['gain', 'transfer'].includes(block.value.type);
    const sum = block?.value.type === 'sum';
    byId('properties').hidden = !editable;
    byId('selection').textContent = block ? definitions[block.value.type][0] : 'Sélectionne un bloc.';
    byId('add-input').hidden = !sum;
    byId('add-input').disabled = sum && block.getChildren().filter(cell => cell.value.port === 'in').length >= 6;
    byId('property-help').textContent = sum ? 'Toutes les entrées sont positives. Pour un retour négatif, saisis un gain négatif dans la boucle.'
      : editable ? 'Valide avec Entrée ou Appliquer. Pour reprendre la saisie, double-clique sur le bloc ou appuie sur F2.' : '';
    if (editable && (inspectedBlock !== block || inspectedValue !== block.value)) {
      byId('expression').value = block.value.expression;
      byId('expression-state').textContent = '';
    }
    inspectedBlock = block;
    inspectedValue = block?.value;
    inspectPorts(block);
    updateButtons();
  }

  function inspectPorts(block) {
    const ports = byId('port-sides');
    ports.replaceChildren();
    byId('ports').hidden = !block;
    const terminals = block?.getChildren() ?? [];
    byId('flip-ports').hidden = terminals.length !== 2 || block?.value.type === 'sum';
    for (const port of terminals) {
      const label = document.createElement('label');
      label.append(port.value.port === 'out' ? 'Sortie' : block.value.type === 'sum'
        ? 'Entrée ' + (port.value.index + 1) : 'Entrée');
      const side = document.createElement('select');
      for (const [id, [name]] of Object.entries(sides)) side.add(new Option(name, id));
      side.value = port.value.side;
      side.onchange = () => changeSides(block, [[port, side.value]]);
      label.append(side);
      ports.append(label);
    }
  }

  function changeSides(block, changes) {
    graph.batchUpdate(() => {
      for (const [port, side] of changes) {
        model.setValue(port, { ...port.value, side });
        model.setStyle(port, { ...port.getStyle(), portConstraint: side });
      }
      arrangePorts(block);
      resetBlockRoutes(new Set([block]));
    });
    status('Côté des ports modifié. Démêle les fils pour recalculer leurs trajets.');
  }

  byId('flip-ports').onclick = () => {
    const [first, second] = inspectedBlock.getChildren();
    changeSides(inspectedBlock, [[first, second.value.side], [second, first.value.side]]);
    inspectPorts(inspectedBlock);
  };

  function focusExpression(block) {
    if (inspectedBlock !== block || byId('properties').hidden) return;
    const field = byId('expression');
    field.focus({ preventScroll: true });
    field.select();
  }

  function applyExpression() {
    const block = inspectedBlock;
    if (!block || byId('properties').hidden) return;
    const field = byId('expression');
    const expression = field.value.trim();
    if (!expression) {
      byId('expression-state').textContent = 'Le champ Expression est vide.';
      field.focus();
      return;
    }
    if (expression !== block.value.expression) model.setValue(block, { ...block.value, expression });
    field.value = expression;
    inspect();
    byId('expression-state').textContent = 'Expression appliquée au bloc.';
  }
  byId('apply-expression').onclick = applyExpression;
  byId('expression').addEventListener('input', () => {
    byId('expression-state').textContent = byId('expression').value.trim() === inspectedBlock?.value.expression
      ? '' : 'Modification à appliquer.';
  });
  byId('expression').addEventListener('keydown', event => {
    if (event.key !== 'Enter' || event.isComposing) return;
    event.preventDefault();
    event.stopPropagation();
    applyExpression();
  });
  byId('properties').addEventListener('submit', event => {
    event.preventDefault();
    applyExpression();
  });
  byId('add-input').onclick = () => {
    const [block] = selectedBlocks();
    if (block?.value.type !== 'sum') return;
    const ports = block.getChildren().filter(cell => cell.value.port === 'in');
    if (ports.length >= 6) return;
    graph.batchUpdate(() => {
      addPort(block, 'in', ports.length, 'west', 1);
      arrangePorts(block);
      resetBlockRoutes(new Set([block]));
    });
    inspect();
  };

  graph.addListener(InternalEvent.DOUBLE_CLICK, (_, event) => {
    const cell = event.getProperty('cell');
    if (!cell) return;
    if (cell.isEdge()) {
      const original = event.getProperty('event');
      const point = graph.getPointForEvent(original);
      const source = cell.getTerminal(true);
      const target = cell.getTerminal(false);
      graph.batchUpdate(() => {
        graph.removeCells([cell]);
        const junction = addBlock('junction', point.x - 17, point.y - 14);
        wire(source, portAt(junction, 'in'));
        wire(portAt(junction, 'out'), target);
      });
      status('Jonction ajoutée sur le fil.');
    } else {
      const block = cell.value?.port ? cell.parent : cell;
      graph.setSelectionCell(block);
      inspect();
      focusExpression(block);
    }
    event.consume();
  });

  function snapshot() {
    const view = graph.getView();
    const nodes = graph.getChildVertices(parent).map(block => {
      const geometry = block.getGeometry();
      const ports = block.getChildren().map(cell => {
        const position = cell.getGeometry();
        return { id: cell.id, direction: cell.value.port, index: cell.value.index,
          sign: cell.value.sign, side: cell.value.side, x: position.x, y: position.y };
      });
      return { id: block.id, type: block.value.type, expression: block.value.expression,
        x: geometry.x, y: geometry.y, width: geometry.width, height: geometry.height, ports };
    });
    const links = graph.getChildEdges(parent).map(edge => {
      const from = edge.getTerminal(true);
      const to = edge.getTerminal(false);
      const points = (edge.getGeometry().points ?? []).map(p => [p.x, p.y]);
      const drawing = (view.getState(edge)?.absolutePoints ?? []).filter(Boolean).map(point =>
        [point.x / view.scale - view.translate.x, point.y / view.scale - view.translate.y]);
      return { id: edge.id, source: from.parent.id, sourcePort: from.id, target: to.parent.id,
        targetPort: to.id, points, drawing };
    });
    return { schemaVersion: 1, domain, nodes, links };
  }

  function load(diagram) {
    const ports = new Map();
    graph.batchUpdate(() => {
      graph.removeCells(graph.getChildCells(parent));
      for (const node of diagram.nodes) {
        const block = addBlock(node.type, node.x, node.y, node.expression, node.ports);
        for (const port of node.ports) ports.set(port.id, portAt(block, port.direction, port.index));
      }
      for (const link of diagram.links) wire(ports.get(link.sourcePort), ports.get(link.targetPort), link.points);
    });
    graph.clearSelection();
  }

  function example() {
    graph.batchUpdate(() => {
      graph.removeCells(graph.getChildCells(parent));
      const x = addBlock('input', 32, 132);
      const sum = addBlock('sum', 214, 128);
      const process = addBlock('transfer', 331, 132);
      const junction = addBlock('junction', 509, 142);
      const y = addBlock('output', 612, 132);
      const feedback = addBlock('gain', 351, 275, '-1/2',
        [{ direction: 'in', index: 0, side: 'east' }, { direction: 'out', index: 0, side: 'west' }]);
      wire(portAt(x, 'out'), portAt(sum, 'in'));
      wire(portAt(sum, 'out'), portAt(process, 'in'));
      wire(portAt(process, 'out'), portAt(junction, 'in'));
      wire(portAt(junction, 'out'), portAt(y, 'in'));
      wire(portAt(junction, 'out'), portAt(feedback, 'in'));
      wire(portAt(feedback, 'out'), portAt(sum, 'in', 1));
      reroute();
    });
    graph.clearSelection();
    fit();
    status('Exemple chargé · rétroaction négative.');
  }

  function fit() {
    graph.getView().scaleAndTranslate(1, 0, 0);
    const bounds = graph.getGraphBounds();
    if (bounds.width > 0 && bounds.height > 0) {
      const scale = Math.min(1, (canvas.clientWidth - 42) / bounds.width,
        (canvas.clientHeight - 42) / bounds.height);
      if (scale > 0) {
        graph.getView().scaleAndTranslate(scale,
          (canvas.clientWidth / scale - bounds.width) / 2 - bounds.x,
          (canvas.clientHeight / scale - bounds.height) / 2 - bounds.y);
      }
    }
    grid();
  }
  function grid() {
    const view = graph.getView();
    const step = graph.getGridSize() * view.scale;
    canvas.style.backgroundSize = step + 'px ' + step + 'px';
    canvas.style.backgroundPosition = (view.translate.x * view.scale + graph.panDx) + 'px ' +
      (view.translate.y * view.scale + graph.panDy) + 'px';
  }
  for (const event of [InternalEvent.SCALE, InternalEvent.TRANSLATE, InternalEvent.SCALE_AND_TRANSLATE]) {
    graph.getView().addListener(event, grid);
  }
  graph.addListener(InternalEvent.PAN, grid);

  function updateButtons() {
    byId('undo').disabled = !history.canUndo();
    byId('redo').disabled = !history.canRedo();
    byId('remove').disabled = graph.isSelectionEmpty();
    byId('duplicate').disabled = selectedBlocks().length === 0;
    byId('route').disabled = graph.getChildEdges(parent).length === 0;
  }
  const undo = () => { history.undo(); inspect(); };
  const redo = () => { history.redo(); inspect(); };
  const remove = () => graph.removeCells([...new Set(graph.getSelectionCells()
    .map(cell => cell.value?.port ? cell.parent : cell))], true);
  function duplicate() {
    const selected = selectedBlocks();
    if (!selected.length) return;
    const set = new Set(selected);
    const links = graph.getChildEdges(parent).filter(edge =>
      set.has(edge.getTerminal(true)?.parent) && set.has(edge.getTerminal(false)?.parent));
    const copies = new Map();
    graph.batchUpdate(() => {
      for (const block of selected) {
        const { x, y } = block.getGeometry();
        const ports = block.getChildren().map(port => ({
          direction: port.value.port, index: port.value.index, sign: port.value.sign, side: port.value.side
        }));
        copies.set(block, addBlock(block.value.type, x + 32, y + 32, block.value.expression, ports));
      }
      for (const edge of links) {
        const source = edge.getTerminal(true);
        const target = edge.getTerminal(false);
        wire(portAt(copies.get(source.parent), 'out', source.value.index),
          portAt(copies.get(target.parent), 'in', target.value.index));
      }
    });
    graph.setSelectionCells([...copies.values()]);
  }

  byId('undo').onclick = undo;
  byId('redo').onclick = redo;
  byId('remove').onclick = remove;
  byId('duplicate').onclick = duplicate;
  byId('fit').onclick = fit;
  byId('route').onclick = reroute;
  byId('zoom-in').onclick = () => graph.zoomIn();
  byId('zoom-out').onclick = () => graph.zoomOut();
  byId('new-diagram').onclick = () => {
    graph.removeCells(graph.getChildCells(parent));
    graph.clearSelection();
    graph.getView().scaleAndTranslate(1, 0, 0);
    canvas.focus();
    status('Canevas vide. Glisse un composant pour commencer.');
  };
  byId('example').onclick = () => { example(); canvas.focus(); };
  byId('domain').value = domain;
  byId('domain').disabled = !!configuration.integrated;
  byId('domain').onchange = event => {
    saved.set(domain, snapshot());
    domain = event.target.value;
    palette();
    if (saved.has(domain)) { load(saved.get(domain)); fit(); } else example();
    history.clear();
    updateButtons();
    canvas.focus();
  };
  canvas.addEventListener('pointerdown', () => canvas.focus());
  canvas.addEventListener('contextmenu', event => event.preventDefault());
  canvas.addEventListener('wheel', event => {
    event.preventDefault();
    if (event.deltaY < 0) graph.zoomIn(); else graph.zoomOut();
  }, { passive: false });
  document.addEventListener('keydown', event => {
    if (event.key !== 'F2' || byId('properties').hidden) return;
    event.preventDefault();
    focusExpression(inspectedBlock);
  });
  canvas.addEventListener('keydown', event => {
    if (event.key === 'Delete') remove();
    else if (event.ctrlKey && event.key.toLowerCase() === 'd') duplicate();
    else if (event.ctrlKey && (event.key.toLowerCase() === 'y' || (event.shiftKey && event.key.toLowerCase() === 'z'))) redo();
    else if (event.ctrlKey && event.key.toLowerCase() === 'z') undo();
    else return;
    event.preventDefault();
  });
  function send() {
    if (configuration.integrated && inspectedBlock && !byId('properties').hidden &&
        byId('expression').value.trim() !== inspectedBlock.value.expression) {
      status('Applique la modification de l’expression avant d’utiliser le schéma.');
      return;
    }
    bridge.sendEventToMATLAB('schema', { json: JSON.stringify(snapshot()) });
    status('Schéma envoyé à MATLAB.');
  }
  byId('export').onclick = send;
  bridge.addEventListener('demanderSchema', send);
  bridge.addEventListener('schemaRecu', event => status(event.Data.message));

  palette();
  if (configuration.json) {
    load(JSON.parse(configuration.json));
    fit();
    status('Schéma chargé.');
  } else if (configuration.integrated) {
    status('Glisse les composants sur le canevas, puis raccorde leurs ports.');
  } else {
    example();
  }
  history.clear();
  updateButtons();
  if (configuration.integrated) byId('export').textContent = 'Utiliser le schéma';
  byId('export').disabled = false;
  bridge.sendEventToMATLAB('pret', {
    montageMs: performance.now() - started,
    pointerEvents: typeof PointerEvent === 'function',
    capturePointer: typeof Element.prototype.setPointerCapture === 'function',
    ressourcesDistantes: performance.getEntriesByType('resource').filter(entry => {
      const url = new URL(entry.name);
      return /^https?:$/.test(url.protocol) && url.origin !== location.origin;
    }).map(entry => entry.name)
  });
}

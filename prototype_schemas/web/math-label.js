'use strict';

// Le texte saisi reste la source du bloc. MathML ne sert qu'au dessin.
function mathLabel(expression) {
  if (!expression || expression.length > 256) return expression;
  const math = (name, ...children) => {
    const element = document.createElementNS('http://www.w3.org/1998/Math/MathML', name);
    element.append(...children);
    return element;
  };
  const greek = { alpha: 'α', beta: 'β', gamma: 'γ', theta: 'θ', lambda: 'λ',
    mu: 'μ', omega: 'ω', pi: 'π', sigma: 'σ', tau: 'τ', zeta: 'ζ' };
  const tokens = expression.match(/(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?|[\p{L}][\p{L}\d_]*|[^\s]/gu);
  if (!tokens) return expression;
  let index = 0;
  const peek = () => tokens[index];
  const atom = token => !!token && /^[\p{L}\d.(]/u.test(token);
  const strip = node => node.group ?? node.element;

  function parse(minimum = 0) {
    const token = tokens[index++];
    let left;
    if (token === '(') {
      const group = parse().element;
      if (tokens[index++] !== ')') throw new Error('parenthèse');
      left = { group, element: math('mrow', math('mo', '('), group, math('mo', ')')) };
    } else if (token === '-' || token === '+') {
      left = { element: math('mrow', math('mo', token === '-' ? '−' : '+'), parse(3).element) };
    } else if (token && /^[\d.]/.test(token) && token !== '.') {
      left = { element: math('mn', token) };
    } else if (token && /^\p{L}/u.test(token)) {
      const [name, subscript] = token.split('_');
      const base = math('mi', Object.hasOwn(greek, name) ? greek[name] : name);
      left = { element: subscript && !token.slice(name.length + 1).includes('_')
        ? math('msub', base, math(/^\d+$/.test(subscript) ? 'mn' : 'mi', subscript))
        : math('mi', Object.hasOwn(greek, token) ? greek[token] : token) };
    } else {
      throw new Error('expression');
    }
    while (index < tokens.length) {
      const next = peek();
      const implicit = atom(next);
      const precedence = next === '^' ? 4 : next === '*' || next === '/' || implicit ? 2
        : next === '+' || next === '-' ? 1 : 0;
      if (!precedence || precedence < minimum) break;
      if (!implicit) index++;
      const right = parse(next === '^' ? precedence : precedence + 1);
      if (next === '/') left = { element: math('mfrac', strip(left), strip(right)) };
      else if (next === '^') left = { element: math('msup', left.element, strip(right)) };
      else left = { element: math('mrow', left.element,
        math('mo', implicit ? '\u2062' : next === '*' ? '·' : next === '-' ? '−' : next), right.element) };
    }
    return left;
  }
  try {
    const parsed = parse();
    if (index !== tokens.length) return expression;
    const label = document.createElement('span');
    label.className = 'math-label';
    label.setAttribute('aria-label', expression);
    label.append(math('math', parsed.element));
    return label;
  } catch {
    return expression;
  }
}

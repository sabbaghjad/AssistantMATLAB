'use strict';

function mathLiveToMatlab(latex) {
    const commands = {
        '\\cdot': '*', '\\times': '*', '\\div': '/', '\\pi': 'pi', '\\delta': 'delta',
        '\\sin': 'sin', '\\cos': 'cos', '\\tan': 'tan', '\\exp': 'exp', '\\ln': 'log',
        '\\frac': '\\frac', '\\sqrt': '\\sqrt'
    };
    const lexer = /\s+|\\[a-zA-Z]+|\\[,!;:]|(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?|[a-zA-Z]|[πδ−+*/^{}()[\]-]/gy;

    function tokenize(source) {
        const tokens = [];
        lexer.lastIndex = 0;
        while (lexer.lastIndex < source.length) {
            const offset = lexer.lastIndex;
            const match = lexer.exec(source);
            if (!match) throw new Error('Symbole non pris en charge près de « ' + source.slice(offset, offset + 12) + ' ».');
            const token = match[0];
            if (/^\s|^\\[,!;:]$|^\\(?:left|right|mleft|mright)$/.test(token)) continue;
            if (token.startsWith('\\') && !Object.hasOwn(commands, token)) {
                throw new Error('Commande non prise en charge : ' + token + '.');
            }
            tokens.push(commands[token] ?? ({ 'π': 'pi', 'δ': 'delta', '−': '-' }[token] ?? token));
        }
        return tokens;
    }

    const tokens = tokenize(latex);
    let pos = 0;
    const peek = () => tokens[pos];
    const take = () => tokens[pos++];
    const startsAtom = (token) => token !== undefined && /^(?:[a-zA-Z0-9.]|[({[]|\\)/.test(token);

    function requireToken(token) {
        if (take() !== token) throw new Error('Vérifie les parenthèses et les cases à remplir.');
    }

    function group(close) {
        const result = expression();
        requireToken(close);
        return result;
    }

    function argument() {
        const token = peek();
        if (token === '{') {
            take();
            return group('}');
        }
        // TeX accepts a single unbraced token, including each digit of \frac14.
        if (token && /^\d/.test(token)) {
            take();
            if (token.length > 1) tokens.splice(pos, 0, ...tokenize(token.slice(1)));
            return token[0];
        }
        if (token && /^(?:[a-zA-Z]|pi|delta)$/.test(token)) return take();
        throw new Error('Il manque un argument dans la fraction ou la racine.');
    }

    function atom() {
        const token = take();
        switch (token) {
            case '\\frac': {
                const numerator = argument();
                const denominator = argument();
                return '((' + numerator + ')/(' + denominator + '))';
            }
            case '\\sqrt':
                return 'sqrt(' + argument() + ')';
            case '(':
                return '(' + group(')') + ')';
            case '[':
                return '(' + group(']') + ')';
            case '{':
                return '(' + group('}') + ')';
        }
        if (token === undefined || !/^[a-zA-Z0-9.]/.test(token)) {
            throw new Error('Il manque une expression dans une des cases.');
        }
        if ((token === 'u' || token === 'delta') && peek() === '[') {
            take();
            return token + '[' + group(']') + ']';
        }
        if (['sin', 'cos', 'tan', 'exp', 'log'].includes(token)) {
            if (peek() !== '(') throw new Error('Mets l’argument de ' + token + ' entre parenthèses.');
            take();
            return token + '(' + group(')') + ')';
        }
        return token;
    }

    function power() {
        const base = atom();
        if (peek() !== '^') return base;
        take();
        const exponent = peek() === '{' ? argument() : signedPower();
        return base + '^(' + exponent + ')';
    }

    function signedPower() {
        if (peek() === '+' || peek() === '-') return take() + signedPower();
        return power();
    }

    function product() {
        let result = signedPower();
        while (peek() === '*' || peek() === '/' || startsAtom(peek())) {
            const operator = peek() === '*' || peek() === '/' ? take() : '*';
            result += operator + signedPower();
        }
        return result;
    }

    function expression() {
        let result = product();
        while (peek() === '+' || peek() === '-') result += take() + product();
        return result;
    }

    const result = expression();
    if (pos !== tokens.length) throw new Error('Vérifie les parenthèses et les opérations.');
    return result;
}

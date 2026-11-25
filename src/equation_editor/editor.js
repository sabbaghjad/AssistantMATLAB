'use strict';

function setup(htmlComponent) {
    const field = document.getElementById('formula');
    const status = document.getElementById('status');
    const button = (id) => document.getElementById(id);

    button('cancel').disabled = false;
    button('cancel').addEventListener('click', () => {
        htmlComponent.Data = { action: 'cancel' };
    });

    if (!customElements.get('math-field')) {
        status.textContent = 'MathLive n’a pas chargé. Tu peux fermer cette fenêtre et utiliser la saisie habituelle.';
        return;
    }
    const mathfield = customElements.get('math-field');
    mathfield.locale = 'fr';
    mathfield.soundsDirectory = null;

    const templates = {
        fraction: '\\frac{#@}{#?}',
        power: '#@^{#?}',
        group: '\\left(#@\\right)',
        root: '\\sqrt{#@}'
    };
    for (const [id, latex] of Object.entries(templates)) {
        button(id).addEventListener('click', () => {
            field.focus();
            field.executeCommand(['insert', latex]);
        });
    }

    button('insert').addEventListener('click', () => {
        try {
            if (field.errors.length) throw new Error('Vérifie l’expression avant de l’insérer.');
            const expression = mathLiveToMatlab(field.value);
            htmlComponent.Data = { action: 'insert', expression };
        } catch (error) {
            status.textContent = error.message;
        }
    });

    field.addEventListener('input', () => { status.textContent = ''; });
    for (const id of [...Object.keys(templates), 'insert']) button(id).disabled = false;
    field.focus();
}

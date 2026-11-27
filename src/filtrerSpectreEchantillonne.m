function [filtered,steps,comment]=filtrerSpectreEchantillonne(raw,parameters)
% Passe-bas idéal appliqué aux répliques d'un triangle centré.
filtered=raw;
steps={};
comment='';
tokens=regexp(raw,'^repliques(?:Spectre)?\((.*),([^,]+)\)\*(.+)$','tokens','once');
if isempty(tokens)
    if startsWith(raw,'repliques')
        error('Multiplie le spectre copié par le filtre, par exemple *rect(omega,omegae).');
    end
    return
end

w=sym('omega','real');
base=regexp(tokens{1},'^(?<prefix>.*)trian(?:gle)?\(omega,(?<width>.+)\)$','names','once');
filter=regexprep(tokens{3},'^\((.*)\)$','$1');
pass=regexp(filter,'^(?<prefix>.*)rect(?:angle)?\(omega,(?<width>.+)\)$','names','once');
if isempty(base) || isempty(pass)
    error('La restitution prise en charge utilise les répliques d’un triangle centré et un filtre rectangulaire centré.');
end
amplitude=sym(1); gain=sym(1);
if ~isempty(base.prefix), amplitude=readGain(base.prefix,w,parameters); end
if ~isempty(pass.prefix), gain=readGain(pass.prefix,w,parameters); end
width=expressionSpectrale(base.width,w,parameters);
cutoff=expressionSpectrale(pass.width,w,parameters);
if has([amplitude gain width cutoff],w)
    error('Les amplitudes et les largeurs doivent être indépendantes de omega.');
end
rate=expressionSpectrale(tokens{2},w,parameters);
if ismember(char(rate),{'we','omegae'}) || isequal(simplify(rate-2*sym(pi)/sym('Te')),sym(0))
    if any(has(cutoff,[sym('we') sym('omegae')]))
        error('Indique une pulsation d’échantillonnage, par exemple remplace we par 4*omega0 dans la copie.');
    end
    rate=cutoff;
end
cutoff=subs(cutoff,[sym('we') sym('omegae')],[rate rate]);
if has(rate,w) || isAlways(rate<=0,'Unknown','false') || ...
        isAlways(width<=0,'Unknown','false') || ~isAlways(simplify(cutoff-rate)==0)
    error('Pour cette restitution, la largeur du passe-bas doit être égale à la pulsation d’échantillonnage positive.');
end

ratio=simplify(width/rate);
coefficient=simplify(rate*amplitude*gain/(2*sym(pi)));
if isAlways(ratio<=1,'Unknown','false')
    shape='trian';
    shapeLatex='\Lambda';
    resultWidth=width;
    comment='Le filtre isole la réplique centrale. Pour le filtre de gain 1 du TP, le signal est restitué à un facteur 1/T_e près.';
elseif isempty(symvar(ratio)) && isAlways(ratio>=2,'Unknown','false') && ...
        isAlways(mod(ratio,2)==0,'Unknown','false')
    shape='rect';
    shapeLatex='\Pi';
    resultWidth=rate;
    coefficient=simplify(coefficient*ratio/2);
    comment='Les répliques se recouvrent. Leur somme dans la bande du filtre est constante et le signal restitué diffère du signal original.';
else
    error('Cette combinaison donne un spectre filtré par morceaux que l’inverse ne reconnaît pas encore.');
end

filtered=[char(coefficient) '*' shape '(omega,' char(resultWidth) ')'];
steps=etapeCalcul('Convolution',{paireFourier('Convolution')}, ...
    {['\omega_e=' latexCalcul(rate) ',\quad T_e=\frac{2\pi}{\omega_e}']}, ...
    {'X_r(\omega)=X_e(\omega)H(\omega)', ...
     ['H(\omega)=' latexCalcul(gain) '\Pi_{' latexCalcul(cutoff) '}(\omega)'], ...
     ['X_r(\omega)=' latexCalcul(coefficient) '\,' shapeLatex '_{' latexCalcul(resultWidth) '}(\omega)']});
end

function value=readGain(prefix,w,parameters)
if ~endsWith(prefix,'*'), error('Insère * avant le triangle ou le filtre.'); end
value=expressionSpectrale(prefix(1:end-1),w,parameters);
end

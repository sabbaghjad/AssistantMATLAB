function [filtered,steps,comment]=filtrerSpectreEchantillonne(raw,parameters)
% Passe-bas idéal appliqué aux répliques d'un triangle centré.
filtered=raw;
steps={};
comment='';
if ~contains(raw,'repliques'), return; end
raw=sansParentheses(raw);
if startsWith(raw,'+'), raw=raw(2:end); end
if startsWith(raw,'-'), raw=['-1*' raw(2:end)]; end
factors=facteursProduit(raw);
replica={}; pass=[]; gains={};
for k=1:numel(factors)
    factor=factors{k};
    token=regexp(factor,'^repliques(?:Spectre)?\((.*),([^,]+)\)$','tokens','once');
    window=regexp(factor,'^rect(?:angle)?\(omega,(?<width>.+)\)$','names','once');
    if ~isempty(token)
        assert(isempty(replica),'Utiliser un seul spectre échantillonné dans chaque produit.');
        replica=token;
    elseif ~isempty(window)
        assert(isempty(pass),'Utiliser une seule fenêtre rectangulaire dans chaque produit.');
        pass=window;
    else
        gains{end+1}=factor;
    end
end
assert(~isempty(replica) && ~isempty(pass), ...
    'Multiplier le spectre copié par un filtre, par exemple *rect(omega,omegae).');

w=sym('omega','real');
base=regexp(replica{1},'^(?<prefix>.*)trian(?:gle)?\(omega,(?<width>.+)\)$','names','once');
if isempty(base)
    error('La restitution prise en charge utilise les répliques d’un triangle centré et un filtre rectangulaire centré.');
end
amplitude=sym(1); gain=sym(1);
if ~isempty(base.prefix), amplitude=readGain(base.prefix,w,parameters); end
for k=1:numel(gains)
    gain=gain*expressionSpectrale(gains{k},w,parameters);
end
width=expressionSpectrale(base.width,w,parameters);
cutoff=expressionSpectrale(pass.width,w,parameters);
if has([amplitude gain width cutoff],w)
    error('Les amplitudes et les largeurs doivent être indépendantes de omega.');
end
rate=expressionSpectrale(replica{2},w,parameters);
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

function factors=facteursProduit(expression)
expression=sansParentheses(expression);
depth=cumsum((expression=='(')-(expression==')'));
signs=find(depth==0 & ismember(expression,'+-'));
signs=signs(signs>1);
if any(~ismember(expression(signs-1),'*/^+-'))
    factors={expression};
    return
end
edges=[0 find(depth==0 & expression=='*') numel(expression)+1];
if numel(edges)==2
    factors={expression};
    return
end
factors={};
for k=1:numel(edges)-1
    factors=[factors facteursProduit(expression(edges(k)+1:edges(k+1)-1))]; %#ok<AGROW>
end
end

function value=sansParentheses(value)
while startsWith(value,'(') && endsWith(value,')')
    depth=cumsum((value=='(')-(value==')'));
    if find(depth==0,1)~=numel(value), return; end
    value=value(2:end-1);
end
end

function value=readGain(prefix,w,parameters)
if ~endsWith(prefix,'*'), error('Insère * avant le triangle ou le filtre.'); end
value=expressionSpectrale(prefix(1:end-1),w,parameters);
end

function S=equationDifferentielleLaplace(input)
% Résoudre P(D)y=f(t) sur t >= 0 avec des données à 0+.
[raw,info]=optionsEnonce(input);
assert(isempty(info.support) && isempty(info.low) && isempty(info.high), ...
    'La résolution unilatérale utilise les conditions à 0+, sans option de support ni de RdC.');
parameterOptions='';
for j=1:numel(info.parameters)
    kv=regexp(info.parameters{j},'^\s*([A-Za-z]\w*)\s*=\s*(.+)$','tokens','once');
    assert(~isempty(kv) && ~ismember(kv{1},{'y','t','s'}),'Paramètre invalide.');
    parameterOptions=[parameterOptions '; param=' info.parameters{j}]; %#ok<AGROW>
end
conditionOptions='';
if ~isempty(info.conditions), conditionOptions=['; condition=' strjoin(info.conditions,'; condition=')]; end

parts=regexp(raw,';','split');
sides=regexp(parts{1},'=','split');
assert(numel(sides)==2,'Saisir une équation avec un signe égal.');
equation=['(' sides{1} ')-(' sides{2} ')'];
equation=substituerParametres(equation,info.parameters);
[starts,stops,prime]=regexp(equation,"(?<!\w)(y'*)\s*\(\s*t\s*\)",'start','end','tokens');
assert(~isempty(prime),'Écrire y(t) et ses dérivées avec des apostrophes, par exemple y''(t) pour la dérivée première.');
orders=cellfun(@(c)numel(c{1})-1,prime);
symbols=sym('odeY',[1 max(orders)+1]);
for j=numel(starts):-1:1
    equation=[equation(1:starts(j)-1) char(symbols(orders(j)+1)) equation(stops(j)+1:end)];
end
equation=regexprep(equation,'(?<!\w)u\s*\(','heaviside(');
equation=regexprep(equation,'(?<!\w)(?:delta|δ)\s*\(','dirac(');
E=expressionRationnelleZ(equation);
assert(isscalar(E),'Saisir une équation scalaire.');
[coeff,f]=equationsToMatrix(E==0,symbols);
t=sym('t'); s=sym('s');
assert(~any(has(coeff,t),'all') && ~any(has([coeff f],s),'all'), ...
    'Saisir une équation linéaire à coefficients constants en t.');
assert(isempty(findSymType(f,'dirac')), ...
    'Le second membre doit être un signal ordinaire pour employer les conditions à 0+.');
nonzero=find(~isAlways(coeff==0,'Unknown','false'),1,'last');
assert(~isempty(nonzero) && nonzero>=2,'L’équation doit contenir une dérivée de y(t).');
coeff=coeff(1:nonzero);
order=nonzero-1;

values=sym(zeros(1,order)); supplied=false(1,order);
rowsCI={};
for j=2:numel(parts)
    data=regexp(strtrim(parts{j}),"^(y'*)\s*\(\s*0\s*(?:\^?\+)?\s*\)\s*=\s*(.+)$",'tokens','once');
    assert(~isempty(data),'Saisir les conditions comme y(0)=1 ou y''(0)=1.');
    k=numel(data{1});
    assert(k<=order && ~supplied(k),'Condition initiale répétée ou d’ordre incompatible.');
    value=expressionRationnelleZ(substituerParametres(data{2},info.parameters));
    assert(isscalar(value) && ~has(value,t) && ~has(value,s),'Chaque condition initiale doit être constante.');
    values(k)=value;
    supplied(k)=true;
end
assert(all(supplied),'Indiquer les valeurs à 0+ de y et de ses dérivées jusqu’à l’ordre %d.',order-1);
for k=1:order
    rowsCI{end+1}=[deriveeLatex(k-1) '(0^+)=' latexCalcul(values(k))]; %#ok<AGROW>
end

laplaceOptions=[parameterOptions conditionOptions];
forcing=transformeeLaplace(['x(t)=(' char(f) ')*u(t)' laplaceOptions],'Directe');
F=forcing.X;
P=sum(coeff.*s.^(0:order));
initial=sym(0);
rows=etapeCalcul('Conditions initiales à droite',{},rowsCI,{});
rows=[rows etapeCalcul('Transformée unilatérale du second membre',{}, ...
    {['f(t)=' latexCalcul(f)]},{['F(s)=' latexCalcul(F)]})];
for k=1:order
    if isAlways(coeff(k+1)==0,'Unknown','false'), continue; end
    powers=s.^(k-1:-1:0);
    correction=sum(values(1:k).*powers);
    initial=initial+coeff(k+1)*correction;
    refs=cell(1,k);
    for j=1:k
        refs{j}=[puissanceS(k-j) deriveeLatex(j-1) '(0^+)'];
    end
    lhs=['\mathcal{L}_{+}\left\{' deriveeLatex(k) '(t)\right\}'];
    general=[lhs '=' puissanceS(k) 'Y(s)-\left(' strjoin(refs,'+') '\right)'];
    applied=[lhs '=' puissanceS(k) 'Y(s)-\left(' latexCalcul(correction) '\right)'];
    rows=[rows etapeCalcul('Dérivation unilatérale',{general},{},{applied})]; %#ok<AGROW>
end
Y=simplifyFraction((F+initial)/P);
range=info.plotRange;
if isempty(range), range='0,10'; end
inverseInput=['Y(s)=' char(Y) '; support=causal; intervalle=' range laplaceOptions];
[S,modes]=transformeeLaplace(inverseInput,'Inverse');
assert(S.range(1)>=0,'Donner un intervalle de tracé à partir de t=0.');
rows=[rows etapeCalcul('Isolement de Y(s)',{'P(s)Y(s)=F(s)+C(s)'}, ...
    {['P(s)=' latexCalcul(P)],['C(s)=' latexCalcul(initial)]}, {})];
% Le graphique commence à 0+ et utilise la limite à droite de la solution.
y=subs(S.branches.expression,heaviside(t),sym(1));
S.branches.expression=y;
[regime,details]=regimes(modes{1},t);
S.answers=[{['y(t)=' latexCalcul(y) ',\quad t\geq 0']} regime];
S.rows=[rows S.rows(1:end-2) details];
end

function raw=substituerParametres(raw,parameters)
for j=1:numel(parameters)
    kv=regexp(parameters{j},'^\s*([A-Za-z]\w*)\s*=\s*(.+)$','tokens','once');
    raw=regexprep(raw,['\<' kv{1} '\>'],['(' kv{2} ')']);
end
end

function name=deriveeLatex(k)
name='y';
if k>0, name=['y^{(' num2str(k) ')}']; end
end

function power=puissanceS(k)
power='';
if k==1, power='s'; elseif k>1, power=['s^{' num2str(k) '}']; end
end

function [answers,rows]=regimes(modes,t)
transient=sym(0); permanent=sym(0);
growth=false; unknown=false; oscillation=false;
for m=modes
    term=subs(m.expression,heaviside(t),sym(1));
    rate=real(m.pole);
    if isAlways(rate<0,'Unknown','false')
        transient=transient+term;
    elseif isAlways(rate==0,'Unknown','false') && m.order==1
        permanent=permanent+term;
        oscillation=oscillation || ~isAlways(m.pole==0,'Unknown','false');
    elseif isAlways(rate>0,'Unknown','false') || isAlways(rate==0,'Unknown','false')
        growth=true;
    else
        unknown=true;
    end
end
answers={};
if unknown
    explanation='Le signe de la partie réelle de certains pôles dépend des paramètres.';
elseif growth
    answers={['y_{\mathrm{tr}}(t)=' latexCalcul(transient)]};
    explanation='La solution contient un terme croissant. Le régime permanent borné est absent.';
else
    answers={['y_{\mathrm{tr}}(t)=' latexCalcul(transient)], ...
        ['y_{\mathrm{perm}}(t)=' latexCalcul(permanent)]};
    explanation='Les modes dont les pôles ont une partie réelle négative s’éteignent. Les modes bornés sur l’axe imaginaire persistent.';
    if ~oscillation
        answers{end+1}=['\lim_{t\to\infty}y(t)=' latexCalcul(permanent)];
    end
end
rows=etapeCalcul('Régimes transitoire et permanent',{}, {},answers);
rows=[rows(1) {{'text',explanation}} rows(2:end)];
if unknown
    answers={'\mathrm{R\acute{e}gimes\ conditionnels\ aux\ param\grave{e}tres}'};
elseif growth
    answers{end+1}='\mathrm{R\acute{e}gime\ permanent\ born\acute{e}\ absent}';
end
end

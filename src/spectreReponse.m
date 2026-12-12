function S=spectreReponse(raw,info,w,draw)
% Propager séparément les courbes spectrales et les poids des Dirac.
tokens=strtrim(strsplit(raw,';'));
assert(numel(tokens)<=2,'Saisir H(omega) ou une EDO, avec une entrée X(omega) ou x(t) facultative.');
restore=appliquerConditions(info,w);
system=regexp(tokens{1},'^H\((omega|w|s)\)\s*=\s*(.+)$','tokens','once');
if isempty(system)
    [H,rows]=systemeDepuisEquation(tokens{1},info,w);
elseif strcmp(system{1},'s')
    s=sym('s');
    transfer=expressionSpectrale(system{2},s,info.parameters,'s');
    H=simplifyFraction(subs(transfer,s,sym(1i)*w));
    rows=etapeCalcul('Évaluation sur l’axe fréquentiel',{'s=j\omega'}, ...
        {['H(s)=' latexCalcul(transfer)]},{['H(\omega)=' latexCalcul(H)]});
else
    H=expressionSpectrale(system{2},w,info.parameters);
    rows={{'title','Réponse fréquentielle donnée'},{'eq',['H(\omega)=' latexCalcul(H)]}};
end
assert(isscalar(H) && isempty(findSymType(H,'dirac')), ...
    'Le filtre doit être une réponse fréquentielle ordinaire.');
if numel(tokens)==1
    formula=['H(\omega)=' latexCalcul(H)];
    S=struct('rows',{rows},'answers',{{formula}},'copy',['H(omega)=' char(H)], ...
        'plots',{{}},'response',H,'transfer',H,'input',sym([]),'lines',[],'status',1);
    if draw
        try
            S.plots={spectre(grille(info,20),w,H,[],'Système |H|',info.plotValues)};
        catch err
            S.rows{end+1}={'text',['Graphiques : ' err.message]};
        end
    end
    return
end
entry=regexp(tokens{2},'^(X\((?:omega|w)\)|x\(t\))\s*=\s*(.+)$','tokens','once');
assert(~isempty(entry),'Identifier l’entrée par X(omega)= ou x(t)=.');
if startsWith(entry{1},'X')
    X=expressionSpectrale(entry{2},w,info.parameters);
    rows{end+1}={'title','Spectre d’entrée donné'};
else
    [X,steps]=transformerEntree(entry{2},w,info.parameters);
    rows=[rows steps];
end
assert(isscalar(X),'Indiquer un signal scalaire.');
textX=['X(\omega)=' latexCalcul(X)];
rows{end+1}={'eq',textX};
[ordinary,lines]=decomposerRaies(X,w);
Yordinary=simplifyFraction(H*ordinary);
Y=Yordinary;
outputLines=lines;
for k=1:size(lines,1)
    hAt=subs(H,w,lines(k,1));
    assert(~any(has(hAt,[sym(inf) -sym(inf) sym(nan)])) && ...
        ~isAlways(abs(hAt)==inf,'Unknown','false'),'Le filtre est singulier à une fréquence de raie.');
    outputLines(k,2)=simplify(lines(k,2)*hAt);
    Y=Y+outputLines(k,2)*dirac(w-lines(k,1));
end
formula=['Y(\omega)=' latexCalcul(Y)];
rows=[rows etapeCalcul('Sortie du système LTI', ...
    {'Y(\omega)=H(\omega)X(\omega)'},{},{formula})];
if ~isempty(lines)
    rows=[rows etapeCalcul('Filtrage des raies', ...
        {'A\delta(\omega-\omega_k)H(\omega)=A H(\omega_k)\delta(\omega-\omega_k)'},{},{})];
    for k=1:size(lines,1)
        rows{end+1}={'eq',['\omega_k=' latexCalcul(lines(k,1)) ...
            ',\quad A_k=' latexCalcul(lines(k,2)) ',\quad A_k^{(y)}=' latexCalcul(outputLines(k,2))]};
    end
end
S=struct('rows',{rows},'answers',{{formula}},'copy',['Y(omega)=' char(Y)], ...
    'plots',{{}},'response',Y,'transfer',H,'input',X,'lines',outputLines,'status',1);
if draw
    try
        extent=20;
        if isempty(info.plotRange) && ~isempty(lines) && isempty(symvar(lines(:,1)))
            extent=max([20;1.2*abs(double(lines(:,1)))]);
        end
        grid=grille(info,extent);
        S.plots={spectre(grid,w,ordinary,lines,'Entrée |X|',info.plotValues), ...
            spectre(grid,w,H,[],'Système |H|',info.plotValues), ...
            spectre(grid,w,Yordinary,outputLines,'Sortie |Y|',info.plotValues)};
    catch err
        S.rows{end+1}={'text',['Graphiques : ' err.message]};
    end
end
end

function grid=grille(info,extent)
limits=[-extent extent];
if ~isempty(info.plotRange)
    limits=str2double(strsplit(info.plotRange,','));
    assert(numel(limits)==2 && all(isfinite(limits)) && limits(1)<limits(2), ...
        'Indiquer un intervalle de tracé croissant.');
end
grid=linspace(limits(1),limits(2),1600);
end

function restore=appliquerConditions(info,w)
restore=[];
if isempty(info.conditions), return; end
conditions=sym([]);
for k=1:numel(info.conditions)
    assert(~isempty(regexp(info.conditions{k},'<=|>=|==|~=|<|>','once')), ...
        'Saisir une relation sur les paramètres, par exemple a>0.');
    condition=expressionSpectrale(info.conditions{k},w,info.parameters);
    assert(isscalar(condition) && ~any(has(condition,[w sym('t') sym('s')])), ...
        'Les conditions doivent porter sur les paramètres.');
    conditions(end+1)=condition;
end
v=symvar(conditions);
old=assumptions(v);
restore=onCleanup(@() restaurer(v,old));
for condition=conditions
    assert(~isAlways(~condition,'Unknown','false'),'Conditions sur les paramètres incompatibles.');
    if ~isempty(symvar(condition)), assumeAlso(condition); end
end
end

function restaurer(v,old)
for parameter=v, assume(parameter,'clear'); end
if ~isempty(old), assumeAlso(old); end
end

function [H,rows]=systemeDepuisEquation(text,info,w)
s=sym('s'); t=sym('t'); xs=sym('entreeLTI'); ys=sym('sortieLTI');
[first,last,tokens]=regexp(text,'\<diff\s*\(\s*([xy])\s*\(\s*t\s*\)\s*,\s*t\s*(?:,\s*\d+\s*)?\)','start','end','tokens');
for k=numel(first):-1:1
    argument=regexp(text(first(k):last(k)),',\s*(\d+)\s*\)$','tokens','once');
    order=1;
    if ~isempty(argument), order=str2double(argument{1}); end
    text=[text(1:first(k)-1) tokens{k}{1} repmat(char(39),1,order) '(t)' text(last(k)+1:end)];
end
sides=strsplit(text,'=');
assert(numel(sides)==2,'Indiquer H(omega)=… ou une EDO LTI écrite avec x(t) et y(t).');
expr=['(' sides{1} ')-(' sides{2} ')'];
[first,last,symbols]=regexp(expr,"(?<!\w)([xy])('*)\s*\(\s*t\s*\)",'start','end','tokens');
assert(~isempty(first),'Indiquer x(t) et y(t) ou leurs dérivées dans l’EDO.');
for k=numel(first):-1:1
    variable='entreeLTI';
    if strcmp(symbols{k}{1},'y'), variable='sortieLTI'; end
    order=count(expr(first(k):last(k)),"'");
    term=sprintf('(s^%d*%s)',order,variable);
    expr=[expr(1:first(k)-1) term expr(last(k)+1:end)];
end
E=expressionSpectrale(expr,s,info.parameters,'s');
[A,B]=equationsToMatrix(E==0,[ys xs]);
assert(isscalar(B) && isAlways(B==0,'Unknown','false') && ~any(has(A,t),'all') && ...
    ~isequal(A(1),sym(0)),'Utiliser une EDO homogène en x et y, linéaire et à coefficients constants.');
% Les coefficients de l'opérateur doivent être polynomiaux en s.
assert(all(isfinite(double(polynomialDegree(A,s)))),'Coefficients d’EDO invalides.');
frequencyCoefficients=subs(A,s,sym(1i)*w);
H=simplifyFraction(-frequencyCoefficients(2)/frequencyCoefficients(1));
rows=etapeCalcul('De l’EDO à la réponse fréquentielle', ...
    {'\mathcal{F}\{y^{(k)}(t)\}=(j\omega)^kY(\omega)'}, ...
    {[latexCalcul(frequencyCoefficients(1)) 'Y(\omega)=' latexCalcul(-frequencyCoefficients(2)) 'X(\omega)']}, ...
    {['H(\omega)=Y(\omega)/X(\omega)=' latexCalcul(H)]});
end

function [X,rows]=transformerEntree(text,w,parameters)
text=regexprep(text,'^\s*(sinc\([^()]+\))\s*/\s*(pi|\d+)\s*$','1/$2*$1');
if ~isempty(regexpi(text,'\<(?:rect|trian|sinc)\s*\(','once'))
    sol=fourierFenetres(text,parameters,false);
    X=spectreFenetres(sol);
    pieces=arrayfun(@(term) latexFenetre(struct('terms',term)),sol.terms,'UniformOutput',false);
    rows=demarcheFormes(sol.terms,pieces,'X');
    return
end
if ~isempty(regexpi(text,'\<(?:exp|delta|dirac)\s*\(','once'))
    [~,X,rows]=fourierProprietes(text,parameters);
    return
end
t=sym('t','real');
x=expressionSpectrale(text,t,parameters,'t');
assert(isscalar(x),'Indiquer un signal temporel scalaire.');
% Les conventions symboliques MATLAB utilisent la même pulsation et le même signe.
X=fourier(x,t,w);
assert(isempty(findSymType(X,'int')) && ~contains(char(X),'fourier('), ...
    'Transformée de l’entrée non obtenue. Fournir directement X(omega).');
rows=etapeCalcul('Transformée de l’entrée',{'X(\omega)=\mathcal{F}\{x(t)\}'}, ...
    {['x(t)=' latexCalcul(x)]},{});
end

function [ordinary,lines]=decomposerRaies(X,w)
atoms=findSymType(X,'dirac');
ordinary=X; lines=sym(zeros(0,2));
if isempty(atoms), return; end
atoms=unique(atoms);
ordinary=subs(X,atoms,sym(zeros(size(atoms))));
test=sym('poidsDiracInterne');
coefficients=sym(zeros(1,numel(atoms)));
for k=1:numel(atoms)
    args=children(atoms(k));
    assert(numel(args)==1,'Les dérivées de Dirac ne sont pas prises en charge par ce filtrage.');
    arg=args{1}; slope=diff(arg,w);
    assert(~has(slope,w) && isAlways(slope~=0,'Unknown','false') && ...
        isAlways(imag(slope)==0,'Unknown','false'),'L’argument du Dirac doit être affine réel.');
    f0=-subs(arg,w,0)/slope;
    assert(isAlways(imag(f0)==0,'Unknown','false'),'La fréquence d’une raie doit être réelle.');
    replacements=sym(zeros(size(atoms))); replacements(k)=test;
    isolated=subs(X,atoms,replacements)-ordinary;
    weight=diff(isolated,test);
    assert(~has(weight,test) && isAlways(expand(isolated-test*weight)==0,'Unknown','false'), ...
        'Chaque Dirac doit apparaître au premier degré.');
    coefficients(k)=weight;
    weight=simplify(subs(weight,w,f0)/abs(slope));
    idx=find(isAlways(lines(:,1)==f0,'Unknown','false'),1);
    if isempty(idx), lines(end+1,:)=[f0 weight]; else, lines(idx,2)=lines(idx,2)+weight; end
end
placeholder=sym('diracTemp',[1 numel(atoms)]);
weighted=subs(X,atoms,reshape(placeholder,size(atoms)))-ordinary;
assert(isAlways(expand(weighted-sum(placeholder.*coefficients))==0,'Unknown','false'), ...
    'Les produits de Dirac ne sont pas pris en charge.');
lines=lines(~isAlways(lines(:,2)==0,'Unknown','false'),:);
end

function P=spectre(grid,w,F,lines,name,parameters)
F=expressionSpectrale(char(F),w,parameters);
assert(isempty(setdiff(symvar(F),w)),'Donner les paramètres du tracé avec trace=.');
fun=matlabFunction(F,'Vars',w);
values=abs(fun(grid)+zeros(size(grid)));
values(~isfinite(values))=NaN;
if ~isempty(lines)
    for k=1:numel(parameters)
        pair=strsplit(parameters{k},'=');
        expressionSpectrale('0',w,parameters(k));
        lines=subs(lines,sym(strtrim(pair{1})),expressionRationnelleZ(strtrim(pair{2})));
    end
    lines=[double(lines(:,1)) abs(double(lines(:,2)))];
end
P=struct('x',grid,'y',values,'title',name,'xlabel','ω (rad/s)','ylabel','Module', ...
    'log',false,'extra',[],'lines',lines);
end

function [S,modes]=transformeeLaplace(input,operation)
% Transformées et résolution de systèmes continus.
modes={};
if strcmp(operation,'Équation différentielle')
    S=equationDifferentielleLaplace(input);
    return
end
direct=strcmp(operation,'Directe');
step=strcmp(operation,'Réponse à l’échelon');
response=step || strcmp(operation,'Réponse à une entrée');
inverse=strcmp(operation,'Inverse') || response;
assert(direct || inverse,'Opération de Laplace inconnue.');
if response
    tokens=regexp(char(input),';','split');
    stableToken=strcmpi(strtrim(tokens),'stable');
    unstableToken=strcmpi(strtrim(tokens),'instable');
    systemStable=any(stableToken);
    systemUnstable=any(unstableToken);
    assert(~(systemStable && systemUnstable),'Choisir stable ou instable pour H(s), une seule indication à la fois.');
    inputOptions=regexprep(strtrim(tokens),'^(rocMin|rocMax|support)X(?=\s*=)','$1');
    forInput=~strcmp(strtrim(tokens),inputOptions);
    input=strjoin(tokens(~(stableToken | unstableToken | forInput)),';');
    [~,inputInfo]=optionsEnonce(strjoin([{'X(s)'} inputOptions(forInput)],';'));
end
[raw,info]=optionsEnonce(input);
support=lower(regexprep(info.support,'\s+',''));
switch support
    case {'t>=0','t≥0','causale'}, support='causal';
    case {'t<=0','t≤0','anticausale'}, support='anticausal';
end
info.support=support;
t=sym('t'); s=sym('s');
domainAssumptions=assumptions([t s]);
domainRestore=onCleanup(@() restaurer([t s],domainAssumptions));
assume(s,'clear'); assume(t,'real');
raw=strtrim(raw);
assert(~isempty(raw),'Saisir une expression de Laplace.');
name='X'; timeName='x';
if response
    [raw,inputFrequency]=saisieReponse(raw,step);
    assert(inputFrequency || (isempty(inputInfo.low) && isempty(inputInfo.high) && isempty(inputInfo.support)), ...
        'Les options rocMinX, rocMaxX et supportX s’appliquent à une entrée X(s).');
    name='Y'; timeName='y';
end
prefix=regexp(raw,'^([xyhXYH])\s*\(\s*[ts]\s*\)\s*=\s*','tokens','once');
if ~isempty(prefix)
    name=upper(prefix{1}); timeName=lower(prefix{1});
    raw=regexprep(raw,'^[xyhXYH]\s*\(\s*[ts]\s*\)\s*=\s*','');
end
for j=1:numel(info.parameters)
    kv=regexp(info.parameters{j},'^\s*([A-Za-z]\w*)\s*=\s*(.+)$','tokens','once');
    assert(~isempty(kv) && ~ismember(kv{1},{'s','t'}),'Paramètre de Laplace invalide.');
    pattern=['\<' kv{1} '\>']; value=['(' kv{2} ')'];
    raw=regexprep(raw,pattern,value);
    info.low=regexprep(info.low,pattern,value); info.high=regexprep(info.high,pattern,value);
    if response
        inputInfo.low=regexprep(inputInfo.low,pattern,value);
        inputInfo.high=regexprep(inputInfo.high,pattern,value);
    end
    info.conditions=cellfun(@(c) regexprep(c,pattern,value),info.conditions,'UniformOutput',false);
end
raw=strrep(strrep(raw,'−','-'),'ω','omega');
raw=regexprep(raw,'(?<!\w)(?:u|echelon)\s*\(','heaviside(');
raw=regexprep(raw,'(?<!\w)(?:delta|δ)\s*\(','dirac(');
convolution=direct && contains(raw,'@');
if convolution
    operands=operandesConvolution(raw);
    E=sym(zeros(1,numel(operands)));
    for k=1:numel(operands)
        signal=expressionRationnelleZ(operands{k});
        assert(isscalar(signal),'Saisir un signal scalaire de chaque côté de @.');
        E(k)=signal;
    end
else
    E=expressionRationnelleZ(raw);
end
conditions=sym([]);
conditionOptions='';
if ~isempty(info.conditions), conditionOptions=['; condition=' strjoin(info.conditions,'; condition=')]; end
specified=bornesSaisies(info);
inputBounds=sym([]);
if response, inputBounds=bornesSaisies(inputInfo); end
for j=1:numel(info.conditions)
    assert(~isempty(regexp(info.conditions{j},'(?:<=|>=|==|~=|<|>)','once')), ...
        'Saisir une relation, par exemple condition=a>0.');
    c=expressionRationnelleZ(info.conditions{j});
    assert(isscalar(c),'Saisir une relation scalaire par condition.');
    conditions(end+1)=c;
end
variables=symvar([reshape(E,1,[]) specified inputBounds conditions]);
variables=variables(~ismember(variables,[t s]));
original=assumptions(variables);
if ~isempty(variables)
    restore=onCleanup(@() restaurer(variables,original));
    for variable=variables
        assumeAlso(variable,'real');
    end
end
assert(~any(has(conditions,t),'all') && ~any(has(conditions,s),'all'), ...
    'Les conditions portent sur les paramètres du problème.');
for c=conditions
    assert(~vrai(~c),'Les conditions de l’énoncé sont incompatibles.');
    if ~isempty(symvar(c)), assumeAlso(c); end
end
S=struct('X',sym([]),'rows',{{}},'answers',{{}},'branches',[], ...
    'roots',[],'copy','','copies',{{}},'timeName',[timeName '(t)'],'range',[-6 10]);
if ~isempty(info.plotRange)
    range=str2double(split(info.plotRange,','));
    assert(numel(range)==2 && all(isfinite(range)) && range(1)<range(2),'Intervalle de tracé invalide.');
    S.range=range.';
end
if ~isempty(conditions)
    S.rows={{'title','Conditions de l’énoncé'}};
    for c=conditions
        S.rows{end+1}={'eq',latexCalcul(c)};
    end
end
side='';
if response
    assert(numel(E)==2 && ~has(E(1),t), 'Saisir une fonction de transfert H(s) en s.');
    if inputFrequency
        assert(~has(E(2),t),'Une entrée X(s) doit être écrite en s.');
    else
        assert(~has(E(2),s),'Utiliser X(s)= pour une entrée dans le domaine de Laplace.');
    end
    [X,xBounds,xRows]=entreeLaplace(E(2),s,t,inputFrequency,inputInfo,inputBounds);
    [S.X,candidates,details,R]=produitLaplace(E(1),X,xBounds,s,specified,info,systemStable,systemUnstable,xRows);
    S.rows=[S.rows details];
elseif convolution
    assert(~any(has(E,s),'all'),'Saisir les signaux de la convolution dans le domaine t.');
    [S.X,bounds,details,side]=convolutionLaplace(E,t,s,info.support,name);
    S.rows=[S.rows details];
    entire=isequal(bounds,[-sym(inf) sym(inf)]);
elseif direct
    assert(isscalar(E),'Saisir une expression scalaire.');
    assert(~has(E,s),'La transformée directe prend un signal en t.');
    S.rows{end+1}={'eq',formule(S.timeName,E)};
    [S.X,bounds,details,x,side]=directeLaplace(E,t,s,info.support);
    S.rows=[S.rows regrouperEtapesLaplace(details)];
    entire=isequal(bounds,[-sym(inf) sym(inf)]);
else
    assert(isscalar(E) && ~has(E,t),'Saisir une expression scalaire dans le domaine s.');
    S.X=simplifyFraction(simplify(E));
    entire=false;
end
freqName=[name '(s)'];
if ~response, R=racinesLaplace(S.X,s,entire); end
[N,D]=fractionReduite(S.X,s,R.rational);
if convolution
    if R.polesKnown
        extended=etendreRdCConvolution(bounds,real(R.poles),[-sym(inf) sym(inf)]);
        if ~all(isAlways(extended==bounds,'Unknown','false'))
            S.rows{end+1}={'text','Après simplification du produit, la RdC s’étend jusqu’aux pôles restants.'};
        end
        bounds=extended;
    end
    x=sym([]);
    if R.rational
        try
            x=inverseLaplace(N,D,s,t,R,bounds,name);
        catch
            S.rows{end+1}={'text','Le tracé temporel de la convolution est indisponible pour cette expression.'};
        end
    elseif isempty(side)
        side='indéterminée';
    end
end
frequency=formuleFraction(freqName,N,D);
S.rows{end+1}={'eq',frequency};
S.roots=R;
[rootAnswers,rootRows]=rapportRacines(R,S.X,s,N,D);
S.rows=[S.rows rootRows];
if direct
    candidates=bounds;
    if ~vrai(bounds(1)<bounds(2))
        S.rows{end+1}={'text','Cette région est non vide seulement si la borne gauche est strictement inférieure à la borne droite.'};
        S.rows{end+1}={'eq',[latex(bounds(1)) '<' latex(bounds(2))]};
    end
elseif ~response
    assert(R.rational,'L’inverse bilatérale prend en charge les fractions rationnelles en s.');
    candidates=regions(R.poles,specified,info);
end
if inverse
    if nargout>1
        [signals,inverseRows,algebra,modes]=inverseLaplace(N,D,s,t,R,candidates,name);
    else
        [signals,inverseRows,algebra]=inverseLaplace(N,D,s,t,R,candidates,name);
    end
    S.rows=[S.rows algebra];
else
    S.answers=[{frequency} rootAnswers];
end
for k=1:size(candidates,1)
    if inverse, x=signals(k); end
    [B,judgment]=decrireRegion(candidates(k,:),R,x,side);
    S.branches=[S.branches B];
    rd=['\mathrm{RdC}\quad ' B.displayLabel];
    if response
        rd=['\mathrm{RdC\ de}\ Y(s)\quad ' B.displayLabel];
        switch B.causality
            case 'causal', judgment={'\mathrm{Sortie\ causale}'};
            case 'anticausal', judgment={'\mathrm{Sortie\ anticausale}\quad(\mathrm{non\ causale})'};
            case 'bilatéral', judgment={'\mathrm{Sortie\ bilat\acute{e}rale}\quad(\mathrm{non\ causale})'};
            otherwise, judgment={'\mathrm{Support\ de\ la\ sortie\ ind\acute{e}termin\acute{e}}'};
        end
    end
    if inverse
        result=formule(S.timeName,x);
        S.rows=[S.rows etapeCalcul('Choix du support à partir de la RdC',{}, {},{rd})];
        S.rows=[S.rows regrouperEtapesLaplace(inverseRows{k}) {{'eq',result}}];
        S.answers{end+1}=result;
        if k==1, S.answers=[S.answers rootAnswers]; end
        S.copies{end+1}=[S.timeName '=' char(x) conditionOptions];
    else
        S.rows=[S.rows etapeCalcul('Région de convergence',{}, {},{rd})];
    end
    S.answers=[S.answers {rd} judgment];
    S.rows=[S.rows cellfun(@(v){'eq',v},judgment,'UniformOutput',false)];
end
if direct
    S.copies={[freqName '=' char(S.X) optionsROC(bounds) conditionOptions]};
end
S.copy=S.copies{1};
end

function [X,bounds,rows,side]=convolutionLaplace(signals,t,s,support,name)
factors=sym(ones(size(signals)));
regions=sym(zeros(numel(signals),2));
sides=cell(size(signals)); rows={};
for k=1:numel(signals)
    [factors(k),regions(k,:),steps,signal,sides{k}]=directeLaplace(signals(k),t,s,support);
    rows=[rows {{'eq',formule(sprintf('x_{%d}(t)',k),signal)}} regrouperEtapesLaplace(steps) ...
        {{'eq',formule(sprintf('X_{%d}(s)',k),factors(k))}}];
end
bounds=[max(regions(:,1)),min(regions(:,2))];
assert(vrai(bounds(1)<bounds(2)),'Préciser les conditions nécessaires à une RdC commune non vide pour la convolution.');
X=simplifyFraction(prod(factors));
product=strjoin(arrayfun(@(f) ['\left(' latexCalcul(f) '\right)'],factors,'UniformOutput',false),'');
rows=[rows etapeLaplace('convolution',{}, ...
    {[name '(s)=' product '=' latexCalcul(X)],['R_0=\bigcap_k R_k,\quad ' etiquetteRegion(bounds)]})];
side='';
if all(strcmp(sides,'causal')), side='causal'; end
if all(strcmp(sides,'anticausal')), side='anticausal'; end
end

function [raw,frequency]=saisieReponse(raw,step)
parts=regexp(raw,';','split');
assert(numel(parts)==1+~step,'Saisir H(s), puis x(t) ou X(s) après un point-virgule pour une entrée quelconque.');
H=regexprep(strtrim(parts{1}),'^H\s*\(\s*s\s*\)\s*=\s*','');
x='u(t)'; frequency=false;
if ~step
    x=strtrim(parts{2});
    frequency=~isempty(regexpi(x,'^x\s*\(\s*s\s*\)\s*=','once'));
    x=regexprep(x,'^x\s*\(\s*[ts]\s*\)\s*=\s*','','ignorecase');
end
assert(~isempty(H) && ~isempty(x),'Saisir H(s) et l’entrée x(t) ou X(s).');
raw=['[' H ', ' x ']'];
end

function bounds=bornesSaisies(info)
bounds=[-sym(inf) sym(inf)];
if ~isempty(info.low), bounds(1)=expressionRationnelleZ(info.low); end
if ~isempty(info.high), bounds(2)=expressionRationnelleZ(info.high); end
end

function [X,bounds,rows]=entreeLaplace(x,s,t,frequency,info,specified)
if frequency
    X=simplifyFraction(simplify(x));
    rootsX=racinesLaplace(X,s,false);
    assert(rootsX.rational,'Saisir une entrée X(s) rationnelle en s.');
    bounds=regions(rootsX.poles,specified,info);
    [N,D]=fractionReduite(X,s,true);
    rows={{'eq',formuleFraction('X(s)',N,D)}};
else
    [X,bounds,steps]=directeLaplace(x,t,s,'');
    assert(vrai(bounds(1)<bounds(2)), ...
        'Préciser les conditions pour que l’entrée possède une région de convergence non vide.');
    rows=[{{'eq',formule('x(t)',x)}} regrouperEtapesLaplace(steps) {{'eq',formule('X(s)',X)}}];
end
end

function [Y,bounds,rows,RY]=produitLaplace(H,X,xBounds,s,specified,info,stable,unstable,xRows)
H=simplifyFraction(simplify(H));
R=racinesLaplace(H,s,false);
assert(R.rational,'Saisir une fonction de transfert rationnelle en s.');
hBounds=regions(R.poles,specified,info);
includesAxis=hBounds(:,1)<0 & hBounds(:,2)>0;
if stable
    keep=isAlways(includesAxis,'Unknown','false');
    assert(~R.improper && any(keep), ...
        'Aucune RdC admissible de H(s) ne rend ce système stable BIBO.');
    hBounds=hBounds(keep,:);
elseif unstable && ~R.improper
    keep=isAlways(~includesAxis,'Unknown','false');
    assert(any(keep), ...
        'Aucune RdC admissible de H(s) ne donne une instabilité BIBO démontrable. Si les pôles sont symboliques, préciser leur signe avec condition=.');
    hBounds=hBounds(keep,:);
end
Y=simplifyFraction(H*X);
RY=racinesLaplace(Y,s,false);
assert(RY.rational,'Le produit H(s)X(s) doit être rationnel pour calculer sa transformée inverse.');
[N,D]=fractionReduite(H,s,true);
rows=[{{'eq',formuleFraction('H(s)',N,D)}} xRows];
if stable
    rows{end+1}={'text','Le système est donné stable. On retient la RdC de H(s) qui contient l’axe imaginaire.'};
elseif unstable && R.improper
    rows{end+1}={'text','H(s) est impropre. La réponse impulsionnelle contient une dérivée de Dirac et le système est instable BIBO pour chaque RdC admissible.'};
elseif unstable
    rows{end+1}={'text','Le système est donné instable. On retient les RdC de H(s) qui excluent l’axe imaginaire.'};
end
rows=[rows etapeLaplace('convolution',{ 'y(t)=h(t)\circledast x(t)' }, ...
    {'Y(s)=H(s)X(s)',formule('Y(s)',Y)})];
rows=[rows etapeCalcul('Région de convergence du produit', ...
    {'R_0=R_H\cap R_X,\quad R_Y\supseteq R_0'}, {}, {})];
bounds=sym(zeros(0,2)); skipped=false;
realPoles=real(RY.poles);
[hChoice,xChoice]=ndgrid(1:size(hBounds,1),1:size(xBounds,1));
for k=1:numel(hChoice)
    h=hBounds(hChoice(k),:); x=xBounds(xChoice(k),:);
    start=[max(h(1),x(1)),min(h(2),x(2))];
    rows{end+1}={'eq',['R_H\quad ' etiquetteRegion(h) ',\qquad R_X\quad ' etiquetteRegion(x)]};
    if vrai(start(1)>=start(2))
        skipped=true;
        rows{end+1}={'text','Cette RdC du système ne chevauche pas celle de l’entrée.'};
        continue
    end
    assert(vrai(start(1)<start(2)), ...
        'Préciser les conditions sur les paramètres pour déterminer le chevauchement des RdC.');
    belongsLow=isAlways(realPoles<=start(1),'Unknown','false');
    belongsHigh=isAlways(realPoles>=start(2),'Unknown','false');
    assert(all(belongsLow | belongsHigh), ...
        'Préciser l’ordre des pôles et des bornes de la RdC du produit.');
    b=[max([-sym(inf) realPoles(belongsLow)]),min([sym(inf) realPoles(belongsHigh)])];
    rows{end+1}={'eq',['R_0\quad ' etiquetteRegion(start)]};
    if ~all(isAlways(b==start,'Unknown','false'))
        rows{end+1}={'text','Après simplification du produit, la RdC s’étend jusqu’aux pôles restants.'};
    end
    rows{end+1}={'eq',['R_Y\quad ' etiquetteRegion(b)]};
    if isempty(bounds) || ~any(all(isAlways(bounds==b,'Unknown','false'),2))
        bounds(end+1,:)=b; %#ok<AGROW>
    end
end
assert(~isempty(bounds),'Les RdC de H(s) et X(s) ne se chevauchent pas. La méthode H(s)X(s) ne détermine pas de sortie.');
if skipped && numel(hChoice)>1
    rows{end+1}={'text','Les réponses affichées correspondent aux RdC qui permettent ce calcul.'};
end
end

function bounds=regions(poles,specified,info)
left=-sym(inf); right=sym(inf);
support=lower(strtrim(info.support)); support=strrep(support,'é','e');
assert(ismember(support,{'','causal','anticausal','bilateral'}),'Support inconnu.');
explicit=~isempty(info.low) || ~isempty(info.high);
if explicit
    assert(vrai(specified(1)<specified(2)), ...
        'Les bornes réelles de la RdC doivent être ordonnées.');
    b=specified;
    pos=real(poles);
    assert(all(isAlways(pos<=b(1) | pos>=b(2),'Unknown','false')), ...
        'Aucun pôle ne peut être dans la RdC. Préciser aussi toute condition sur les paramètres.');
    assert((isequal(b(1),left) || any(isAlways(pos==b(1),'Unknown','false'))) && ...
        (isequal(b(2),right) || any(isAlways(pos==b(2),'Unknown','false'))), ...
        'Chaque borne finie de la RdC doit coïncider avec la partie réelle d’un pôle.');
    bounds=b;
elseif isempty(poles)
    bounds=[left right];
elseif strcmp(support,'causal')
    bounds=[max(real(poles)) right];
elseif strcmp(support,'anticausal')
    bounds=[left min(real(poles))];
else
    edges=sym([]);
    for value=real(poles)
        if any(isAlways(edges==value,'Unknown','false')), continue; end
        location=find(isAlways(edges>value,'Unknown','false'),1);
        if isempty(location), location=numel(edges)+1; end
        assert(all(isAlways(edges(1:location-1)<value,'Unknown','false')) && ...
            all(isAlways(edges(location:end)>value,'Unknown','false')), ...
            'Préciser l’ordre des parties réelles avec condition=, ou indiquer le support.');
        edges=[edges(1:location-1) value edges(location:end)];
    end
    edges=[left edges right];
    bounds=[edges(1:end-1).' edges(2:end).'];
    % À droite, puis bandes, puis à gauche, comme dans le sélecteur de Z.
    bounds=flipud(bounds);
end
switch support
    case 'causal', keep=arrayfun(@(v) isequal(v,right),bounds(:,2));
    case 'anticausal', keep=arrayfun(@(v) isequal(v,left),bounds(:,1));
    case 'bilateral', keep=arrayfun(@(k) ~isequal(bounds(k,1),left) && ~isequal(bounds(k,2),right),1:size(bounds,1));
    otherwise, keep=true(1,size(bounds,1));
end
bounds=bounds(keep,:);
assert(~isempty(bounds),'Aucune région de convergence compatible avec le support demandé.');
end

function [B,judgment]=decrireRegion(bounds,R,x,side)
lo=bounds(1); hi=bounds(2);
left=isequal(lo,-sym(inf)); right=isequal(hi,sym(inf));
[label,selector,low,high]=etiquetteRegion(bounds);
causality='indéterminée';
if ~isempty(side), causality=side;
elseif ~left && right, causality='causal';
elseif left && ~right, causality='anticausal';
elseif ~left && ~right, causality='bilatéral';
elseif R.rational, causality='causal';
end
includesAxis=(lo<0) & (hi>0);
if R.improper
    stable=false;
elseif vrai(includesAxis)
    stable=true;
elseif vrai(~includesAxis)
    stable=false;
else
    stable=[];
end
B=struct('bounds',bounds,'displayLabel',label,'selectorLabel',selector,'expression',x, ...
    'causality',causality,'stable',stable);
switch causality
    case 'causal', cause='\mathrm{Causal}';
    case 'anticausal', cause='\mathrm{Anticausal}';
    case 'bilatéral', cause='\mathrm{Bilat\acute{e}ral}';
    otherwise, cause='\mathrm{Causalit\acute{e}\ ind\acute{e}termin\acute{e}e}';
end
criteria=[low '<0<' high];
if R.improper
    status='\mathrm{Instable\ BIBO}\quad \mathrm{(d\acute{e}riv\acute{e}e\ de\ Dirac)}';
elseif isempty(stable)
    status=['\mathrm{Stable\ BIBO\ si}\quad ' criteria];
elseif stable
    status='\mathrm{Stable\ BIBO}\quad j\mathbb{R}\subset\mathrm{RdC}';
else
    status='\mathrm{Instable\ BIBO}\quad j\mathbb{R}\not\subset\mathrm{RdC}';
end
judgment={cause,status};
end

function [label,selector,low,high]=etiquetteRegion(bounds)
lo=bounds(1); hi=bounds(2);
left=isequal(lo,-sym(inf)); right=isequal(hi,sym(inf));
sigma='\Re(s)';
[low,lowRounded]=borneAffichee(lo); [high,highRounded]=borneAffichee(hi);
if ~isempty(symvar(bounds)) || (all(isfinite(double(bounds))) && abs(diff(double(bounds)))<1e-4)
    low=latex(lo); high=latex(hi); lowRounded=false; highRounded=false;
end
if left && right
    label='\forall s'; selector='Tout le plan s';
elseif left
    label=[sigma '<' high]; selector=['Re(s) < ' char(hi)];
elseif right
    label=[sigma '>' low]; selector=['Re(s) > ' char(lo)];
else
    label=[low '<' sigma '<' high];
    selector=[char(lo) ' < Re(s) < ' char(hi)];
end
if lowRounded || highRounded
    label=[label '\quad(\mathrm{bornes\ arrondies})'];
end
end

function [label,rounded]=borneAffichee(value)
if ~isempty(symvar(value)) || abs(double(value))<0.00005
    label=latex(value); rounded=false;
else
    [label,rounded]=latexCalcul(value);
end
end

function [answers,rows]=rapportRacines(R,X,s,N,D)
p=listeRacines(R.poles,R.multiplicity);
if ~R.polesKnown, p='\mathrm{ind\acute{e}termin\acute{e}s}'; end
z=listeRacines(R.zeros,[]);
if ~R.zerosKnown
    z='\mathrm{ind\acute{e}termin\acute{e}s}';
elseif ~isempty(R.family)
    offset=latex(R.family(1)); period=notationCours(latex(R.family(2)));
    z=['s_k=' offset '+k\left(' period '\right),\quad k\in\mathbb Z'];
    if ~isempty(R.excluded)
        z=[z '\quad\mathrm{sauf}\quad ' listeRacines(R.excluded,[])];
    end
elseif isequal(X,sym(0))
    z='\mathrm{tout}\ s';
end
polesResult=['\mathrm{P\hat{o}les}\quad ' p];
zerosResult=['\mathrm{Z\acute{e}ros}\quad ' z];
answers={polesResult,zerosResult};
if R.infiniteZeros
    infinity='\infty';
    if R.infiniteZeros>1, infinity=[infinity '\;(m=' num2str(R.infiniteZeros) ')']; end
    if isempty(R.zeros)
        answers{2}=['\mathrm{Z\acute{e}ros}\quad ' infinity];
    else
        answers{2}=[zerosResult ',\quad ' infinity];
    end
end
poleEquation=equationRacines('D',D,s);
if ~isempty(R.excluded)
    poleDetails={{'text','Aux points exclus, le quotient a une limite finie et non nulle. La singularité est amovible.'}};
else
    poleDetails={};
end
rows=etapeCalcul('Pôles',{'D(s)=0'}, {poleEquation},{polesResult});
rows=[rows poleDetails];
rows=[rows etapeCalcul('Zéros finis',{'N(s)=0,\quad D(s)\ne 0'}, ...
    {equationRacines('N',N,s)},{zerosResult})];
if R.rational && ~isequal(X,sym(0))
    n=double(polynomialDegree(N,s)); d=double(polynomialDegree(D,s));
    order=['m=\max(0,\mathrm{deg}\,D-\mathrm{deg}\,N)' ...
        '=\max(0,' num2str(d) '-' num2str(n) ')=' num2str(R.infiniteZeros)];
    rows=[rows etapeCalcul('Zéros à l’infini',{'\lim_{|s|\to\infty}X(s)=0\quad\mathrm{si}\quad\mathrm{deg}\,N<\mathrm{deg}\,D'}, {}, {order})];
end
end

function eq=equationRacines(letter,polynomial,s)
[value,rounded]=latexCalcul(polynomial);
relation='='; if rounded, relation='\approx '; end
eq=[letter '(s)' relation value];
if has(polynomial,s)
    if rounded, eq=[eq '\quad\mathrm{avec}\quad ' letter '(s)=0'];
    else, eq=[eq '=0']; end
elseif vrai(polynomial~=0)
    eq=[eq '\ne 0'];
end
end

function [N,D]=fractionReduite(X,s,rational)
[N,D]=numden(X);
if ~rational, return; end
c=coeffs(D,s,'All');
if vrai(imag(c(1))==0) && vrai(real(c(1))<0)
    N=-N; D=-D;
end
end

function eq=formuleFraction(name,N,D)
if isequal(D,sym(1))
    eq=formule(name,N);
    return
end
[n,roundN]=latexCalcul(N); [d,roundD]=latexCalcul(D);
relation='='; if roundN || roundD, relation='\approx '; end
eq=[name relation '\frac{' n '}{' d '}'];
end

function label=listeRacines(values,multiplicity)
labels=cell(1,numel(values));
for k=1:numel(values)
    [value,rounded]=latexCalcul(values(k));
    if rounded, value=['\approx ' value]; end
    if ~isempty(multiplicity) && multiplicity(k)>1
        value=[value '\;(m=' num2str(multiplicity(k)) ')'];
    end
    labels{k}=value;
end
label=strjoin(labels,{',\quad '});
if isempty(label), label='\mathrm{aucun}'; end
end

function eq=formule(name,expression)
[value,rounded]=latexCalcul(expression);
relation='='; if rounded, relation='\approx '; end
eq=[name relation notationCours(value)];
end

function options=optionsROC(b)
options='';
if ~isequal(b(1),-sym(inf)), options=[options '; rocMin=' char(b(1))]; end
if ~isequal(b(2),sym(inf)), options=[options '; rocMax=' char(b(2))]; end
end

function restaurer(variables,original)
assume(variables,'clear');
if ~isempty(original), assumeAlso(original); end
end

function yes=vrai(condition)
yes=isAlways(condition,'Unknown','false');
end

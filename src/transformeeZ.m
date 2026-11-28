function S=transformeeZ(input,operation,interpretation)
if nargin<3, interpretation='impulsion'; end
assert(ismember(interpretation,{'impulsion','echelon','suite'}),'Type de suite Z inconnu.');
[entered,info]=optionsEnonce(input);
raw=regexprep(entered,'\s+','');
assert(ismember(operation,{'Directe','Inverse'}),'Cette opération ne relève pas du calcul des transformées directe et inverse.');
explicitH=~isempty(regexp(raw,'^H\(z\)=|^h\[n\]=','once'));
name='X'; seq='x';
if strcmp(interpretation,'echelon')
    name='S'; seq='s';
elseif strcmp(interpretation,'impulsion') && explicitH
    name='H'; seq='h';
elseif strcmp(interpretation,'suite') && ~isempty(regexp(raw,'^Y\(z\)=|^y\[n\]=','once'))
    name='Y'; seq='y';
end
if ~strcmp(interpretation,'impulsion') && strcmp(operation,'Inverse')
    entered=[name '(z)=' regexprep(entered,'^\s*[XHYS]\(z\)\s*=\s*','')];
end
raw=regexprep(raw,'^(?:[XHYS]\(z\)|[xhys]\[n\])=','');
raw=normaliserZ(raw);
raw=regexprep(raw,'\<q\>','(1/z)');
raw=regexprep(raw,'\<[ij]\>','1i');
for k=1:numel(info.parameters)
    kv=strsplit(info.parameters{k},'=');
    assert(numel(kv)==2 && isvarname(kv{1}),'Paramètre invalide.');
    pattern=['\<' kv{1} '\>']; value=['(' kv{2} ')'];
    raw=regexprep(raw,pattern,value);
    info.low=regexprep(info.low,pattern,value); info.high=regexprep(info.high,pattern,value);
    info.conditions=cellfun(@(c)regexprep(c,pattern,value),info.conditions,'UniformOutput',false);
end
z=sym('z');
conditions=sym([]);
for k=1:numel(info.conditions)
    expression=normaliserZ(info.conditions{k});
    assert(~isempty(regexp(expression,'^(?:[^<>=~]+)(?:<=|>=|==|~=|<|>)(?:[^<>=~]+)$','once')), ...
        'Saisir une relation par condition, par exemple condition=abs(a)<1.');
    condition=str2sym(expression);
    assert(isscalar(condition),'Saisir une condition scalaire.');
    conditions(end+1)=condition;
end
variables=symvar(conditions);
assert(~any(ismember(variables,[sym('n') z])),'Les conditions portent sur les paramètres, sans n ni z.');
if ~isempty(variables)
    original=assumptions(variables);
    restore=onCleanup(@() restoreConditions(variables,original));
end
for condition=conditions
    assert(~isAlways(~condition,'Unknown','false'),'Les conditions fournies sont incompatibles.');
    if ~isempty(symvar(condition)), assumeAlso(condition); end
end
S=struct('X',[],'rows',{{}},'answers',{{}},'branches',[],'poles',[], ...
    'zeros',[],'system',~strcmp(interpretation,'suite'),'copy','','copies',{{}}, ...
    'n',-12:22,'maps',false,'sequenceName',[seq '[n]']);
if ~isempty(info.plotRange)
    bounds=str2double(split(info.plotRange,','));
    assert(numel(bounds)==2 && all(isfinite(bounds)) && ceil(bounds(1))<=floor(bounds(2)),'Intervalle d’indices invalide.');
    S.n=ceil(bounds(1)):floor(bounds(2));
end
if strcmp(operation,'Directe')
    if contains(raw,'@')
        [S.X,S.rows,B]=convolutionZ(raw,info,z,name);
    else
        [S.X,S.rows,B]=directeZ(raw,info);
    end
    S.branches=B;
else
    S.X=simplifyFraction(expressionRationnelleZ(raw));
    [inverseRows,S.branches,openingCount]=inverseZ(S.X,info,false,entered);
end
S.X=simplifyFraction(S.X);
if ~isempty(conditions)
    S.rows=[{{'text','Conditions de l’énoncé'}} ...
        cellfun(@(c) {'eq',latexCalcul(c)},num2cell(conditions),'UniformOutput',false) S.rows];
end
expressionCarte=S.X;
if strcmp(interpretation,'echelon')
    S.H=simplifyFraction((1-1/z)*S.X);
    expressionCarte=S.H;
end
[num,den]=numden(expressionCarte);
poles=sym([]);
polesKnown=false;
try
    poles=polynomialZeros(den,z); zerosZ=sym([]);
    polesKnown=true;
    if ~isequal(num,sym(0)), zerosZ=polynomialZeros(num,z); end
    S.maps=isempty(symvar([poles(:);zerosZ(:)]));
    if S.maps
        S.poles=double(poles); S.zeros=double(zerosZ);
        S.coordonnees={zerosZ,poles};
    end
    poleLabel=rootLabel(poles); zeroLabel=rootLabel(zerosZ);
    if isequal(num,sym(0)), zeroLabel='\mathrm{tout}\ z'; end
catch
    poleLabel='\mathrm{indetermines}'; zeroLabel=poleLabel;
    exponent=symvar(den);
    exponent=exponent(~ismember(exponent,z));
    if isscalar(exponent) && isAlways(expressionCarte==z^exponent-z^(-exponent),'Unknown','false')
        power=latexCalcul(exponent);
        poleLabel=['0\quad (m=' power ')'];
        zeroLabel=['e^{j\pi k/' power '},\ k=0,\ldots,2' power '-1\quad(m=1)'];
    end
end
formula=[name '(z)=' latexCalcul(S.X)];
rootsInfo={['\mathrm{P\hat{o}les}\quad ' poleLabel],['\mathrm{Z\acute{e}ros}\quad ' zeroLabel]};
if strcmp(operation,'Directe')
    S.answers=[{formula} S.branches.alternatives];
    S.copies={[name '(z)=' char(S.X)]};
else
    S.answers={[seq '[n]=' S.branches(1).formula]};
end
if strcmp(operation,'Directe') && S.branches.conventionSinus
    S.answers=[S.answers {'\mathrm{Avec}\ u[n]\ \mathrm{selon\ le\ corrig\acute{e}}', ...
        '\mathrm{Sur\ tous\ les\ entiers,\ sinuso\ddot{\i}de\ non\ nulle:}\quad\mathrm{RdC}=\varnothing'}];
end
switch interpretation
    case 'impulsion'
        S.answers=[S.answers {'\mathrm{Analyse\ LTI}\quad X(z)=H(z)'}];
    case 'echelon'
        S.answers=[S.answers {'\mathrm{Analyse\ LTI}\quad H(z)=(1-z^{-1})S(z)', ...
            ['H(z)=' latexCalcul(S.H)]}];
        S.rocCarte=cell(1,numel(S.branches));
end
S.answers=[S.answers rootsInfo];
if strcmp(operation,'Inverse')
    [initial,displayName]=latexSaisieZ(entered,name);
    S.rows{end+1}={'eq',[displayName '=' initial]};
    if ~isempty(info.parameters)
        S.rows{end+1}={'text',['Avec ' strjoin(info.parameters,', ') '.']};
    end
else
    displayName=[name '(z)'];
end
if strcmp(interpretation,'echelon')
    S.rows{end+1}={'text','La réponse à l’échelon est celle du système au repos initial soumis à u[n].'};
    S.rows{end+1}={'eq','h[n]=s[n]-s[n-1]\quad\Longleftrightarrow\quad H(z)=(1-z^{-1})S(z)'};
    displayName='H(z)';
end
shownNum=latexCalcul(num); shownDen=latexCalcul(den);
if startsWith(shownDen,'-')
    shownNum=latexCalcul(-num); shownDen=latexCalcul(-den);
end
S.rows{end+1}={'eq',[displayName '=\frac{' shownNum '}{' shownDen '}']};
if isequal(num,sym(0))
    S.rows{end+1}={'eq','N(z)\equiv 0'};
else
    S.rows{end+1}={'eq',['N(z)=' shownNum '=0']};
end
S.rows{end+1}={'eq',rootsInfo{2}};
S.rows{end+1}={'eq',['D(z)=' shownDen '=0']};
S.rows{end+1}={'eq',rootsInfo{1}};
if strcmp(operation,'Inverse')
    % La saisie et les paramètres sont déjà affichés avec les pôles et les zéros.
    S.rows=[S.rows inverseRows(1) inverseRows(openingCount:end)];
end
if S.system && ~has(simplifyFraction(z*diff(den,z)/den),z)
    S.answers{end+1}='\mathrm{FIR}';
    S.rows{end+1}={'text','FIR. Le dénominateur réduit est un monôme. Les seuls pôles éventuels sont à l’origine, et la réponse impulsionnelle a une durée finie.'};
elseif S.system && any(isAlways(poles~=0,'Unknown','false'))
    S.answers{end+1}='\mathrm{IIR}';
    S.rows{end+1}={'text','IIR. La fonction réduite possède au moins un pôle non nul, ce qui donne une réponse impulsionnelle de durée infinie.'};
elseif S.system
    S.answers{end+1}='\mathrm{FIR/IIR\ selon\ les\ param\grave{e}tres}';
    S.rows{end+1}={'text','Le type dépend des paramètres. Après simplification, un pôle non nul donne IIR. Sinon, la réponse est FIR.'};
end
if numel(S.branches)>1
    S.rows{end+1}={'text','Les données admettent plusieurs suites. Chaque réponse ci-dessous est conditionnelle à la RdC indiquée.'};
end
for k=1:numel(S.branches)
    b=S.branches(k);
    if strcmp(operation,'Inverse')
        result=[seq '[n]=' b.formula];
        S.rows{end+1}={'eq',result};
        if k>1, S.answers{end+1}=result; end
        S.copies{end+1}=[seq '[n]=' b.copy];
    else
        S.rows{end+1}={'eq',formula};
    end
    rd=['\mathrm{RdC}\quad ' b.displayLabel];
    if strcmp(interpretation,'echelon')
        rd=['\mathrm{RdC\ de}\ S(z)\quad ' b.displayLabel];
    end
    S.answers{end+1}=rd;
    S.rows{end+1}={'eq',rd};
    if ~S.system, continue; end
    if strcmp(interpretation,'echelon')
        [b,note]=rocReponseEchelon(b,S.H,poles,polesKnown,z);
        S.rocCarte{k}=b;
        if isempty(b)
            S.answers{end+1}='\mathrm{RdC\ de}\ H(z)\ \mathrm{ind\acute{e}termin\acute{e}e}';
            S.rows{end+1}={'text',note};
            continue
        end
        rd=['\mathrm{RdC\ de}\ H(z)\quad ' b.displayLabel];
        S.answers{end+1}=rd;
        S.rows{end+1}={'eq',rd};
    end
    lo=b.limits(1); hi=b.limits(2);
    if b.includesInfinity
        causal='\mathrm{Causal}\quad h[n]=0\ \mathrm{pour}\ n<0\quad(\infty\in\mathrm{RdC})';
        test='\max_k|p_k|<1';
    else
        causal='\mathrm{Non\ causal\ (anticausal)}\quad \infty\notin\mathrm{RdC}';
        if ~b.includesZero
            causal='\mathrm{Non\ causal\ (bilat\acute{e}ral)}\quad \infty\notin\mathrm{RdC}';
        end
        if b.includesZero && ~isequal(hi,sym(inf))
            test='\min_k|p_k|>1';
        else
            test='r_{\min}<1<r_{\max}';
        end
    end
    % Le cercle unité est inclus si son rayon est strictement entre les bornes.
    stable=(lo<1) & (hi>1);
    if isAlways(stable,'Unknown','false') || ...
            (~isequal(lo,sym(0)) && isAlways(hi*lo==1,'Unknown','false'))
        verdict='\mathrm{Stable}';
        justification='\mathrm{Le\ cercle\ unit\acute{e}\ est\ inclus\ dans\ la\ RdC}';
    elseif isAlways(~stable,'Unknown','false')
        verdict='\mathrm{Instable}';
        justification='\mathrm{Le\ cercle\ unit\acute{e}\ est\ hors\ de\ la\ RdC}';
    else
        verdict='\mathrm{Stabilit\acute{e}\ ind\acute{e}termin\acute{e}e}';
        justification=['\mathrm{Stable\ si}\ ' test '\quad\mathrm{et\ instable\ sinon}'];
    end
    lines={causal,verdict};
    S.answers=[S.answers lines];
    details=[lines {justification}];
    if ~strcmp(poleLabel,'\varnothing')
        details{end+1}=['|z|=1\ \mathrm{inclus\ dans\ la\ RdC}\quad\Longleftrightarrow\quad ' test];
    end
    S.rows=[S.rows cellfun(@(x) {'eq',x},details,'UniformOutput',false)];
end
S.copy=S.copies{1};
end

function [X,rows,B]=convolutionZ(raw,info,z,name)
operands=operandesConvolution(raw);
factors=sym(ones(size(operands)));
regions=sym(zeros(numel(operands),2));
rows={}; conventionSinus=false; zero=true; infty=true;
for k=1:numel(operands)
    [factors(k),steps,branch]=directeZ(operands{k},info);
    regions(k,:)=branch.limits;
    zero=zero && branch.includesZero;
    infty=infty && branch.includesInfinity;
    conventionSinus=conventionSinus || branch.conventionSinus;
    rows=[rows {{'text',sprintf('Signal %d : %s',k,operands{k})}} steps ...
        {{'eq',[sprintf('X_{%d}(z)=',k) latexCalcul(factors(k))]}}];
end
common=[max(regions(:,1)),min(regions(:,2))];
assert(~isAlways(common(1)>=common(2),'Unknown','false'), ...
    'Les signaux de la convolution n’ont aucune RdC commune.');
X=simplifyFraction(prod(factors));
product=strjoin(arrayfun(@(f) ['\left(' latexCalcul(f) '\right)'],factors,'UniformOutput',false),'');
intersection=brancheZ(common(1),common(2),zero,infty);
rows=[rows etapeZ(8,{}, ...
    {[name '(z)=' product '=' latexCalcul(X)],['R_0=\bigcap_k R_k,\quad ' intersection.displayLabel]})];
bounds=common;
certain=isAlways(common(1)<common(2),'Unknown','false');
if certain
    [~,den]=numden(X);
    try
        radii=abs(polynomialZeros(den,z));
        bounds=etendreRdCConvolution(common,radii(~isAlways(radii==0,'Unknown','false')),[sym(0) sym(inf)]);
        zero=isAlways(abs(limit(X,z,0,'right'))<inf,'Unknown','false');
        infty=isAlways(abs(limit(X,z,inf))<inf,'Unknown','false');
    catch
        % Conserver l’intersection si la forme symbolique ne permet pas d’étendre la RdC.
    end
    if ~all(isAlways(bounds==common,'Unknown','false'))
        rows{end+1}={'text','Après simplification du produit, la RdC s’étend jusqu’aux pôles restants.'};
    end
else
    rows{end+1}={'eq',[latexCalcul(common(1)) '<' latexCalcul(common(2))]};
end
B=brancheZ(bounds(1),bounds(2),zero,infty);
B.conventionSinus=conventionSinus;
B.alternatives={};
B.sample=[];
if certain && isempty(setdiff(symvar(X),z))
    inverseInfo=info;
    inverseInfo.support='';
    inverseInfo.low=char(bounds(1)); inverseInfo.high=char(bounds(2));
    try
        [~,branch]=inverseZ(X,inverseInfo);
        B.sample=branch.sample;
    catch
        rows{end+1}={'text','Le tracé discret de la convolution est indisponible pour cette expression.'};
    end
end
end

function [B,note]=rocReponseEchelon(step,H,poles,polesKnown,z)
% La différence finie ne peut supprimer un pôle non nul qu’en z=1.
B=[]; note='';
lo=step.limits(1); hi=step.limits(2);
if isAlways(hi<=1,'Unknown','false')
    note='Cette branche ne correspond pas à une réponse à l’échelon causal u[n].';
    return
end
if isAlways(lo==1,'Unknown','false')
    radii=simplify(abs(poles));
    inside=isAlways(radii<=1,'Unknown','false');
    outside=isAlways(radii>1,'Unknown','false');
    % Un autre pôle sur le cercle unité conserverait cette frontière.
    if any(isAlways(radii==1,'Unknown','false'))
        lo=sym(1);
    elseif polesKnown && all(inside | outside)
        lo=max([sym(0) reshape(radii(inside),1,[])]);
    else
        note='La borne intérieure après la différence finie dépend des pôles de H(z). Préciser les paramètres pour la déterminer.';
        return
    end
end
zero=isequal(lo,sym(0)) && isAlways(abs(limit(H,z,0,'right'))<inf,'Unknown','false');
B=brancheZ(lo,hi,zero,step.includesInfinity);
end

function r=polynomialZeros(P,z)
degree=polynomialDegree(P,z);
assert(isnumeric(degree) && isfinite(degree) || isa(degree,'sym') && ...
    isempty(symvar(degree)) && isfinite(double(degree)),'Degré non fixé.');
% Factoriser avant roots pour conserver les multiplicités exactes.
if ~has(P,z), r=sym([]); return; end
p=unique(solve(P==0,z,'MaxDegree',4));
if isempty(p), error('Racines indisponibles.'); end
r=sym([]);
for k=1:numel(p)
    order=0; d=P;
    while has(d,z) && isAlways(subs(d,z,p(k))==0,'Unknown','false')
        order=order+1; d=diff(d,z);
    end
    r=[r;repmat(p(k),order,1)]; %#ok<AGROW>
end
if numel(r)~=double(degree), r=sym(roots(sym2poly(P))); end
end

function label=rootLabel(values)
uniqueValues=unique(values); pieces=cell(1,numel(uniqueValues));
for k=1:numel(uniqueValues)
    v=uniqueValues(k);
    pieces{k}=latexCalcul(v);
    pieces{k}=[pieces{k} '\ {(m=' num2str(nnz(isAlways(values==v,'Unknown','false'))) ')}'];
end
label=strjoin(pieces,',\\quad ');
if isempty(label), label='\varnothing'; end
end

function restoreConditions(variables,original)
assume(variables,'clear');
if ~isempty(original), assumeAlso(original); end
end

function raw=normaliserZ(raw)
raw=regexprep(raw,'Ω₀\s*n','Omega0*n');
raw=replace(raw,{'−','×','·','δ','π','Ω₀','≤','≥','≠','²','³','ⁿ'}, ...
    {'-','*','*','delta','pi','Omega0','<=','>=','~=','^2','^3','^n'});
raw=regexprep(raw,'\|([^|]+)\|','abs($1)');
raw=regexprep(raw,'\^\((abs\(n\))\)','^$1');
raw=regexprep(raw,'([\w)\]])((?:u|delta)\[)','$1*$2');
raw=regexprep(raw,'(\d)((?:sin|cos)\()','$1*$2');
raw=regexprep(raw,'(\d)(\([\d.]+\)\^n)','$1*$2');
end

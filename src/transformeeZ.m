function S=transformeeZ(input,operation,interpretation)
if nargin<3, interpretation='impulsion'; end
assert(ismember(interpretation,{'impulsion','echelon','suite'}),'Type de suite Z inconnu.');
stepResponse=strcmp(interpretation,'echelon');
[entered,info]=optionsEnonce(input);
raw=regexprep(entered,'\s+','');
assert(ismember(operation,{'Directe','Inverse'}),'Cette opération ne relève pas du calcul des transformées directe et inverse.');
explicitH=~isempty(regexp(raw,'^H\(z\)=|^h\[n\]=','once'));
stepFromTransfer=stepResponse && strcmp(operation,'Inverse') && ...
    (explicitH || ~contains(raw,'='));
name='X'; seq='x';
if stepResponse
    name='S'; seq='s';
elseif strcmp(interpretation,'impulsion') && explicitH
    name='H'; seq='h';
elseif strcmp(interpretation,'suite') && ~isempty(regexp(raw,'^Y\(z\)=|^y\[n\]=','once'))
    name='Y'; seq='y';
end
if ~strcmp(interpretation,'impulsion') && strcmp(operation,'Inverse') && ~stepFromTransfer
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
elseif stepFromTransfer
    S.H=simplifyFraction(expressionRationnelleZ(raw));
    [S.X,S.branches,S.rows]=echelonDepuisTransfert(S.H,info,z);
else
    S.X=simplifyFraction(expressionRationnelleZ(raw));
    [inverseRows,S.branches,openingCount]=inverseZ(S.X,info,false,entered,stepResponse);
end
S.X=simplifyFraction(S.X);
if ~isempty(conditions)
    S.rows=[{{'text','Conditions de l’énoncé'}} ...
        cellfun(@(c) {'eq',latexCalcul(c)},num2cell(conditions),'UniformOutput',false) S.rows];
end
expressionCarte=S.X;
if stepResponse
    if ~stepFromTransfer, S.H=simplifyFraction((1-1/z)*S.X); end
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
if stepResponse
    rootsInfo={['\mathrm{P\hat{o}les\ de}\ H(z)\quad ' poleLabel], ...
        ['\mathrm{Z\acute{e}ros\ de}\ H(z)\quad ' zeroLabel]};
end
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
        S.answers{end+1}='\mathrm{Analyse\ LTI}\quad S(z)=H(z)U(z)';
        S.rocCarte=cell(1,numel(S.branches));
end
S.answers=[S.answers rootsInfo];
if strcmp(operation,'Inverse') && ~stepFromTransfer
    [initial,displayName]=latexSaisieZ(entered,name);
    S.rows{end+1}={'eq',[displayName '=' initial]};
    if ~isempty(info.parameters)
        S.rows{end+1}={'text',['Avec ' strjoin(info.parameters,', ') '.']};
    end
else
    displayName=[name '(z)'];
end
if stepResponse && ~stepFromTransfer
    S.rows=[{{'text','La saisie représente la sortie à l’échelon du système au repos initial.'}} S.rows];
    if strcmp(operation,'Inverse')
        S.rows=[S.rows {{'title','Puissances positives de z'}, ...
            {'eq',['S(z)=' fractionZParPuissances(S.X,z,false)]}, ...
            {'title','Fractions partielles'}} inverseRows(openingCount:end)];
    end
end
if stepResponse
    if isscalar(S.branches)
        S.rows=S.rows(~cellfun(@(row) isequal(row,{'eq',S.branches.displayLabel}),S.rows));
    end
    S.rows=[S.rows cellfun(@(eq) {'eq',eq},rootsInfo,'UniformOutput',false)];
else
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
end
if strcmp(operation,'Inverse') && ~stepResponse
    % La saisie et les paramètres sont déjà affichés avec les pôles et les zéros.
    S.rows=[S.rows inverseRows(1) inverseRows(openingCount:end)];
end
systemType='';
if S.system && ~has(simplifyFraction(z*diff(den,z)/den),z)
    systemType='\mathrm{FIR}';
    S.rows{end+1}={'text','FIR. Le dénominateur réduit est un monôme. Les seuls pôles éventuels sont à l’origine, et la réponse impulsionnelle a une durée finie.'};
elseif S.system && any(isAlways(poles~=0,'Unknown','false'))
    systemType='\mathrm{IIR}';
    S.rows{end+1}={'text','IIR. La fonction réduite possède au moins un pôle non nul, ce qui donne une réponse impulsionnelle de durée infinie.'};
elseif S.system
    systemType='\mathrm{FIR/IIR\ selon\ les\ param\grave{e}tres}';
    S.rows{end+1}={'text','Le type dépend des paramètres. Après simplification, un pôle non nul donne IIR. Sinon, la réponse est FIR.'};
end
if ~isempty(systemType), S.answers{end+1}=systemType; end
if numel(S.branches)>1
    S.rows{end+1}={'text','Les données admettent plusieurs suites. Chaque réponse ci-dessous est conditionnelle à la RdC indiquée.'};
end
for k=1:numel(S.branches)
    b=S.branches(k);
    if strcmp(operation,'Inverse')
        result=[seq '[n]=' b.formula];
        if ~stepResponse || ~any(cellfun(@(row)isequal(row,{'eq',result}),S.rows))
            S.rows{end+1}={'eq',result};
        end
        if k>1, S.answers{end+1}=result; end
        S.copies{end+1}=[seq '[n]=' b.copy];
    else
        S.rows{end+1}={'eq',formula};
    end
    rd=['\mathrm{RdC}\quad ' b.displayLabel];
    if stepResponse
        rd=['\mathrm{RdC\ de}\ S(z)\quad ' b.displayLabel];
    end
    S.answers{end+1}=rd;
    S.rows{end+1}={'eq',rd};
    if ~S.system, continue; end
    if stepResponse
        stepRegion=b;
        [b,note]=rocReponseEchelon(b,S.H,poles,polesKnown,z);
        if isempty(b)
            S.answers{end+1}='\mathrm{RdC\ de}\ H(z)\ \mathrm{ind\acute{e}termin\acute{e}e}';
            S.rows{end+1}={'text',note};
            continue
        end
        S.rocCarte{k}=b;
        rd=['\mathrm{RdC\ de}\ H(z)\quad ' b.displayLabel];
        if strcmp(b.label,stepRegion.label)
            rd=['\mathrm{RdC\ de}\ S(z)\ \mathrm{et}\ H(z)\quad ' b.displayLabel];
            S.answers{end}=rd;
            S.rows{end}={'eq',rd};
        else
            S.answers{end+1}=rd;
            S.rows{end+1}={'eq',rd};
        end
    end
    lo=b.limits(1); hi=b.limits(2);
    if b.includesInfinity
        causal='\mathrm{Causal}\quad h[n]=0\ \mathrm{pour}\ n<0\quad(\infty\in\mathrm{RdC})';
        if stepResponse, causal='\mathrm{Causal}\quad \infty\in\mathrm{RdC\ de}\ H(z)'; end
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
    if stepResponse
        if ~strcmp(b.label,stepRegion.label) && ~strcmp(verdict,'\mathrm{Stabilit\acute{e}\ ind\acute{e}termin\acute{e}e}')
            justification=[justification '\ \mathrm{de}\ H(z)'];
        end
        lines={causal,[verdict '\quad(' justification ')']};
        details=lines;
    else
        details=[lines {justification}];
    end
    S.answers=[S.answers lines];
    S.rows=[S.rows cellfun(@(x) {'eq',x},details,'UniformOutput',false)];
end
S.copy=S.copies{1};
end

function [X,branches,rows]=echelonDepuisTransfert(H,info,z)
[~,sourceBranches]=inverseZ(H,info);
U=1/(1-1/z);
X=simplifyFraction(H*U);
q=sym('q');
Hneg=fractionZParPuissances(subs(H,z,1/q),q,true);
Sneg=fractionZParPuissances(subs(X,z,1/q),q,true);
rows={{'title','Échelon'}, {'eq','u[n]\longleftrightarrow U(z)=\frac{1}{1-z^{-1}},\quad |z|>1'}, ...
    {'title','Réponse à une entrée'}, ...
    {'eq',['S(z)=H(z)U(z)=\left(' Hneg '\right)\cdot\left(\frac{1}{1-z^{-1}}\right)']}, ...
    {'eq',['S(z)=' Sneg]}, ...
    {'title','Puissances positives de z'}, ...
    {'eq',['S(z)=' fractionZParPuissances(X,z,false)]}};
[~,den]=numden(X);
radii=unique(abs(polynomialZeros(den,z)));
radii=radii(~isAlways(radii==0,'Unknown','false'));
stepInfo=info;
stepInfo.support='';
branches=[];
for source=sourceBranches
    common=[max(source.limits(1),sym(1)),source.limits(2)];
    if isAlways(common(1)>=common(2),'Unknown','false'), continue; end
    assert(isAlways(common(1)<common(2),'Unknown','false'), ...
        'Préciser les conditions nécessaires pour déterminer la RdC commune de H(z) et de l’échelon.');
    bounds=etendreRdCConvolution(common,radii,[sym(0) sym(inf)]);
    stepInfo.low=char(bounds(1)); stepInfo.high=char(bounds(2));
    [steps,branch,openingCount]=inverseZ(X,stepInfo,false,['S(z)=' char(X)],true);
    if isempty(branches), rows=[rows {{'title','Fractions partielles'}} steps(openingCount)]; end
    rows=[rows steps(openingCount+1:end)];
    branches=[branches branch];
end
assert(~isempty(branches),'La RdC de H(z) et celle de l’échelon n’ont aucune intersection.');
end

function formula=fractionZParPuissances(X,variable,negativePowers)
[num,den]=numden(simplifyFraction(X));
numerator=coeffs(num,variable,'All');
denominator=coeffs(den,variable,'All');
if negativePowers
    numerator=fliplr(numerator);
    denominator=fliplr(denominator);
end
scale=denominator(1);
if isAlways(scale~=0,'Unknown','false')
    numerator=numerator/scale;
    denominator=denominator/scale;
end
top=polynomeZ(numerator,negativePowers);
bottom=polynomeZ(denominator,negativePowers);
formula=['\frac{' top '}{' bottom '}'];
if strcmp(bottom,'1'), formula=top; end
end

function formula=polynomeZ(values,negativePowers)
formula='';
for k=1:numel(values)
    value=values(k);
    if isAlways(value==0,'Unknown','false'), continue; end
    sign='+';
    if isAlways(imag(value)==0 & real(value)<0,'Unknown','false')
        value=-value;
        sign='-';
    end
    if isempty(formula) && strcmp(sign,'+'), sign=''; end
    power=numel(values)-k;
    if negativePowers, power=1-k; end
    factor=latexCalcul(value);
    if isempty(symvar(value)) && isAlways(imag(value)==0,'Unknown','false') && isfinite(double(value))
        decimal=regexprep(sprintf('%.4f',double(value)),'\.?0+$','');
        if isAlways(str2sym(decimal)==value,'Unknown','false')
            factor=strrep(decimal,'.','{,}');
        end
    end
    if ~isempty(regexp(factor,'[+-]','once')), factor=['\left(' factor '\right)']; end
    if power~=0
        if isequal(value,sym(1)), factor=''; end
        if power==1, factor=[factor 'z'];
        else, factor=[factor sprintf('z^{%d}',power)]; end
    end
    formula=[formula sign factor];
end
if isempty(formula), formula='0'; end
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

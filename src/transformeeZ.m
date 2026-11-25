function S=transformeeZ(input,operation)
[entered,info]=optionsEnonce(input);
raw=regexprep(entered,'\s+','');
assert(ismember(operation,{'Directe','Inverse'}),'Cette opération ne relève pas du calcul des transformées directe et inverse.');
explicitH=~isempty(regexp(raw,'^H\(z\)=|^h\[n\]=','once'));
raw=regexprep(raw,'^(?:[XHY]\(z\)|[xhy]\[n\])=','');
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
    'zeros',[],'system',true,'copy','','copies',{{}},'n',-12:22,'maps',false);
if ~isempty(info.plotRange)
    bounds=str2double(split(info.plotRange,','));
    assert(numel(bounds)==2 && all(isfinite(bounds)) && ceil(bounds(1))<=floor(bounds(2)),'Intervalle d’indices invalide.');
    S.n=ceil(bounds(1)):floor(bounds(2));
end
if strcmp(operation,'Directe')
    [S.X,S.rows,B]=directeZ(raw,info);
    S.branches=B;
else
    S.X=simplifyFraction(expressionRationnelleZ(raw));
    [inverseRows,S.branches,openingCount]=inverseZ(S.X,info,false,entered);
end
S.X=simplifyFraction(S.X);
if ~isempty(conditions)
    S.rows=[{{'text','Conditions de l’énoncé'}} ...
        cellfun(@(c) {'eq',latex(c)},num2cell(conditions),'UniformOutput',false) S.rows];
end
[num,den]=numden(S.X);
poles=sym([]);
try
    poles=polynomialZeros(den,z); zerosZ=sym([]);
    if ~isequal(num,sym(0)), zerosZ=polynomialZeros(num,z); end
    S.maps=isempty(symvar([poles(:);zerosZ(:)]));
    if S.maps, S.poles=double(poles); S.zeros=double(zerosZ); end
    poleLabel=rootLabel(poles); zeroLabel=rootLabel(zerosZ);
    if isequal(num,sym(0)), zeroLabel='\mathrm{tout}\ z'; end
catch
    poleLabel='\mathrm{indetermines}'; zeroLabel=poleLabel;
    exponent=symvar(den);
    exponent=exponent(~ismember(exponent,z));
    if isscalar(exponent) && isAlways(S.X==z^exponent-z^(-exponent),'Unknown','false')
        power=latex(exponent);
        poleLabel=['0\quad (m=' power ')'];
        zeroLabel=['e^{j\pi k/' power '},\ k=0,\ldots,2' power '-1\quad(m=1)'];
    end
end
name='X'; seq='x'; if explicitH, name='H'; seq='h'; end
formula=[name '(z)=' latex(S.X)];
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
S.answers=[S.answers {'\mathrm{Analyse\ LTI}\quad X(z)=H(z)'} rootsInfo];
if strcmp(operation,'Inverse')
    [initial,displayName]=latexSaisieZ(entered,name);
    S.rows{end+1}={'eq',[displayName '=' initial]};
    if ~isempty(info.parameters)
        S.rows{end+1}={'text',['Avec ' strjoin(info.parameters,', ') '.']};
    end
else
    displayName=[name '(z)'];
end
shownNum=latex(num); shownDen=latex(den);
if startsWith(shownDen,'-')
    shownNum=latex(-num); shownDen=latex(-den);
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
% Un dénominateur monomial correspond à un polynôme de Laurent.
if ~has(simplifyFraction(z*diff(den,z)/den),z)
    S.answers{end+1}='\mathrm{FIR}';
    S.rows{end+1}={'text','FIR. Le dénominateur réduit est un monôme. Les seuls pôles éventuels sont à l’origine, et la réponse impulsionnelle a une durée finie.'};
elseif any(isAlways(poles~=0,'Unknown','false'))
    S.answers{end+1}='\mathrm{IIR}';
    S.rows{end+1}={'text','IIR. La fonction réduite possède au moins un pôle non nul, ce qui donne une réponse impulsionnelle de durée infinie.'};
else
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
    lo=b.limits(1); hi=b.limits(2);
    rd=['\mathrm{RdC}\quad ' b.label];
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
    lines={rd,causal,verdict};
    S.answers=[S.answers lines];
    details=[lines {justification}];
    if ~strcmp(poleLabel,'\varnothing')
        details{end+1}=['|z|=1\ \mathrm{inclus\ dans\ la\ RdC}\quad\Longleftrightarrow\quad ' test];
    end
    S.rows=[S.rows cellfun(@(x) {'eq',x},details,'UniformOutput',false)];
end
S.copy=S.copies{1};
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
    pieces{k}=[latex(v) '\ (m=' num2str(nnz(isAlways(values==v,'Unknown','false'))) ')'];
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

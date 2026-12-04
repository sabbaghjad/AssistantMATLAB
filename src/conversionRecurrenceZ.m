function S=conversionRecurrenceZ(input,goal)
% Relier une équation aux différences, son transfert et sa réponse.
if nargin<2, goal='conversion'; end
[raw,info]=optionsEnonce(input);
assert(isempty(info.support) && isempty(info.low) && isempty(info.high) && isempty(info.conditions), ...
    'La conversion utilise une réalisation causale avec des retards entiers.');
parts=strtrim(strsplit(strrep(raw,'−','-'),';'));
for parameter=info.parameters
    pair=strtrim(strsplit(parameter{1},'='));
    assert(numel(pair)==2 && isvarname(pair{1}) && ~ismember(pair{1},{'x','y','n','z','q','H','h'}), ...
        'Paramètre invalide.');
    parts=regexprep(parts,['\<' pair{1} '\>'],['(' pair{2} ')']);
end
model=regexprep(parts{1},'\s+','');
z=sym('z'); q=sym('q');
afficher=@(value) fractionZParPuissances(value,q,true);
fromTransfer=~isempty(regexpi(model,'^h\(z\)=','once'));
implicitInput='';
if fromTransfer
    [H,forms,transfer]=realisationFiltreZ(['H(z)=' model(6:end)],{'Directe I'});
    a=forms.sections.a; b=forms.sections.b;
    rows=etapeCalcul('Lecture de la fraction en puissances de z⁻¹', ...
        {'H(z)=B(z)/A(z)'},{},{transfer});
else
    sides=strsplit(model,'=');
    assert(numel(sides)==2 && all(~cellfun(@isempty,sides)), ...
        'Saisir une équation en x[n], y[n] ou une fonction H(z).');
    if ~contains(model,'x[') && ~contains(sides{2},'y[')
        implicitInput=sides{2};
        sides{2}='x[n]';
    end
    [a,b]=lireModele(sides);
    rows={{'title','Regroupement des termes en y et en x'}};
    transfer='';
end
A=sum(a.*q.^(0:numel(a)-1));
B=sum(b.*q.^(0:numel(b)-1));
[recurrence,copyRecurrence]=equationNormalisee(a,b);
if ~fromTransfer
    Hq=simplifyFraction(B/A);
    H=subs(Hq,q,1/z);
    transfer=['H(z)=' afficher(Hq)];
    rows{end+1}={'eq',recurrence};
end
if ~isempty(implicitInput)
    rows{end+1}={'text','Le membre droit complet est l’entrée x[n] de ce modèle.'};
end
rows=[rows etapeCalcul('Lien entre récurrence et fonction de transfert', ...
    {'x[n-k]\longleftrightarrow z^{-k}X(z),\qquad y[n-k]\longleftrightarrow z^{-k}Y(z)'}, ...
    {['A(z)=' afficher(A) ',\quad B(z)=' afficher(B)]}, ...
    {'A(z)Y(z)=B(z)X(z)\quad\mathrm{(au\ repos\ initial)}', ...
     'H(z)=Y(z)/X(z)=B(z)/A(z)'})];
if fromTransfer
    rows{end+1}={'eq',recurrence};
    answers={recurrence,transfer};
    copy=copyRecurrence;
else
    rows{end+1}={'eq',transfer};
    answers={transfer,recurrence};
    copyHq=regexprep(char(Hq),'\<q\>\^(\d+)','(z^-$1)');
    copy=['H(z)=' regexprep(copyHq,'\<q\>','(z^-1)')];
end

extra=regexprep(parts(2:end),'\s+','');
atRest=ismember('repos',extra);
extra(strcmp(extra,'repos'))=[];
inputSignal=implicitInput;
target='';
initial={}; xHistory=sym(zeros(1,numel(b)-1)); supplied=false(size(xHistory));
for k=1:numel(extra)
    token=regexp(extra{k},'^x\[n\]=(.+)$','tokens','once');
    if ~isempty(token)
        assert(isempty(inputSignal),'Indiquer l’entrée x[n] une seule fois.');
        inputSignal=token{1};
    elseif ~strcmp(goal,'conversion') && startsWith(extra{k},'y[n]=')
        assert(isempty(target),'Indiquer la sortie imposée une seule fois.');
        target=extra{k}(6:end);
    elseif startsWith(extra{k},'y[')
        assert(~isempty(regexp(extra{k},'^y\[-\d+\]=.+$','once')), 'Utiliser y[-1]=valeur pour une condition initiale.');
        initial{end+1}=extra{k}; %#ok<AGROW>
    else
        token=regexp(extra{k},'^x\[-(\d+)\]=(.+)$','tokens','once');
        assert(~isempty(token),'Indiquer x[n]=…, repos, y[-k]=… ou x[-k]=….');
        kPast=str2double(token{1});
        assert(kPast>=1 && kPast<=numel(xHistory) && ~supplied(kPast),'Indice x[-k] invalide ou donné deux fois.');
        xHistory(kPast)=expressionRationnelleZ(token{2});
        assert(~any(has(xHistory(kPast),[z q sym('n')])),'Indiquer une valeur constante pour le passé de x.');
        supplied(kPast)=true;
    end
end
assert(~atRest || (isempty(initial) && ~any(supplied)), ...
    'Choisir repos ou indiquer les conditions initiales séparément.');
S=struct('H',H,'rows',{rows},'answers',{answers},'copy',copy,'branches',[]);
if ~strcmp(goal,'conversion')
    assert(~isempty(target),'Indiquer la sortie imposée avec y[n]=… après le point-virgule.');
    S=resoudreDepuisSortie(S,goal,target,a,A,B,b,inputSignal,initial,atRest,xHistory,info,z,q,afficher);
    return
end
assert(~isempty(inputSignal) || (isempty(initial) && ~atRest && ~any(supplied)), ...
    'Donner aussi l’entrée x[n], même si elle vaut zéro.');
if isempty(inputSignal)
    S.rows{end+1}={'text','Pour calculer y[n], ajouter x[n]=… et indiquer repos ou les valeurs initiales de y.'};
    return
end
if atRest
    initial=arrayfun(@(k) sprintf('y[-%d]=0',k),1:numel(a)-1,'UniformOutput',false);
end
excitationInfo=info;
excitationInfo.parameters={};
excitationInfo.support='causal';
inputSignal=regexprep(strrep(inputSignal,'δ','delta'),'([\d)])((?:u|dirac|delta)\[)','$1*$2');
[X,inputRows,branch]=directeZ(inputSignal,excitationInfo,@(value) afficher(subs(value,z,1/q)));
assert(branch.includesInfinity,'Indiquer x[n] pour n ≥ 0, et son passé séparément avec x[-k].');
Cx=correctionRetards(b,xHistory,q);
U=simplifyFraction(B*subs(X,z,1/q)+Cx);
inputRows=[{{'title','Entrée du système'}} inputRows ...
    {{'eq',['X(z)=' afficher(subs(X,z,1/q))]}, ...
     {'eq','x[n-k]\longmapsto z^{-k}X(z)+\sum_{j=1}^{k}z^{-(k-j)}x[-j]'}, ...
     {'eq',['C_x(z)=' afficher(Cx)]}, ...
     {'eq','U(z)=B(z)X(z)+C_x(z)'}}];
for k=find(supplied)
    inputRows{end+1}={'eq',[sprintf('x[-%d]=',k) latexCalcul(xHistory(k))]}; %#ok<AGROW>
end
if any(~supplied)
    inputRows{end+1}={'text','Le passé de l’entrée non renseigné est pris nul pour cette entrée causale.'};
end
args=[{'y[n]=0'} initial];
if ~isempty(info.plotRange), args{end+1}=['intervalle=' info.plotRange]; end
prepared=struct('a',a,'U',subs(U,q,1/z),'rows',{inputRows});
solution=equationDifferencesZ(strjoin(args,';'),prepared);
solution.H=H;
solution.rows=[rows solution.rows];
solution.answers=[answers solution.answers];
S=solution;
end

function S=resoudreDepuisSortie(S,goal,target,a,A,B,b,inputSignal,initial,atRest,xHistory,info,z,q,afficher)
info.parameters={};
info.support='causal';
afficherZ=@(value) afficher(subs(value,z,1/q));
[Y,targetRows]=suiteImposee(target,info,afficherZ);
Cx=correctionRetards(b,xHistory,q);
AY=A*subs(Y,z,1/q);
S.rows=[S.rows {{'title','Sortie imposée'}} targetRows ...
    {{'eq',['Y(z)=' afficherZ(Y)]}, ...
     {'eq','A(z)Y(z)+C_y(z)=B(z)X(z)+C_x(z)'}, ...
     {'eq',['C_x(z)=' afficher(Cx)]}}];
order=numel(a)-1;
if strcmp(goal,'conditions')
    assert(~isempty(inputSignal) && ~atRest && isempty(initial), ...
        'Donner l’entrée x[n], même nulle, et laisser les conditions de y inconnues.');
    assert(order>0,'Cette équation ne contient aucune valeur passée de y à déterminer.');
    [X,inputRows]=suiteImposee(inputSignal,info,afficherZ);
    required=simplifyFraction(B*subs(X,z,1/q)+Cx-AY);
    [num,den]=numden(required);
    assert(~has(den,q) && double(polynomialDegree(num,q))<order, ...
        'La sortie imposée est incompatible avec cette entrée et la récurrence.');
    unknown=sym('conditionInitiale',[1 order]);
    Cy=correctionRetards(a,unknown,q);
    eqs=coeffs(expand(Cy-required),q,'All')==0;
    [M,rhs]=equationsToMatrix(eqs,unknown);
    values=M\rhs;
    assert(all(isAlways(M*values==rhs,'Unknown','false')), ...
        'La sortie imposée est incompatible avec cette entrée et la récurrence.');
    labels=arrayfun(@(k) sprintf('y[-%d]=',k),1:order,'UniformOutput',false);
    conditions=arrayfun(@(k) [labels{k} latexCalcul(values(k))],1:order,'UniformOutput',false);
    S.copy=strjoin(arrayfun(@(k) [labels{k} char(values(k))],1:order,'UniformOutput',false),'; ');
    S.answers=[conditions S.answers];
    S.initial=values;
    cyText=afficher(Cy);
    for k=1:order
        cyText=strrep(cyText,latex(unknown(k)),sprintf('y[-%d]',k));
    end
    S.rows=[S.rows inputRows etapeCalcul('Identification des conditions initiales', ...
        {'C_y(z)=B(z)X(z)+C_x(z)-A(z)Y(z)'}, ...
        {['X(z)=' afficherZ(X)],['C_y(z)=' cyText], ...
         [cyText '=' afficher(required)]},conditions)];
    return
end
assert(strcmp(goal,'entree') && isempty(inputSignal),'Laisser x[n] inconnu lorsque l’entrée est recherchée.');
values=sym(zeros(1,order)); seen=false(1,order);
for k=1:numel(initial)
    token=regexp(initial{k},'^y\[-(\d+)\]=(.+)$','tokens','once');
    idx=str2double(token{1});
    assert(idx>=1 && idx<=order && ~seen(idx),'Indice y[-k] invalide ou donné deux fois.');
    values(idx)=expressionRationnelleZ(token{2});
    assert(~any(has(values(idx),[z q sym('n')])),'Indiquer une valeur initiale constante.');
    seen(idx)=true;
end
assert(atRest || all(seen),'Indiquer repos ou toutes les conditions initiales de y.');
assert(~isAlways(B==0,'Unknown','false'),'L’entrée ne peut pas être déterminée, car son coefficient de transfert est nul.');
Cy=correctionRetards(a,values,q);
Xq=simplifyFraction((AY+Cy-Cx)/B);
X=subs(Xq,q,1/z);
[N,D]=numden(X);
assert(polynomialDegree(N,z)<=polynomialDegree(D,z),'La sortie imposée exigerait une entrée avant n=0 avec le passé indiqué.');
[steps,branch]=inverseZ(X,info,true,['X(z)=' char(X)]);
formula=['X(z)=' afficher(Xq)];
answer=['x[n]=' branch.formula ',\quad n\ge 0'];
S.answers=[{answer,formula} S.answers];
S.X=X;
S.copy=['x[n]=' branch.copy];
S.branches=branch;
S.sequenceName='x[n]';
S.n=0:12;
if ~isempty(info.plotRange)
    bounds=str2double(split(info.plotRange,','));
    assert(numel(bounds)==2 && all(isfinite(bounds)) && max(0,ceil(bounds(1)))<=floor(bounds(2)), ...
        'Donner un intervalle contenant un indice n ≥ 0.');
    S.n=max(0,ceil(bounds(1))):floor(bounds(2));
end
S.rows=[S.rows etapeCalcul('Isolation de l’entrée', ...
    {'X(z)=\bigl(A(z)Y(z)+C_y(z)-C_x(z)\bigr)/B(z)'}, ...
    {['C_y(z)=' afficher(Cy)]},{formula}) steps {{'eq',answer}}];
end

function [X,rows]=suiteImposee(signal,info,afficher)
signal=regexprep(strrep(signal,'δ','delta'),'([\d)])((?:u|dirac|delta)\[)','$1*$2');
[X,rows,branch]=directeZ(signal,info,afficher);
assert(branch.includesInfinity,'Indiquer une suite pour n ≥ 0, sans avance.');
end

function correction=correctionRetards(coefficients,history,q)
correction=sym(0);
for k=1:numel(history)
    correction=correction+coefficients(k+1)*sum(history(1:k).*q.^(k-(1:k)));
end
end

function [a,b]=lireModele(sides)
expression=['(' sides{1} ')-(' sides{2} ')'];
expression=regexprep(expression,'([\d)])([xy]\[)','$1*$2');
[first,last,terms]=regexp(expression,'(?<!\w)[xy]\[n(?:-\d+)?\]','start','end','match');
assert(~isempty(terms),'Utiliser x[n], y[n] et leurs retards entiers.');
delays=zeros(size(terms)); output=false(size(terms)); names=cell(size(terms));
for k=numel(terms):-1:1
    term=terms{k};
    output(k)=term(1)=='y';
    delay=regexp(term,'-(\d+)','tokens','once');
    if ~isempty(delay), delays(k)=str2double(delay{1}); end
    assert(delays(k)<=1000,'Utiliser des retards de 0 à 1000.');
    names{k}=sprintf('appRetard%s%d',upper(term(1)),delays(k));
    expression=[expression(1:first(k)-1) '(' names{k} ')' expression(last(k)+1:end)];
end
assert(any(output) && ~contains(expression,'['),'Saisir des indices n ou n-k pour les termes en x et en y.');
[~,indices]=unique(names,'stable');
vars=cellfun(@sym,names(indices));
[coefficients,remainder]=equationsToMatrix(expressionRationnelleZ(expression)==0,vars);
assert(isAlways(remainder==0,'Unknown','false') && ...
    ~any(ismember(symvar(coefficients),[vars sym('n') sym('z') sym('q')])), ...
    'Utiliser une équation linéaire à coefficients constants, avec les termes en x et en y.');
a=sym(zeros(1,1+max([0 delays(output)])));
b=sym(zeros(1,1+max([0 delays(~output)])));
for k=1:numel(indices)
    at=indices(k);
    if output(at), a(delays(at)+1)=coefficients(k);
    else, b(delays(at)+1)=-coefficients(k); end
end
assert(isAlways(a(1)~=0,'Unknown','false'),'Le coefficient de y[n] doit être non nul.');
b=b/a(1); a=a/a(1);
a=a(1:find(~isAlways(a==0,'Unknown','false'),1,'last'));
b=b(1:max([1 find(~isAlways(b==0,'Unknown','false'),1,'last')]));
end

function [formula,copy]=equationNormalisee(a,b)
coefficients=[b -a(2:end)];
delays=[0:numel(b)-1 1:numel(a)-1];
signals=[repmat('x',size(b)) repmat('y',1,numel(a)-1)];
terms={}; plain={};
for k=1:numel(coefficients)
    coeff=coefficients(k);
    if isAlways(coeff==0,'Unknown','false'), continue; end
    index='n';
    if delays(k)>0, index=sprintf('n-%d',delays(k)); end
    item=[signals(k) '[' index ']'];
    signText='+';
    if isAlways(imag(coeff)==0 & real(coeff)<0,'Unknown','false')
        signText='-'; coeff=-coeff;
    elseif isempty(terms)
        signText='';
    end
    factor=''; inputFactor='';
    if ~isequal(coeff,sym(1))
        factor=['\left(' latexCalcul(coeff) '\right)'];
        inputFactor=['(' char(coeff) ')*'];
    end
    terms{end+1}=[signText factor item]; %#ok<AGROW>
    plain{end+1}=[signText inputFactor item]; %#ok<AGROW>
end
if isempty(terms), terms={'0'}; plain=terms; end
formula=['y[n]=' strjoin(terms,'')];
copy=['y[n]=' strjoin(plain,'')];
end

function S=equationDifferencesZ(input,prepared)
% Résoudre une récurrence linéaire à coefficients constants pour n >= 0.
[raw,info]=optionsEnonce(input);
parts=strsplit(regexprep(strrep(raw,'−','-'),'\s+',''),';');
sides=strsplit(parts{1},'=');
assert(numel(sides)==2 && all(~cellfun(@isempty,sides)), ...
    'Saisir une équation y[n] + … = excitation.');
assert(isempty(info.support) && isempty(info.low) && isempty(info.high) && isempty(info.conditions), ...
    'Cette opération utilise la transformée unilatérale pour n ≥ 0.');
for parameter=info.parameters
    kv=strsplit(parameter{1},'=');
    assert(numel(kv)==2 && isvarname(kv{1}) && ~ismember(kv{1},{'n','z','q','y'}), ...
        'Paramètre invalide.');
    parts=regexprep(parts,['\<' kv{1} '\>'],['(' kv{2} ')']);
end
sides=strsplit(parts{1},'=');
q=sym('q'); z=sym('z'); n=sym('n');
afficher=@(expr) fractionZParPuissances(expr,q,true);
afficherZ=@(expr) afficher(subs(expr,z,1/q));
if nargin<2
    [coefficients,order]=lireRecurrence(sides{1},[n z q]);
else
    coefficients=prepared.a; order=numel(coefficients)-1;
end
initial=lireConditions(parts(2:end),order,[n z q]);
powers=q.^(0:order);
A=sum(coefficients.*powers);
rhs=regexprep(strrep(sides{2},'δ','delta'),'([\d)])((?:u|dirac|delta)\[)','$1*$2');
assert(isempty(regexp(rhs,'\<y\[','once')), ...
    'Isoler les termes en y[n−k] à gauche et donner l’excitation à droite.');
excitationInfo=info;
excitationInfo.support='causal';
if nargin<2
    [U,excitationRows,branch]=directeZ(rhs,excitationInfo,afficherZ);
    assert(branch.includesInfinity, ...
        'Saisir une excitation définie pour n ≥ 0, avec des impulsions ou des échelons sans avance.');
else
    U=prepared.U; excitationRows=prepared.rows;
end
U=subs(U,z,1/q);

rows={{'title','Transformée en Z unilatérale'}, ...
    {'eq','Y(z)=\sum_{n=0}^{\infty}y[n]z^{-n}'}, ...
    {'eq','y[n-k]\longmapsto z^{-k}Y(z)+\sum_{j=1}^{k}z^{-(k-j)}y[-j]'}};
history=sym(0);
for k=1:order
    if isequal(coefficients(k+1),sym(0)), continue; end
    shift=['y[n-' num2str(k) ']'];
    symbols=arrayfun(@(j) sprintf('z^{%d}y[-%d]',j-k,j),1:k-1,'UniformOutput',false);
    symbols{end+1}=sprintf('y[-%d]',k);
    correction=sum(initial(1:k).*q.^(k-(1:k)));
    history=history+coefficients(k+1)*correction;
    shiftedY=sprintf('z^{-%d}Y(z)',k);
    rows{end+1}={'eq',[shift '\longmapsto ' shiftedY '+' strjoin(symbols,'+') ...
        '=' shiftedY '+\left(' afficher(correction) '\right)']};
end
if order>0
    conditions=arrayfun(@(j)['y[-' num2str(j) ']=' latexCalcul(initial(j))],1:order,'UniformOutput',false);
    rows=[rows(1:3) {{'eq',strjoin(conditions,',\\quad ')}} rows(4:end)];
end
Yq=simplifyFraction((U-history)/A);
Y=subs(Yq,q,1/z);
formula=['Y(z)=' afficher(Yq)];
rows=[rows {{'title','Transformée de l’excitation'}} excitationRows ...
    {{'eq',['U(z)=' afficher(U)]}, {'title','Isolement de Y(z)'}, ...
    {'eq',['\left(' afficher(A) '\right)Y(z)+\left(' afficher(history) '\right)=' afficher(U)]}, ...
    {'eq',formula}}];
[invRows,solution]=inverseZ(Y,excitationInfo,true);
answer=['y[n]=' solution.formula ',\quad n\ge 0'];
rows=[rows invRows {{'title','Solution pour n ≥ 0'}, {'eq',answer}}];
answers={answer,formula};
S=struct('Y',Y,'rows',{rows},'answers',{answers}, ...
    'copy',['y[n]=' solution.copy],'branches',solution,'n',0:12, ...
    'sequenceName','y[n]');
if ~isempty(info.plotRange)
    bounds=str2double(split(info.plotRange,','));
    assert(numel(bounds)==2 && all(isfinite(bounds)) && max(0,ceil(bounds(1)))<=floor(bounds(2)), ...
        'Donner un intervalle contenant un indice n ≥ 0.');
    S.n=max(0,ceil(bounds(1))):floor(bounds(2));
end
end

function [coefficients,order]=lireRecurrence(lhs,reserved)
lhs=regexprep(lhs,'([\d)])(y\[)','$1*$2');
pattern='(?<!\w)y\[n(?:-(\d+))?\]';
[terms,start,finish]=regexp(lhs,pattern,'match','start','end');
assert(~isempty(terms),'Indiquer les termes de sortie sous la forme y[n] ou y[n-k].');
delays=zeros(1,numel(terms));
for i=1:numel(terms)
    token=regexp(terms{i},'-(\d+)','tokens','once');
    if ~isempty(token), delays(i)=str2double(token{1}); end
end
indices=unique(delays);
order=max(indices);
assert(isfinite(order) && order<=1000,'Utiliser des retards entiers de 0 à 1000.');
names=arrayfun(@(k)sprintf('retardY%d',k),indices,'UniformOutput',false);
variables=cellfun(@sym,names);
for i=numel(terms):-1:1
    name=names{indices==delays(i)};
    lhs=[lhs(1:start(i)-1) '(' name ')' lhs(finish(i)+1:end)];
end
assert(~contains(lhs,'['),'La sortie doit utiliser des retards entiers non négatifs.');
expression=expressionRationnelleZ(lhs);
values=simplify(jacobian(expression,variables));
assert(isAlways(simplify(expression-sum(values.*variables))==0,'Unknown','false') && ...
    ~any(ismember(symvar(values),[variables reserved])), ...
    'Utiliser une récurrence linéaire homogène à gauche avec des coefficients constants.');
coefficients=sym(zeros(1,order+1));
coefficients(indices+1)=values;
assert(isAlways(coefficients(1)~=0,'Unknown','false'), ...
    'Le coefficient de y[n] doit être non nul. Donner sa valeur si nécessaire.');
last=find(~isAlways(coefficients==0,'Unknown','false'),1,'last');
order=last-1; coefficients=coefficients(1:last);
end

function initial=lireConditions(parts,order,reserved)
initial=sym(zeros(1,order));
given=false(1,order);
for k=1:numel(parts)
    tokens=regexp(parts{k},'^y\[-(\d+)\]=(.+)$','tokens','once');
    assert(~isempty(tokens),'Saisir chaque condition sous la forme y[-1]=valeur.');
    delay=str2double(tokens{1});
    assert(delay>=1,'Les conditions portent sur des indices strictement négatifs.');
    assert(delay<=order,'La condition y[-%d] dépasse l’ordre %d de la récurrence.',delay,order);
    assert(~given(delay),'La condition y[-%d] figure deux fois.',delay);
    value=expressionRationnelleZ(tokens{2});
    assert(isscalar(value) && ~any(ismember(symvar(value),reserved)), ...
        'Une condition initiale doit être une valeur constante.');
    initial(delay)=value; given(delay)=true;
end
missing=find(~given,1);
assert(isempty(missing),'Préciser la condition initiale y[-%d], même si sa valeur est nulle.',missing);
end

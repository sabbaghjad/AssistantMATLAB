function S=fonctionTransfert(input,notion,goal)
% Relation entrée-sortie d'un système LTI, au repos initial.
if nargin<3, goal='transfert'; end
[parts,info,v,cleanup]=donneesOperationTransformee(input,notion);
letter=char(v);
switch goal
    case 'transfert', result='H'; expected='YX'; multiply=false;
    case 'entree', result='X'; expected='YH'; multiply=false;
    case 'sortie', result='Y'; expected='HX'; multiply=true;
    case 'inverse', result='H_i'; expected='H'; multiply=false;
    otherwise, error('Calcul de fonction de transfert inconnu.');
end
assert(numel(parts)==numel(expected) && all(~cellfun(@isempty,parts)), ...
    'Renseigner toutes les expressions demandées.');
actual=repmat(' ',size(expected));
for k=1:numel(parts)
    pair=regexp(parts{k},['^([HXY])\s*\(\s*' letter '\s*\)\s*=\s*(.+)$'],'tokens','once','ignorecase');
    if ~isempty(pair), actual(k)=upper(pair{1}); parts{k}=pair{2}; end
end
named=actual(actual~=' ');
assert(all(ismember(named,expected)) && numel(unique(named))==numel(named), ...
    'Les expressions nommées doivent correspondre aux champs du calcul.');
actual(actual==' ')=expected(~ismember(expected,named));
signal=struct;
time='t'; if strcmp(notion,'Z'), time='n'; end
for k=1:numel(parts)
    E=expressionRationnelleZ(parts{k});
    assert(isscalar(E) && ~has(E,sym(time)),'Saisir les transformées scalaires en %s.',letter);
    signal.(actual(k))=E;
end
name=@(symbol) [symbol '(' letter ')'];
if numel(expected)==1
    N=sym(1); D=signal.H; num='1'; den=name('H');
else
    N=signal.(expected(1)); D=signal.(expected(2));
    num=name(expected(1)); den=name(expected(2));
end
if multiply
    value=simplifyFraction(N*D);
    property=[num den]; substitution=['\left(' latexCalcul(N) '\right)\left(' latexCalcul(D) '\right)'];
else
    assert(~isAlways(D==0,'Unknown','false'),'%s doit être non identiquement nulle.',den);
    value=simplifyFraction(N/D);
    property=['\frac{' num '}{' den '}'];
    substitution=['\frac{' latexCalcul(N) '}{' latexCalcul(D) '}'];
end
label=name(result); answer=[label '=' latexCalcul(value)];
if strcmp(goal,'inverse'), copyName=name('H'); else, copyName=label; end
S=struct('value',value,'rows',{{}},'answers',{{answer}},'copy',[copyName '=' char(value)],'branches',[]);
for k=1:numel(info.conditions)
    S.rows{end+1}={'eq',latexCalcul(info.symbolicConditions(k))};
    S.copy=[S.copy '; condition=' info.conditions{k}];
end
if numel(expected)>1, S.rows{end+1}={'text','Système LTI au repos initial.'}; end
S.rows(end+1:end+2)={{'eq',[label '=' property '=' substitution]},{'eq',answer}};
specified=~isempty([info.support info.low info.high info.stability]);
try
    R=racinesLaplace(value,v,false,true);
catch err
    if specified || ~contains(err.message,'Les racines du polynôme'), rethrow(err); end
    ajouter('\text{RdC non déterminée : pôles non certifiés.}');
    return
end
if ~R.rational
    assert(~strcmp(goal,'inverse'),'Le système inverse est pris en charge pour les fonctions de transfert rationnelles.');
    ajouter('\text{RdC non déterminée pour cette expression.}');
    return
end
try
    B=regionsOperationTransformee(R,v,info);
catch err
    if specified || ~(contains(err.message,'ordre des frontières') || contains(err.message,'à l’origine')), rethrow(err); end
    ajouter('\text{Préciser le support, la RdC ou les conditions sur les paramètres.}');
    return
end
assert(~isempty(B),'Aucune RdC compatible avec les données du résultat.');
S.branches=B;
system=ismember(goal,{'transfert','inverse'});
if numel(B)==1
    ajouter(['\mathrm{RdC}\quad ' B.displayLabel]);
    if specified
        S.copy=[S.copy '; rocMin=' char(B.bounds(1)) '; rocMax=' char(B.bounds(2))];
    end
elseif ~specified && ~system
    ajouter('\text{Plusieurs RdC possibles. Préciser le support ou les bornes pour choisir.}');
end
if system || specified || numel(B)==1
    for k=1:numel(B)
        if system, verdict=etatStabilite(B(k).stable);
        elseif B(k).onAxis, verdict='Lieu fréquentiel inclus';
        else, verdict=''; end
        if numel(B)>1
            ajouter([B(k).displayLabel '\quad\text{' verdict '}']);
        elseif ~isempty(verdict)
            ajouter(['\text{' verdict '}']);
        end
    end
end

    function ajouter(eq)
        S.answers{end+1}=eq; S.rows{end+1}={'eq',eq};
    end
end

function result=etatStabilite(stable)
if isempty(stable), result='Stabilité BIBO conditionnelle';
elseif stable, result='Stable BIBO';
else, result='Instable BIBO';
end
end

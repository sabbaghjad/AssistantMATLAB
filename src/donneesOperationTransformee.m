function [parts,info,v,cleanup]=donneesOperationTransformee(input,notion)
% Préparer uniquement les options communes aux nouveaux calculs Z et Laplace.
if strcmp(notion,'Z'), letter='z'; time='n'; else, letter='s'; time='t'; end
v=sym(letter);
[raw,info]=optionsEnonce(input);
parts=strtrim(strsplit(raw,';','CollapseDelimiters',false));
info.stability='';
for k=numel(parts):-1:1
    token=lower(parts{k});
    if ismember(token,{'stable','instable'})
        assert(isempty(info.stability),'Indiquer une seule contrainte de stabilité.');
        info.stability=token;
        parts(k)=[];
    end
end
info.support=lower(regexprep(info.support,'\s+',''));
if ismember(info.support,{'causale','n>=0','t>=0','t≥0'}), info.support='causal'; end
if ismember(info.support,{'anticausale','n<0','n<=-1','n<=0','t<=0','t≤0'}), info.support='anticausal'; end
if ismember(info.support,{'bilatéral','bilatérale','bilaterale'}), info.support='bilateral'; end
assert(ismember(info.support,{'','causal','anticausal','bilateral'}),'Support inconnu.');
for k=1:numel(info.parameters)
    kv=regexp(info.parameters{k},'^\s*([A-Za-z]\w*)\s*=\s*(.+)$','tokens','once');
    assert(~isempty(kv) && ~ismember(kv{1},{letter,time,'q','i','j','pi'}),'Paramètre invalide.');
    pattern=['\<' kv{1} '\>']; value=['(' kv{2} ')'];
    parts=regexprep(parts,pattern,value);
    info.low=regexprep(info.low,pattern,value);
    info.high=regexprep(info.high,pattern,value);
    info.conditions=regexprep(info.conditions,pattern,value);
end
if strcmp(notion,'Z'), parts=regexprep(parts,'\<q\>','(1/z)'); end
conditions=sym([]);
for k=1:numel(info.conditions)
    assert(~isempty(regexp(info.conditions{k},'<=|>=|==|~=|<|>','once')), ...
        'Saisir une relation sur les paramètres, par exemple a>0.');
    c=expressionRationnelleZ(info.conditions{k});
    assert(isscalar(c) && ~any(has(c,[v sym(time)])), ...
        'Une condition scalaire doit porter sur les paramètres.');
    conditions(end+1)=c;
end
info.symbolicConditions=conditions;
variables=union(v,symvar(conditions));
original=assumptions(variables);
cleanup=onCleanup(@() restaurer(variables,original));
assume(v,'clear');
for c=conditions
    assert(~isAlways(~c,'Unknown','false'),'Les conditions sur les paramètres sont incompatibles.');
    if ~isempty(symvar(c)), assumeAlso(c); end
end
end

function restaurer(variables,original)
for variable=reshape(variables,1,[]), assume(variable,'clear'); end
if ~isempty(original), assumeAlso(original); end
end

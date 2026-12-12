function branches=regionsOperationTransformee(R,v,info)
% Régions maximales d'une fraction réduite. Les comparaisons restent exactes.
discrete=strcmp(char(v),'z');
left=-sym(inf); right=sym(inf); axisValue=sym(0);
positions=real(R.poles); zero=true;
if discrete
    left=sym(0); axisValue=sym(1);
    positions=abs(R.poles);
    atZero=isAlways(positions==0,'Unknown','false');
    zero=~any(atZero);
    positions=positions(~atZero);
    if ~strcmp(info.support,'causal')
        assert(all(isAlways(positions>0,'Unknown','false')), ...
            'Préciser si les pôles symboliques peuvent se trouver à l’origine.');
    end
end
loWanted=borne(info.low,v); hiWanted=borne(info.high,v);
if isempty(positions)
    bounds=[left right];
elseif strcmp(info.support,'causal') || isequal(hiWanted,right)
    bounds=[max(positions) right];
elseif strcmp(info.support,'anticausal') || isequal(loWanted,left)
    bounds=[left min(positions)];
else
    edges=reshape(sym([]),1,0);
    for value=reshape(positions,1,[])
        if any(isAlways(edges==value,'Unknown','false')), continue; end
        less=isAlways(edges<value,'Unknown','false');
        greater=isAlways(edges>value,'Unknown','false');
        assert(all(less | greater), ...
            'Préciser l’ordre des frontières avec des conditions sur les paramètres ou choisir un support unilatéral.');
        index=1+nnz(less);
        edges=[edges(1:index-1) value edges(index:end)];
    end
    edges=[left edges right];
    bounds=flipud([edges(1:end-1).' edges(2:end).']);
end
branches=struct('bounds',{},'displayLabel',{},'selectorLabel',{}, ...
    'expression',{},'causality',{},'stable',{},'onAxis',{});
for k=1:size(bounds,1)
    lo=bounds(k,1); hi=bounds(k,2);
    if ~matches(loWanted,lo) || ~matches(hiWanted,hi), continue; end
    outside=isequal(hi,right); inside=isequal(lo,left);
    causal=outside && (~discrete || ~R.improper);
    anti=inside && zero;
    if causal && anti
        support='causal';
        if strcmp(info.support,'anticausal'), support='anticausal'; end
    elseif causal, support='causal';
    elseif anti, support='anticausal';
    else, support='bilateral';
    end
    if ~isempty(info.support) && ~strcmp(info.support,support), continue; end
    includes=lo<axisValue & hi>axisValue;
    onAxis=isAlways(includes,'Unknown','false');
    stable=[];
    if ~discrete && R.improper, stable=false;
    elseif onAxis, stable=true;
    elseif isAlways(~includes,'Unknown','false'), stable=false;
    end
    if (strcmp(info.stability,'stable') && isequal(stable,false)) || ...
            (strcmp(info.stability,'instable') && isequal(stable,true)), continue; end
    if discrete
        Z=brancheZ(lo,hi,zero,~R.improper);
        label=Z.displayLabel;
        selector=['RdC ' char(lo) ' < |z| < ' char(hi)];
    else
        [label,selector]=etiquetteRegionLaplace([lo hi]);
    end
    branches(end+1)=struct('bounds',[lo hi],'displayLabel',label,'selectorLabel',selector, ...
        'expression',sym([]),'causality',support,'stable',stable, ...
        'onAxis',onAxis);
end
end

function value=borne(raw,v)
value=sym([]);
if isempty(raw), return; end
value=expressionRationnelleZ(raw);
assert(isscalar(value) && ~has(value,v) && ...
    (isequal(value,sym(inf)) || isequal(value,-sym(inf)) || isAlways(imag(value)==0,'Unknown','false')), ...
    'Une borne de RdC doit être réelle et indépendante de la variable de transformation.');
end

function yes=matches(wanted,value)
yes=isempty(wanted) || isequal(wanted,value) || isAlways(wanted==value,'Unknown','false');
end

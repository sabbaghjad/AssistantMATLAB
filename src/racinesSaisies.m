function [poles,zeros,G,count,originalP,originalZ]=racinesSaisies(rawP,rawZ,rawG,forbidden)
% Listes exactes et annulations une occurrence à la fois.
poles=lireListe(rawP); zeros=lireListe(rawZ);
G=sym('G');
if ~isempty(rawG), G=expressionRationnelleZ(rawG); end
assert(isscalar(G) && ~any(has(G,forbidden)), ...
    'Le gain doit être scalaire et indépendant de la variable de transformation.');
if isempty(symvar(G)), assert(isfinite(double(G)),'Le gain doit être fini.'); end
assert(isempty([poles zeros]) || ~any(has([poles zeros],forbidden),'all'), ...
    'Les racines doivent être indépendantes de la variable de transformation.');
originalP=poles; originalZ=zeros;
count=0;
for k=numel(poles):-1:1
    if isempty(zeros), break; end
    j=find(isAlways(zeros==poles(k),'Unknown','false'),1);
    if isempty(j), continue; end
    poles(k)=[]; zeros(j)=[]; count=count+1;
end
if isAlways(G==0,'Unknown','false')
    poles=reshape(sym([]),1,0); zeros=poles;
end
end

function values=lireListe(raw)
values=reshape(sym([]),1,0);
if isempty(raw), return; end
for token=strsplit(raw,',')
    value=expressionRationnelleZ(strtrim(token{1}));
    assert(isscalar(value),'Chaque coordonnée doit être scalaire.');
    if isempty(symvar(value)), assert(isfinite(double(value)),'Coordonnée non finie.'); end
    values(end+1)=value;
end
end

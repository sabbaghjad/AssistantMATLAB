function [R,zeroMultiplicity]=racinesLaplace(X,s,entire,polesOnly)
% Calculer les racines isolées et les familles dues à une exponentielle.
if nargin<4, polesOnly=false; end
[N,D]=numden(X);
R=struct('poles',sym([]),'zeros',sym([]),'multiplicity',[], ...
    'polesKnown',true,'zerosKnown',true,'rational',false,'improper',false, ...
    'family',sym([]),'excluded',sym([]),'infiniteZeros',0);
dN=degre(N,s); dD=degre(D,s);
R.rational=isfinite(dN) && isfinite(dD);
if polesOnly && ~R.rational
    zeroMultiplicity=[];
    R.polesKnown=false;
    return
end
[reducedN,changedN]=retirerExponentielle(N,s);
[reducedD,changedD]=retirerExponentielle(D,s);
N=reducedN; D=reducedD;
if changedN, dN=degre(N,s); end
if changedD, dD=degre(D,s); end
if R.rational
    R.improper=dN>dD;
    if polesOnly, R.strictlyProper=dN<dD || isequal(N,sym(0)); end
    if ~isequal(N,sym(0)), R.infiniteZeros=max(0,dD-dN); end
end
if isfinite(dD)
    [R.poles,R.multiplicity]=racinesPolynomiales(D,s,dD);
elseif ~entire
    R.polesKnown=false;
end
if polesOnly
    zeroMultiplicity=[];
elseif isfinite(dN)
    [R.zeros,zeroMultiplicity]=racinesPolynomiales(N,s,dN);
else
    zeroMultiplicity=[];
    R.family=familleExponentielle(N,s);
    R.zerosKnown=~isempty(R.family);
end
if entire && ~isempty(R.poles)
    % Une transformée de support borné est entière. Aux points où la
    % fraction affiche 0/0, comparer les ordres avant de retenir un zéro.
    for k=1:numel(R.poles)
        p=R.poles(k);
        order=R.multiplicity(k);
        value=simplify(subs(diff(N,s,order),s,p));
        if ~isempty(R.family)
            if ~isAlways(value==0,'Unknown','false')
                R.excluded(end+1)=p;
                R.zeros=R.zeros(~isAlways(R.zeros==p,'Unknown','false'));
            end
        elseif isAlways(value==0,'Unknown','false') && R.zerosKnown
            R.zeros=unique([R.zeros,p]);
        end
    end
    R.poles=sym([]); R.multiplicity=[];
end
end

function d=degre(P,s)
if isequal(P,sym(0)), d=0; return; end
try
    [coeff,powers]=coeffs(P,s);
    d=inf;
    if any(has(coeff,s),'all'), return; end
    degrees=double(polynomialDegree(powers,s));
    if all(isfinite(degrees),'all'), d=max(degrees); end
catch
    d=inf;
end
end

function [out,changed]=retirerExponentielle(P,s)
% Un facteur exponentiel de s est entier et ne s’annule jamais.
factors={P};
if isSymType(P,'times'), factors=children(P); end
keep=cellfun(@(factor) ~isSymType(factor,'exp') || ~has(factor,s),factors);
changed=~all(keep);
out=P;
if changed, out=prod([sym(1) factors{keep}]); end
end

function [rootsP,multiplicity]=racinesPolynomiales(P,s,d)
rootsP=sym([]); multiplicity=[];
if d==0, return; end
rootsP=reshape(unique(solve(P==0,s,'MaxDegree',4)),1,[]);
multiplicity=ones(size(rootsP));
if numel(rootsP)==d, return; end
for k=1:numel(rootsP)
    while multiplicity(k)<d && isAlways(subs(diff(P,s,multiplicity(k)),s,rootsP(k))==0,'Unknown','false')
        multiplicity(k)=multiplicity(k)+1;
    end
end
assert(sum(multiplicity)==d,'Les racines du polynôme ne peuvent pas toutes être déterminées.');
end

function family=familleExponentielle(N,s)
% A exp(bs) + B exp(cs) = 0, avec A et B indépendants de s.
N=expand(N);
family=sym([]);
if ~isSymType(N,'plus'), return; end
parts=children(N);
if numel(parts)~=2, return; end
slopes=sym(zeros(1,2)); gains=slopes;
for k=1:2
    nodes=findSymType(parts{k},'exp');
    for node=reshape(nodes,1,[])
        arg=children(node);
        slopes(k)=slopes(k)+diff(arg{1},s);
    end
    gains(k)=simplify(parts{k}/exp(slopes(k)*s));
end
difference=simplify(slopes(2)-slopes(1));
if any(has([difference gains],s)) || isAlways(difference==0,'Unknown','false'), return; end
family=[simplify(log(simplify(-gains(1)/gains(2)))/difference), ...
    simplify(2*pi*sym(1i)/difference)];
end

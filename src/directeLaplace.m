function [X,bounds,rows,x,side]=directeLaplace(x,t,s,support)
% Découper le support pour déterminer la RdC à partir des queues du signal.
if ~isempty(support)
    if strcmp(support,'causal'), gate=heaviside(t);
    elseif strcmp(support,'anticausal'), gate=heaviside(-t);
    else, error('Indiquer le support bilatéral directement dans le signal.'); end
    if ~has(x,gate)
        assert(isempty(findSymType(x,'dirac')), ...
            'Indiquer le support du Dirac dans le signal.');
        x=x*gate;
    end
end
x=expand(x);
rows={}; contributions=0; diracShown=false; X=sym(0); bounds=[-sym(inf),sym(inf)];
regular=sym(0); negative=(sym(0)<0); positive=negative;
for term=termes(x)
    impulses=findSymType(term,'dirac');
    if isempty(impulses)
        regular=regular+term;
        continue
    end
    assert(isscalar(impulses),'Un produit de Dirac ne définit pas un signal pris en charge.');
    args=children(impulses);
    assert(numel(args)==1,'La transformée directe prend en charge les Dirac sans dérivation.');
    [slope,point]=affine(args{1},t);
    coefficient=simplify(subs(term/impulses,t,point)/abs(slope));
    if vrai(coefficient==0), continue; end
    negative=negative | (point<0); positive=positive | (point>0);
    F=coefficient*exp(-s*point);
    application=transition(coefficient*dirac(t-point),F);
    if ~diracShown
        rows=[rows etapeLaplace('dirac',{}, {})]; %#ok<AGROW>
        diracShown=true;
    end
    if vrai(point==0)
        rows{end+1}={'eq',application}; %#ok<AGROW>
    else
        rows=[rows etapeLaplace('decalage',{['t_0=' latexCalcul(point)]}, {application})]; %#ok<AGROW>
    end
    contributions=contributions+1;
    X=X+F;
end
gates=reshape(findSymType(regular,'heaviside'),1,[]);
absolute=reshape(findSymType(regular,'abs'),1,[]);
nodes=[gates absolute];
points=sym([]); slopes=sym(zeros(size(nodes))); centers=slopes;
for j=1:numel(nodes)
    args=children(nodes(j));
    if ~has(args{1},t), continue; end
    [slopes(j),centers(j)]=affine(args{1},t);
    points=inserer(points,centers(j));
end
edges=[-sym(inf),points,sym(inf)];
for k=1:numel(edges)-1
    lo=edges(k); hi=edges(k+1);
    y=regular;
    for j=1:numel(nodes)
        if isequal(slopes(j),sym(0)), continue; end
        argumentPositive=vrai(lo>=centers(j)) == vrai(slopes(j)>0);
        if j<=numel(gates)
            value=sym(argumentPositive);
        else
            args=children(nodes(j));
            value=(2*argumentPositive-1)*args{1};
        end
        y=subs(y,nodes(j),value);
    end
    y=simplify(expand(y));
    if vrai(y==0), continue; end
    negative=negative | (lo<0); positive=positive | (hi>0);
    contributions=contributions+1;
    if isequal(lo,-sym(inf)) && isequal(hi,sym(inf))
        % Deux queues distinctes, même sans échelon explicite.
        [right,rateR,r1]=demiSignal(y,t,s,sym(0),1);
        [left,rateL,r2]=demiSignal(y,t,s,sym(0),-1);
        X=X+right+left; rows=[rows r1 r2]; %#ok<AGROW>
        bounds=[rateR,-rateL];
        contributions=contributions+1;
    elseif isequal(lo,-sym(inf))
        [F,rate,details]=demiSignal(y,t,s,hi,-1);
        X=X+F; bounds(2)=-rate;
        rows=[rows details]; %#ok<AGROW>
    else
        [F,rate,details]=demiSignal(y,t,s,lo,1);
        if isequal(hi,sym(inf))
            bounds(1)=rate;
        else
            [G,~,last]=demiSignal(y,t,s,hi,1);
            details=[details last];
            F=simplifyFraction(F-G);
            details=[details etapeLaplace('linearite',{}, ...
                {transition(y*(heaviside(t-lo)-heaviside(t-hi)),F)})];
        end
        X=X+F;
        rows=[rows details]; %#ok<AGROW>
    end
end
assert(~vrai(bounds(1)>=bounds(2)),'La transformée de Laplace bilatérale ne converge pour aucune valeur de s.');
X=simplifyFraction(simplify(X));
side='indéterminée';
if vrai(~negative), side='causal';
elseif vrai(~positive), side='anticausal';
elseif vrai(negative & positive), side='bilatéral'; end
if contributions>1
    rows=[rows etapeLaplace('linearite',{}, {transition(x,X)})];
end
end

function [F,rate,rows]=demiSignal(y,t,s,center,direction)
g=simplify(expand(subs(y,t,center+direction*t)));
[base,rate,rows]=transformerDroite(g,t,s);
F=base;
if direction<0
    F=subs(F,s,-s);
    rows=[rows etapeLaplace('inversion',{}, {transition(subs(g,t,-t)*heaviside(-t),F)})];
end
if ~vrai(center==0)
    F=exp(-s*center)*F;
    rows=[rows etapeLaplace('decalage',{['t_0=' latexCalcul(center)]}, ...
        {transition(y*heaviside(direction*(t-center)),F)})];
end
end

function [F,rate,rows]=transformerDroite(y,t,s)
% Les sinus simples conservent leur paire du cours.
waves=[reshape(findSymType(y,'sin'),1,[]) reshape(findSymType(y,'cos'),1,[])];
if isscalar(waves)
    wave=waves(1);
    arg=children(wave); omega=diff(arg{1},t);
    amplitude=simplify(y/wave);
    [coeff,p,ok]=formeExponentielle(amplitude,t);
    if ok && ~has(coeff,t) && ~has(omega,t) && vrai(arg{1}==omega*t) ...
            && vrai(imag(omega)==0)
        id='sinus'; numerator=omega;
        if isSymType(wave,'cos'), id='cosinus'; numerator=s-p; end
        if ~vrai(p==0), id=[id 'A']; end
        F=coeff*numerator/((s-p)^2+omega^2); rate=real(p);
        rows=etapeLaplace(id,{['\omega_0=' latexCalcul(omega) ',\quad a=' latexCalcul(-p)]}, ...
            {transition(y*heaviside(t),F)});
        return
    end
end
F=sym(0); rate=-sym(inf); rows={};
for term=termes(expand(rewrite(y,'exp')))
    [poly,p,ok]=formeExponentielle(term,t);
    assert(ok,'Signal attendu : somme de polynômes, exponentielles ou sinus, avec support par échelons.');
    try
        [coeff,powers]=coeffs(poly,t);
    catch
        error('L’amplitude de chaque exponentielle doit être polynomiale en t.');
    end
    assert(~has(coeff,t),'L’amplitude de chaque exponentielle doit être polynomiale en t.');
    for j=1:numel(powers)
        n=double(polynomialDegree(powers(j),t));
        assert(isfinite(n) && n>=0,'L’amplitude doit être polynomiale en t.');
        if vrai(coeff(j)==0), continue; end
        T=coeff(j)*factorial(sym(n))/(s-p)^(n+1);
        id='exponentielleP';
        if n==0
            id='exponentielle';
            if vrai(p==0), id='echelon'; end
        end
        if n>1
            rows=[rows etapeLaplace('ponderee',{['n=' num2str(n)]}, {})]; %#ok<AGROW>
        end
        rows=[rows etapeLaplace(id,{['C=' latexCalcul(coeff(j)) ',\quad a=' latexCalcul(-p)]}, ...
            {transition(coeff(j)*powers(j)*exp(p*t)*heaviside(t),T)})]; %#ok<AGROW>
        F=F+T;
        rate=simplify(max(rate,real(p)));
    end
end
end

function [coefficient,rate,ok]=formeExponentielle(term,t)
coefficient=term; rate=sym(0); ok=true;
factors=termes(term,'times');
for f=factors
    if ~isSymType(f,'exp'), continue; end
    c=children(f); exponent=c{1};
    p=simplify(diff(exponent,t));
    if has(p,t), ok=false; return; end
    coefficient=simplify(coefficient/f*exp(subs(exponent,t,0)));
    rate=rate+p;
end
end

function [slope,point]=affine(arg,t)
slope=simplify(diff(arg,t));
assert(~has(slope,t) && (vrai(slope>0) || vrai(slope<0)), ...
    'Préciser des arguments affines réels pour u, abs et delta, avec une pente de signe connu.');
point=simplify(-subs(arg,t,0)/slope);
end

function points=inserer(points,point)
for j=1:numel(points)
    if vrai(point==points(j)), return; end
    if vrai(point<points(j))
        points=[points(1:j-1),point,points(j:end)];
        return
    end
    assert(vrai(point>points(j)),'Préciser l’ordre des bornes avec une condition, par exemple condition=T>0.');
end
points=[points,point];
end

function out=termes(expr,type)
if nargin<2, type='plus'; end
out=expr;
if isSymType(expr,type)
    parts=children(expr);
    out=[parts{:}];
end
end

function eq=transition(time,freq)
eq=[notationCours(latexCalcul(time)) '\longleftrightarrow ' notationCours(latexCalcul(freq))];
end

function yes=vrai(condition)
yes=isAlways(condition,'Unknown','false');
end

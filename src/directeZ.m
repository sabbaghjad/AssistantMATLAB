function [X,rows,B]=directeZ(raw,info,afficherZ)
if nargin<3, afficherZ=@latexCalcul; end
n=sym('n'); z=sym('z'); q=1/z;
raw=regexprep(raw,'(?i)(dirac|delta)\[','delta[');
raw=regexprep(raw,'(?i)(echelon|u)\[','u[');
assert(isempty(regexpi(raw,'(?<!\w)(u|echelon|delta|dirac)\(','once')), ...
    'En discret, saisir u[n] ou delta[n] avec des crochets.');
assert(isempty(regexp(regexprep(raw,'(?:u|delta)\[[^\[\]]+\]',''),'[\[\]]','once')), ...
    'Les crochets servent aux indices de u[n] et delta[n]. Utiliser les parenthèses pour regrouper.');
raw=retirerParenthesesExternes(raw);
depth=0; start=1; terms={}; conventionSinus=false; alternatives={};
for k=1:length(raw)
    c=raw(k);
    if any(c=='(['), depth=depth+1; elseif any(c==')]'), depth=depth-1;
    elseif depth==0 && any(c=='+-') && k>start && ~any(raw(k-1)=='^*/+-')
        if ~isempty(regexp(raw(start:k-1),'(?:\d|\.)[eE]$','once')), continue; end
        terms{end+1}=raw(start:k-1); start=k; %#ok<AGROW>
    end
end
terms{end+1}=raw(start:end);
X=sym(0); rows={}; lows=sym([]); highs=sym([]); samples={}; contributions={};
symbolicDelay=false; excludesZero=false; excludesInfinity=false;
for k=1:numel(terms)
    t=retirerParenthesesExternes(terms{k});
    impulse=regexp(t,'delta\[([^\]]+)\]','tokens','once');
    step=regexp(t,'u\[([^\]]+)\]','tokens','once');
    absolute=regexp(t,'^(.*?)\^abs\(n\)$','tokens','once');
    assert(numel(regexp(t,'(?:u|delta)\['))<=1,'Développer la somme en termes avec un seul échelon ou Dirac chacun.');
    lo=sym(0); hi=sym(inf);
    if ~isempty(impulse)
        arg=expressionRationnelleZ(impulse{1}); d=-subs(arg,n,0);
        assert(isequal(simplify(arg-n+d),sym(0)),'Argument de Dirac attendu : n−n₀.');
        if isempty(symvar(d)), assert(isAlways(d==floor(d)),'Indice entier attendu.'); end
        A=expressionRationnelleZ(regexprep(t,'delta\[[^\]]+\]','1')); A=subs(A,n,d);
        id=11;
        if isAlways(d==0,'Unknown','false'), id=10;
        elseif isAlways(d<0,'Unknown','false') || ...
                (~isAlways(d>0,'Unknown','false') && startsWith(impulse{1},'n+')), id=12; end
        F=A*z^(-d); idx=d; if id==12, idx=-d; end
        if ~isempty(symvar(d))
            symbolicDelay=true; excludesZero=excludesZero || id==11; excludesInfinity=excludesInfinity || id==12;
            rows{end+1}={'eq',[latexCalcul(idx) '\in\{1,2,\ldots\}']};
        end
        rows=[rows etapeZ(id,{['n_0=' latexCalcul(idx) ',\quad A=' latexCalcul(A)]},{[latexCalcul(A) '\delta[' latexCalcul(n-d) ']\longleftrightarrow ' afficherZ(F)]})]; %#ok<AGROW>
        samples{k}=@(v) double(A).*(v==double(d));
    elseif ~isempty(absolute)
        template=expressionRationnelleZ(regexprep(t,'abs\(n\)','radialIndex')); radial=sym('radialIndex');
        amplitude=simplify(subs(template,radial,0));
        if isequal(amplitude,sym(0)), a=sym(0);
        else, a=simplify(subs(template,radial,1)/amplitude); end
        assert(isAlways(simplify(template-amplitude*a^radial,'IgnoreAnalyticConstraints',true)==0,'Unknown','false'), ...
            'Exponentielle bilatérale attendue sous la forme A*a^abs(n).');
        lo=abs(a);
        if isequal(a,sym(0))
            F=sym(1); rows=[rows etapeZ(10,{'a=0'},{'\delta[n]\longleftrightarrow 1'})];
        else
            hi=1/abs(a);
            assert(~isAlways(lo>=hi,'Unknown','false'),'La suite bilatérale ne possède aucune RdC.');
            if ~isempty(symvar(a))
                rows{end+1}={'eq',['0<|' latexCalcul(a) '|<1']};
                if ~isAlways(abs(a)>0,'Unknown','false')
                    rows{end+1}={'text','Cas particulier a=0 : la suite vaut un Dirac pondéré et sa RdC est tout le plan z.'};
                    alternatives{end+1}=['\mathrm{Si}\ ' latexCalcul(a) '=0,\ \mathrm{le\ terme\ devient}\ ' latexCalcul(amplitude) '\delta[n]'];
                end
                if ~isAlways(abs(a)<1,'Unknown','false')
                    rows{end+1}={'text','Si |a| ≥ 1 et que l’amplitude est non nulle, la RdC est vide.'};
                    alternatives{end+1}=['\mathrm{Si}\ |' latexCalcul(a) '|\ge 1\ \mathrm{et}\ ' latexCalcul(amplitude) '\ne 0,\ \mathrm{RdC}=\varnothing'];
                end
            end
            f=1/(1-a*q); g=-1/(1-q/a); F=f+g;
            rows{end+1}={'eq',['(' latexCalcul(a) ')^{|n|}=(' latexCalcul(a) ')^nu[n]+(' latexCalcul(1/a) ')^nu[-n-1]']};
            rows=[rows etapeZ(15,{['a=' latexCalcul(a)]},{['(' latexCalcul(a) ')^nu[n]\longleftrightarrow ' afficherZ(f)]}) ...
                etapeZ(16,{['a=' latexCalcul(1/a)]},{['(' latexCalcul(1/a) ')^nu[-n-1]\longleftrightarrow -(' afficherZ(-g) ')=' afficherZ(g)]}) ...
                etapeZ(1,{'a=b=1'},{[afficherZ(f) '+' afficherZ(g) '=' afficherZ(simplify(F))]})];
        end
        if ~isequal(amplitude,sym(1))
            rows=[rows etapeZ(1,{['a=' latexCalcul(amplitude) ',\quad b=0']},{[latexCalcul(amplitude) '\left(' afficherZ(F) '\right)=' afficherZ(amplitude*F)]})];
        end
        F=amplitude*F; samples{k}=@(v) double(amplitude).*double(a).^abs(v);
    else
        if isempty(step)
            switch lower(info.support)
                case {'causal','causale','n>=0'}, arg=n;
                case {'anticausal','anticausale','n<0','n<=-1'}, arg=-n-1;
                otherwise
                    if isempty(info.support) && ~isempty(regexp(t,'(?:cos|sin)\(','once'))
                        arg=n; conventionSinus=true;
                        rows{end+1}={'text','Convention du corrigé 5.2 g : calcul pour u[n]. Sur tous les entiers, une sinusoïde non nulle a une RdC bilatérale vide.'};
                    else, error('Préciser le support de la suite ou saisir u[n−n₀].'); end
            end
            base=expressionRationnelleZ(t);
        else
            arg=expressionRationnelleZ(step{1});
            base=expressionRationnelleZ(regexprep(t,'u\[[^\]]+\]','1'));
        end
        direction=diff(arg,n);
        assert(isequal(abs(direction),sym(1)),'Échelon attendu en n−n₀ ou −n+n₀.');
        left=isequal(direction,sym(-1));
        d=-subs(arg,n,0)/direction+double(left);
        if isempty(symvar(d)), assert(isAlways(d==floor(d)),'Décalage entier attendu.'); end
        shifted=simplify(subs(base,n,n+d),'IgnoreAnalyticConstraints',true);
        [F,r,steps]=baseTransform(shifted,left,n,z,afficherZ);
        rows=[rows steps];
        if left, hi=r; else, lo=r; end
        if ~isequal(d,sym(0))
            rows=[rows etapeZ(2,{['n_0=' latexCalcul(d)]},{['z^{-(' latexCalcul(d) ')}\left(' afficherZ(F) '\right)=' afficherZ(simplify(z^(-d)*F))]})];
            F=z^(-d)*F;
        end
        samples{k}=@(v) evaluate(base,n,v,arg);
    end
    contributions{k}=afficherZ(F);
    X=X+F; lows(end+1)=lo; highs(end+1)=hi;
end
X=simplifyFraction(X);
if numel(terms)>1
    rows=[rows etapeZ(1,{['X_k(z)\in\left\{' strjoin(contributions,',') '\right\}']}, ...
        {[strjoin(contributions,'+') '=' afficherZ(X)]})];
end
lo=simplify(max(lows)); hi=simplify(min(highs));
assert(~isAlways(lo>=hi,'Unknown','false'),'Les contributions n’ont aucune RdC commune.');
if isequal(X,sym(0)), lo=sym(0); hi=sym(inf); end
% Annulation de queues de même support : la RdC peut s’élargir.
if numel(terms)>1 && isempty(setdiff(symvar(X),z))
    [~,den]=numden(X); radii=abs(solve(den==0,z)); radii=radii(isAlways(radii>0));
    if isempty(radii), lo=sym(0); hi=sym(inf);
    elseif all(isAlways(highs==inf)), lo=max(radii);
    elseif all(isAlways(lows==0)), hi=min(radii); end
end
assert(~isAlways(lo>=hi,'Unknown','false'),'Les contributions n’ont aucune RdC commune.');
zero=false; infty=false;
if symbolicDelay
    zero=~excludesZero; infty=~excludesInfinity;
else
    if isequal(lo,sym(0)), zero=isAlways(abs(limit(X,z,0,'right'))<inf,'Unknown','false'); end
    if isequal(hi,sym(inf)), infty=~isequal(abs(limit(X,z,inf)),sym(inf)); end
end
B=brancheZ(lo,hi,zero,infty);
B.conventionSinus=conventionSinus;
B.alternatives=alternatives;
B.sample=@(v) sumSamples(samples,v);
end

function expr=retirerParenthesesExternes(expr)
while startsWith(expr,'(') && endsWith(expr,')')
    depth=cumsum(double(expr=='(')-double(expr==')'));
    if any(depth(1:end-1)==0) || depth(end)~=0, break; end
    expr=expr(2:end-1);
end
end

function y=evaluate(base,n,v,arg)
sel=double(subs(arg,n,v))>=0;
y=zeros(size(v));
if any(sel), y(sel)=double(subs(base,n,v(sel))); end
end
function y=sumSamples(fs,v)
y=zeros(size(v));
for k=1:numel(fs), y=y+fs{k}(v); end
end

function [F,r,rows]=baseTransform(base,left,n,z,afficherZ)
q=1/z; rows={}; a=sym(1); poly=base;
if isequal(base,sym(0))
    F=sym(0); r=sym(0); if left, r=sym(inf); end
    rows=etapeZ(1,{'a=b=0'},{'0\longleftrightarrow 0'}); return;
end
factors=children(base);
if ~isSymType(base,'times'), factors={base}; end
for k=1:numel(factors)
    v=factors{k};
    if isSymType(v,'power')
        parts=children(v);
        if ~has(parts{1},n) && has(parts{2},n)
            slope=diff(parts{2},n);
            assert(~has(slope,n),'Exposant non linéaire.');
            a=a*parts{1}^slope;
            poly=poly/v*parts{1}^subs(parts{2},n,0);
        end
    end
end
poly=simplify(poly);
r=abs(a);
trig=[findSymType(poly,'sin') findSymType(poly,'cos')];
if ~isempty(trig)
    assert(~left && numel(trig)==1,'Sinusoïde causale simple attendue.');
    fn=trig(1); args=children(fn); angle=args{1}; w=diff(angle,n); phi=subs(angle,n,0);
    A=simplify(poly/fn); assert(~any(has([A w],n)),'Amplitude et fréquence constantes attendues.');
    C=A*cos(phi); D=-A*sin(phi);
    if isSymType(fn,'sin'), C=A*sin(phi); D=A*cos(phi); end
    denom=1-2*a*cos(w)*q+a^2*q^2;
    cosine=(1-a*cos(w)*q)/denom; sine=a*sin(w)*q/denom;
    F=C*cosine+D*sine;
    pars={['\Omega_0=' latexCalcul(w) ',\quad r=' latexCalcul(a)]};
    damp=2*~isequal(a,sym(1));
    envelope=''; if damp, envelope=['(' latexCalcul(a) ')^n']; end
    if ~isequal(C,sym(0)), rows=[rows etapeZ(19+damp,pars,{[envelope '\cos((' latexCalcul(w) ')n)u[n]\longleftrightarrow ' afficherZ(cosine)]})]; end
    if ~isequal(D,sym(0)), rows=[rows etapeZ(18+damp,pars,{[envelope '\sin((' latexCalcul(w) ')n)u[n]\longleftrightarrow ' afficherZ(sine)]})]; end
    if ~isequal([C D],sym([1 0])) && ~isequal([C D],sym([0 1]))
        rows=[rows etapeZ(1,{['a=' latexCalcul(C) ',\quad b=' latexCalcul(D)]}, ...
            {[latexCalcul(C) '\left(' afficherZ(cosine) '\right)+' latexCalcul(D) '\left(' afficherZ(sine) '\right)=' afficherZ(F)]})];
    end
    return
end
[c,m]=coeffs(expand(poly),n);
f=(1-2*left)/(1-a*q); F=sym(0);
id=15+left; if isequal(a,sym(1)), id=13+left; end
gate='u[n]'; if left, gate='u[-n-1]'; end
rows=etapeZ(id,{['a=' latexCalcul(a)]},{['(' latexCalcul(a) ')^n' gate '\longleftrightarrow ' afficherZ(f)]});
weighted=~left && ~isequal(a,sym(1)) && isequal(expand(poly),n+1);
if weighted
    F=1/(1-a*q)^2;
    rows=etapeZ(17,{['a=' latexCalcul(a)]},{['(n+1)(' latexCalcul(a) ')^nu[n]\longleftrightarrow ' afficherZ(F)]});
    return
end
images=cell(size(c)); steps=cell(size(c)); derivative={f};
for j=1:double(polynomialDegree(poly,n))
    term=derivative{end}; next=simplify(-z*diff(term,z));
    rows=[rows etapeZ(7,{['X(z)=' afficherZ(term)]},{['-z\frac{d}{dz}\left(' afficherZ(term) '\right)=' afficherZ(next)]})];
    derivative{end+1}=next;
end
for k=1:numel(c)
    power=double(polynomialDegree(m(k),n)); term=derivative{power+1};
    steps{k}=[latexCalcul(c(k)) '\cdot ' latexCalcul(m(k))];
    images{k}=[latexCalcul(c(k)) '\left(' afficherZ(term) '\right)'];
    F=F+c(k)*term;
end
if numel(c)>1 || ~isequal(c,sym(1))
    rows=[rows etapeZ(1,{['x[n]=(' strjoin(steps,'+') ')(' latexCalcul(a) ')^n' gate]}, ...
        {[strjoin(images,'+') '=' afficherZ(simplify(F))]})];
end
end

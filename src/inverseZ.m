function [rows,branches,openingCount]=inverseZ(X,info,unilaterale,entered,positivePowers)
if nargin<3, unilaterale=false; end
if nargin<4, entered=''; end
if nargin<5, positivePowers=false; end
z=sym('z'); q=sym('q'); n=sym('n');
afficherZ=@latexCalcul;
name='X(z)'; sequence='x[n]';
intro='Inverse bilatérale par fractions partielles. Les pôles de même module partagent la même frontière.';
if unilaterale
    name='Y(z)'; sequence='y[n]';
    intro='Inverse unilatérale par fractions partielles. La solution est calculée pour n ≥ 0.';
    afficherZ=@(expr) fractionZParPuissances(subs(expr,z,1/q),q,true);
end
[N,D]=numden(simplifyFraction(subs(X,z,1/q)));
[K,R]=quorem(N,D,q);
P=sym([]); A=sym([]); M=[]; delays=[]; weights=sym([]);
if ~isequal(K,sym(0))
    [weights,monomials]=coeffs(K,q);
    delays=arrayfun(@(k) double(polynomialDegree(monomials(k),q)),1:numel(weights));
end
rootsQ=unique(solve(D==0,q,'MaxDegree',4));
for i=1:numel(rootsQ)
    root=rootsQ(i); order=0; reduced=D;
    while has(reduced,q) && isAlways(subs(reduced,q,root)==0)
        reduced=simplify(quorem(reduced,q-root,q)); order=order+1;
    end
    assert(order>0,'Factorisation exacte non disponible pour ce pôle.');
    G=R/reduced;
    for k=order:-1:1
        coeff=subs(G,q,root)/factorial(order-k);
        G=diff(G,q);
        if isequal(coeff,sym(0)), continue; end
        if isequal(root,sym(0))
            delays(end+1)=-k; weights(end+1)=coeff;
        else
            P(end+1)=1/root; A(end+1)=simplify(coeff*(-1/root)^k); M(end+1)=k;
        end
    end
end
components={}; rebuilt=sym(0);
for k=1:numel(P)
    term=A(k)/(1-P(k)*q)^M(k);
    rebuilt=rebuilt+term;
    components{end+1}=latexPartialTerm(A(k),P(k),M(k),positivePowers);
end
for k=1:numel(weights)
    term=weights(k)*q^delays(k); rebuilt=rebuilt+term;
    components{end+1}=afficherZ(subs(term,q,1/z));
end
assert(isAlways(simplifyFraction(rebuilt-N/D)==0),'Décomposition exacte incomplète.');
if isempty(components), components={'0'}; end
rows={{'text',intro}};
if ~isempty(entered)
    label=regexp(entered,'^\s*([XHYS]\(z\))\s*=','tokens','once');
    if isempty(label)
        entered=[name ' = ' entered];
    else
        name=label{1};
        if strcmp(name,'H(z)'), sequence='h[n]';
        elseif strcmp(name,'S(z)'), sequence='s[n]'; end
    end
    rows{end+1}={'text',entered};
    if ~isempty(info.parameters)
        rows{end+1}={'text',['Avec ' strjoin(info.parameters,', ') '.']};
    end
end
rows{end+1}={'eq',[name '=' strrep(strjoin(components,'+'),'+-','-')]};
openingCount=numel(rows);
radii=sort(unique(abs(P))); limits=[sym(0) radii(:).' sym(inf)];
if ~isempty(symvar(radii))
    for j=2:numel(radii)
        assert(isAlways(radii(j-1)<radii(j),'Unknown','false'), ...
            'Pour ordonner les modules des pôles, préciser les coefficients avec param=nom=valeur.');
    end
    rows{end+1}={'text','Branches pour les pôles symboliques distincts et non nuls. Saisir les valeurs particulières pour recalculer les annulations et les multiplicités.'};
end
support=lower(strtrim(info.support)); branches=[];
for i=1:numel(limits)-1
    lo=limits(i); hi=limits(i+1);
    right=ismember(abs(P),radii(1:i-1));
    zero=~any(delays>0) && ~isAlways(abs(limit(X,z,0))==inf);
    infty=~isAlways(abs(limit(X,z,inf))==inf);
    switch support
        case {'causal','causale','n>=0'}, fits=all(right) && all(delays>=0);
        case {'anticausal','anticausale','n<0','n<=-1'}, fits=all(~right) && all(delays<0);
        case {'bilatéral','bilatérale','bilateral','bilaterale'}, fits=any(right) && any(~right);
        case '', fits=true;
        otherwise, error('Support Z inconnu.');
    end
    if ~fits || ~matchBound(info.low,lo) || ~matchBound(info.high,hi), continue; end
    B=brancheZ(lo,hi,zero,infty);
    rows{end+1}={'eq',B.displayLabel};
    terms={}; copies={}; funcs={};
    for k=1:numel(P)
        p=P(k); a=A(k); m=M(k);
        if right(k), gate='u[n]'; index=15; poly=prod(n+(1:m-1))/factorial(m-1);
        else, gate='u[-n-1]'; index=16; poly=-prod(n+(1:m-1))/factorial(m-1); end
        displayWeight=a; displayPoly=poly;
        if ~right(k), displayWeight=-a; displayPoly=-poly; end
        displayTerm=latexPoleTerm(displayWeight,displayPoly,p,gate);
        if isequal(p,sym(1)), index=index-2; end
        if m==2 && right(k), index=17; end
        if m==1 || index==17
            rows=[rows etapeZ(index,{['a=' latexCalcul(p) ',\quad A=' latexCalcul(a)]}, ...
                {['\frac{' latexCalcul(a) '}{(1-(' latexCalcul(p) ')z^{-1})^{' num2str(m) '}}\longleftrightarrow ' displayTerm]})];
        else
            prev=1/(1-p/z);
            rows=[rows etapeZ(index,{['a=' latexCalcul(p)]},{afficherZ(prev)})];
            for j=2:m
                rows=[rows etapeZ(7,{['X(z)=' afficherZ(prev)]}, ...
                    {['X(z)-\frac{z}{' num2str(j-1) '}\frac{dX(z)}{dz}=' afficherZ(1/(1-p/z)^j)]})];
                prev=1/(1-p/z)^j;
            end
        end
        expr=a*poly*p^n;
        terms{end+1}=displayTerm; copies{end+1}=['(' char(expr) ')*' gate];
        funcs{end+1}=@(v) evalTerm(expr,n,v,right(k));
    end
    for k=1:numel(delays)
        d=delays(k); w=weights(k);
        index=11; if d<0,index=12; elseif d==0,index=10; end
        arg=char(n-d);
        terms{end+1}=[latexCalcul(w) '\delta[' latexCalcul(n-d) ']']; copies{end+1}=[char(w) '*delta[' arg ']'];
        rows=[rows etapeZ(index,{['n_0=' num2str(abs(d)) ',\quad A=' latexCalcul(w)]},{[terms{end} '\longleftrightarrow ' afficherZ(w*z^(-d))]})];
        funcs{end+1}=@(v) double(w)*(v==d);
    end
    if isempty(terms), terms={'0'}; copies={'0'}; end
    B.formula=strrep(strjoin(terms,'+'),'+-','-'); B.copy=strjoin(copies,'+');
    if numel(terms)>1
        rows=[rows etapeZ(1,{'a=b=1'},{[sequence '=' B.formula]})];
    end
    B.sample=@(v) samples(funcs,v);
    branches=[branches B];
end
assert(~isempty(branches),'Aucune RdC maximale compatible avec les bornes et le support indiqués.');
end

function term=latexPoleTerm(weight,poly,pole,gate)
% Composer chaque facteur séparément pour conserver le pôle comme base de la puissance.
term='';
if isAlways(imag(weight)==0 & real(weight)<0,'Unknown','false')
    term='-';
    weight=-weight;
end
if ~isequal(weight,sym(1))
    factor=latexCalcul(weight);
    if ~startsWith(factor,'\frac') && ~isempty(regexp(factor,'[+-]','once'))
        factor=['\left(' factor '\right)'];
    end
    term=[term factor '\,'];
end
if ~isequal(poly,sym(1))
    term=[term '\left(' latexCalcul(poly) '\right)\,'];
end
if ~isequal(pole,sym(1))
    term=[term '\left(' latexCalcul(pole) '\right)^{n}\,'];
end
term=[term gate];
end

function term=latexPartialTerm(weight,pole,power,positivePowers)
sign='';
if isAlways(imag(weight)==0 & real(weight)<0,'Unknown','false')
    sign='-';
    weight=-weight;
end
numerator=latexCalcul(weight);
if positivePowers
    denominator=['z-(' latexCalcul(pole) ')'];
    if isAlways(imag(pole)==0,'Unknown','false')
        if isAlways(pole<0,'Unknown','false'), denominator=['z+' latexCalcul(-pole)];
        else, denominator=['z-' latexCalcul(pole)]; end
    end
    zPower='z';
    if power>1, zPower=['z^{' num2str(power) '}']; end
    if isequal(weight,sym(1)), numerator=zPower;
    else, numerator=['\left(' numerator '\right)' zPower]; end
elseif isAlways(imag(pole)==0 & real(pole)<0,'Unknown','false')
    denominator=['1+' latexCalcul(-pole) 'z^{-1}'];
elseif isAlways(imag(pole)==0,'Unknown','false') || isequal(pole,sym(1))
    if isequal(pole,sym(1)), denominator='1-z^{-1}';
    else, denominator=['1-' latexCalcul(pole) 'z^{-1}']; end
else
    denominator=['1-(' latexCalcul(pole) ')z^{-1}'];
end
if power>1, denominator=['(' denominator ')^{' num2str(power) '}']; end
term=[sign '\frac{' numerator '}{' denominator '}'];
end

function ok=matchBound(input,bound)
if isempty(input), ok=true; return; end
v=str2sym(input); ok=isAlways(v==bound);
end
function y=evalTerm(expr,n,v,right)
sel=(v>=0)==right; y=zeros(size(v));
if any(sel), y(sel)=double(subs(expr,n,v(sel))); end
end
function y=samples(fs,v)
y=zeros(size(v));
for i=1:numel(fs), y=y+fs{i}(v); end
end

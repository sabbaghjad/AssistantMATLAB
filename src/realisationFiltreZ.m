function [H,formes,formuleH]=realisationFiltreZ(input,choix)
% Calcul exact des sections dans la variable q=z^(-1).
[raw,info]=optionsEnonce(input);
q=sym('q'); z=sym('z');
raw=regexprep(raw,'^\s*H\(z\)\s*=\s*','');
assert(~contains(raw,';'),'Saisir une fonction H(z) et ses paramètres.');
H=simplifyFraction(expressionRationnelleZ(raw));
H=subs(H,z,1/q);
for k=1:numel(info.parameters)
    kv=split(string(info.parameters{k}),'=');
    assert(numel(kv)==2 && isvarname(kv(1)),'Paramètre invalide.');
    H=subs(H,sym(kv(1)),expressionRationnelleZ(char(kv(2))));
end
H=simplifyFraction(H);
[B,A]=numden(H);
assert(isfinite(polynomialDegree(A,q)) && isfinite(polynomialDegree(B,q)), ...
    'Saisir une fraction rationnelle en z ou z^(-1).');
a0=subs(A,q,0);
assert(isAlways(a0~=0,'Unknown','false'), ...
    'Une réalisation causale à retards exige un dénominateur de terme constant non nul en puissances de z^{-1}.');
B=expand(B/a0); A=expand(A/a0);
H=subs(B/A,q,1/z);
formuleH=['H(z)=' fractionZParPuissances(B/A,q,true)];
if any(ismember(choix,{'Directe I','Directe II'})), direct=section(B,A,q); end
formes=struct('nom',{},'sections',{},'formule',{},'detail',{});
for k=1:numel(choix)
    nom=choix{k};
    detail={};
    switch nom
        case 'Directe I'
            sections=direct;
            detail={['y[n]=\sum_{k=0}^{M}b_k x[n-k]-\sum_{k=1}^{N}a_k y[n-k]'], ...
                ['b=' latexCalcul(sections.b) ',\quad a=' latexCalcul(sections.a)]};
        case 'Directe II'
            sections=direct;
            detail={['w[n]=x[n]-\sum_{k=1}^{N}a_k w[n-k]'], ...
                ['y[n]=\sum_{k=0}^{M}b_k w[n-k]'], ...
                ['b=' latexCalcul(sections.b) ',\quad a=' latexCalcul(sections.a)]};
        case 'Cascade'
            assert(isempty(setdiff(symvar([A B]),q)), ...
                'Pour factoriser en cascade, donner les valeurs des coefficients avec param=nom=valeur.');
            sections=cascade(B,A,q);
        case 'Parallèle'
            assert(isempty(setdiff(symvar([A B]),q)), ...
                'Pour les fractions partielles, donner les valeurs des coefficients avec param=nom=valeur.');
            sections=parallele(B,A,q);
        otherwise
            error('Forme de réalisation inconnue.');
    end
    formula=formuleH;
    if ismember(nom,{'Cascade','Parallèle'})
        pieces=cell(1,numel(sections));
        for i=1:numel(sections)
            pieces{i}=fractionZParPuissances(sections(i).B/sections(i).A,q,true);
            if numel(sections)>1
                detail{end+1}=['H_{' num2str(i) '}(z)=' pieces{i}]; %#ok<AGROW>
                if strcmp(nom,'Cascade') && ~startsWith(pieces{i},'\frac{')
                    pieces{i}=['\left(' pieces{i} '\right)'];
                end
            end
        end
        if strcmp(nom,'Cascade')
            formula=['H(z)=' strjoin(pieces,'\\,')];
        else
            formula=['H(z)=' strjoin(pieces,'+')];
        end
    end
    formes(k)=struct('nom',nom,'sections',sections,'formule',formula,'detail',{detail});
end
end

function s=section(B,A,q)
s=struct('B',expand(B),'A',expand(A),'b',fliplr(coeffs(expand(B),q,'All')), ...
    'a',fliplr(coeffs(expand(A),q,'All')));
end

function sections=cascade(B,A,q)
if isequal(B,sym(0)), sections=section(B,sym(1),q); return; end
[D,m]=facteursReels(A,q);
df=D;
if ~isempty(D), df=repelem(D,m); end
[N,m]=facteursReels(B,q);
nf=N;
if ~isempty(N), nf=repelem(N,m); end
gain=subs(B,q,0);
if isequal(gain,sym(0))
    [~,powers]=coeffs(B,q);
    delay=min(arrayfun(@(i) double(polynomialDegree(powers(i),q)),1:numel(powers)));
    gain=subs(simplifyFraction(B/q^delay),q,0);
end
n=max([1 numel(nf) numel(df)]);
nf(end+1:n)=sym(1); df(end+1:n)=sym(1);
nf(1)=gain*nf(1);
sections=arrayfun(@(i)section(nf(i),df(i),q),1:n);
end

function sections=parallele(B,A,q)
[K,R]=quorem(B,A,q);
sections=repmat(section(sym(0),sym(1),q),1,0);
if ~isequal(K,sym(0)) || isequal(R,sym(0)), sections=section(K,sym(1),q); end
if isequal(R,sym(0)), return; end
[factors,m]=facteursReels(A,q);
order=double(polynomialDegree(A,q));
matrix=sym(zeros(order)); powers={}; col=0;
for k=1:numel(factors)
    factor=factors(k);
    width=double(polynomialDegree(factor,q));
    for j=1:m(k)
        denominator=expand(factor^j);
        [basis,remainder]=quorem(A,denominator,q);
        assert(isAlways(simplify(remainder)==0),'Factorisation exacte indisponible pour ce dénominateur.');
        powers{end+1}={denominator,col+(1:width)}; %#ok<AGROW>
        for p=0:width-1
            v=fliplr(coeffs(expand(q^p*basis),q,'All'));
            matrix(1:numel(v),col+p+1)=v(:);
        end
        col=col+width;
    end
end
rhs=sym(zeros(order,1)); r=fliplr(coeffs(R,q,'All')); rhs(1:numel(r))=r(:);
weights=simplify(matrix\rhs);
for k=1:numel(powers)
    item=powers{k}; coefficients=weights(item{2});
    numerator=simplify(sum(coefficients(:).'.*q.^(0:numel(coefficients)-1)));
    if ~isequal(numerator,sym(0)), sections(end+1)=section(numerator,item{1},q); end %#ok<AGROW>
end
end

function [factors,multiplicity]=facteursReels(P,q)
factors=sym([]); multiplicity=[];
if ~has(P,q), return; end
rootsQ=solve(P==0,q,'MaxDegree',4);
assert(numel(rootsQ)==double(polynomialDegree(P,q)), ...
    'Les facteurs exacts de ce polynôme ne sont pas disponibles.');
while ~isempty(rootsQ)
    r=rootsQ(1); same=isAlways(rootsQ==r,'Unknown','false');
    order=nnz(same); rootsQ(same)=[];
    if isequal(r,sym(0))
        f=q;
    elseif isAlways(imag(r)==0,'Unknown','false')
        f=1-q/r;
    else
        pair=isAlways(rootsQ==conj(r),'Unknown','false');
        if nnz(pair)==order
            f=simplify(expand((1-q/r)*(1-q/conj(r))));
            rootsQ(pair)=[];
        else
            f=1-q/r;
        end
    end
    factors(end+1)=f; multiplicity(end+1)=order; %#ok<AGROW>
end
end

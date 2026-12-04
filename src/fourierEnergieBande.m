function [rows,formula,data,copyText]=fourierEnergieBande(X,w,bandText,factorText,mirror,draw)
% Appliquer Parseval sur une union d'intervalles disjoints.
assert(isempty(setdiff(symvar(X),w)), ...
    'Pour intégrer l’énergie, donner les valeurs des paramètres avec param=.');
factor=expressionRationnelleZ(factorText);
assert(isscalar(factor) && isempty(symvar(factor)) && isAlways(imag(factor)==0) && ...
    isAlways(factor>0) && isAlways(factor<inf),'Le facteur physique doit être réel, fini et positif.');
bands=sym(zeros(numel(bandText),2));
for k=1:numel(bandText)
    bounds=strsplit(bandText{k},',');
    assert(numel(bounds)==2,'Chaque bande attend deux bornes séparées par une virgule.');
    for j=1:2
        value=expressionRationnelleZ(strtrim(bounds{j}));
        assert(isscalar(value) && isempty(symvar(value)) && isAlways(imag(value)==0), ...
            'Les bornes de bande doivent être des nombres réels.');
        bands(k,j)=value;
    end
    assert(isAlways(bands(k,1)<bands(k,2)),'Les bornes de chaque bande doivent être croissantes.');
end
limits=double(bands);
[~,order]=sort(limits(:,1));
bands=bands(order,:); limits=limits(order,:);
assert(all(isAlways(bands(1:end-1,2)<=bands(2:end,1))),'Les bandes se chevauchent.');
if mirror
    assert(all(isAlways(bands(:,1)>=0)),'Avec miroir=oui, indiquer des bandes positives.');
    bands=[-rot90(bands,2); bands];
    limits=double(bands);
end
density=simplifyFraction(X*conj(X));
scale=factor/(2*sym(pi));
integrate=primitiveQuadratique(density,w);
exact=~isempty(integrate);
fun=[];
if ~exact
    [N,D]=numden(density);
    degrees=[degre(N,w) degre(D,w)];
    assert(~all(isfinite(degrees)) || degrees(1)<degrees(2)-1, ...
        'La densité rationnelle ne décroît pas assez vite pour une énergie totale finie.');
    f=matlabFunction(X,'Vars',w);
    fun=@(v) abs(f(v)+zeros(size(v))).^2;
    integrate=@(a,b) quadrature(fun,double(a),double(b));
end
parts=arrayfun(@(k) integrate(bands(k,1),bands(k,2)),1:size(bands,1));
total=integrate(-sym(inf),sym(inf));
if exact
    eBand=simplify(scale*sum(parts)); eTotal=simplify(scale*total);
    ratio=sym([]);
    if isAlways(eTotal>0 & eTotal<inf), ratio=simplify(eBand/eTotal); end
    signText='=';
else
    eBand=double(scale)*sum(parts); eTotal=double(scale)*total;
    assert(isfinite(eBand) && isfinite(eTotal) && eTotal>=0 && ...
        eBand<=eTotal+1e-8*max(eBand,eTotal),'L’intégration ne permet pas d’établir l’énergie totale.');
    ratio=[];
    if eTotal>0, ratio=eBand/eTotal; end
    signText='\approx';
end
intervals=arrayfun(@(k) ['[' latexCalcul(bands(k,1)) ',' latexCalcul(bands(k,2)) ']'], ...
    1:size(bands,1),'UniformOutput',false);
equations={['B=' char(join(string(intervals),"\cup "))], ...
    ['E_B=\frac{' latexCalcul(factor) '}{2\pi}\int_B |X(\omega)|^2\,d\omega' signText rendre(eBand,exact)], ...
    ['E_{\mathrm{tot}}=\frac{' latexCalcul(factor) '}{2\pi}\int_{-\infty}^{\infty}|X(\omega)|^2\,d\omega' signText rendre(eTotal,exact)]};
formula=equations{2}; copyText=['E_bande=' copie(eBand)];
if ~isempty(ratio)
    percent=100*ratio;
    percentSign=signText;
    if exact && ~isSymType(percent,'integer'), percentSign='\approx'; end
    formula=['\frac{E_B}{E_{\mathrm{tot}}}' signText rendre(ratio,exact) ...
        '\quad\left(' percentSign ' ' rendre(percent,exact && isSymType(sym(percent),'integer')) '\,\%\right)'];
    equations{end+1}=formula;
    copyText=[copyText newline 'E_totale=' copie(eTotal) newline 'proportion=' copie(ratio)];
end
rows=etapeCalcul('Énergie dans les bandes',{'E_B=\frac{K}{2\pi}\int_B |X(\omega)|^2\,d\omega'}, ...
    {['|X(\omega)|^2=' latexCalcul(density)]},equations);
if ~exact, rows{end+1}={'text','Valeurs approchées par quadrature numérique.'}; end
if isempty(ratio), rows{end+1}={'text','Le pourcentage exige une énergie totale finie et strictement positive.'}; end
data=[];
if draw
    finite=limits(isfinite(limits)); extent=max([20;abs(finite(:))*1.1]);
    grid=unique([linspace(-extent,extent,1600) finite.']);
    if isempty(fun)
        f=matlabFunction(X,'Vars',w);
        fun=@(v) abs(f(v)+zeros(size(v))).^2;
    end
    data=struct('w',grid,'density',double(scale)*fun(grid),'bands',limits);
end
end

function integrate=primitiveQuadratique(density,w)
% Spectres usuels du premier ordre, avec fréquence centrale quelconque.
integrate=[];
[N,D]=numden(density);
if isequal(N,sym(0))
    integrate=@(~,~) sym(0);
elseif ~has(N,w) && degre(D,w)==2
    a=diff(D,w,2)/2; b=subs(diff(D,w),w,0); c=subs(D,w,0);
    b=b/a; c=c/a; N=N/a;
    d=4*c-b^2;
    if isAlways(d>0) && isAlways(N>0)
        integrate=@(lo,hi) 2*N/sqrt(d)*(atan((2*hi+b)/sqrt(d))-atan((2*lo+b)/sqrt(d)));
    end
end
end

function n=degre(P,w)
try
    n=double(polynomialDegree(P,w));
catch
    n=inf;
end
end

function value=quadrature(fun,lo,hi)
[message,id]=lastwarn;
restore=onCleanup(@() lastwarn(message,id));
lastwarn('');
value=integral(fun,lo,hi,'RelTol',1e-8,'AbsTol',1e-12);
assert(isempty(lastwarn),'La quadrature n’a pas convergé avec les tolérances demandées.');
end

function text=rendre(value,exact)
if exact, text=latexCalcul(value); else, text=decimalFrequentiel(double(value)); end
end

function text=copie(value)
if isa(value,'sym'), text=char(value); else, text=sprintf('%.16g',value); end
end

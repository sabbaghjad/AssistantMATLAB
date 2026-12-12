function [x,X,rows,conditions,lines,spectrumLatex]=fourierComposee(raw,known)
% Composition récursive de propriétés, uniquement si les paires simples échouent.
t=sym('t','real'); w=sym('omega','real'); j=sym(1i);
raw=regexprep(char(raw),'\s+','');
raw=regexprep(raw,'(?:echelon|u)\(','heaviside(','ignorecase');
raw=regexprep(raw,'(?:δ|delta)\(','dirac(','ignorecase');
parts=strsplit(raw,';'); op=regexprep(parts{1},'^[xy]\(t\)=','');
base=[]; timeBase='';
if numel(parts)>1
    assert(numel(parts)==2,'Une seule référence est attendue.');
    pair=regexp(parts{2},'^X\((?:w|omega)\)=(.+)$','tokens','once');
    if ~isempty(pair)
        base=expressionSpectrale(pair{1},w,known);
    else
        pair=regexp(parts{2},'^x\(t\)=(.+)$','tokens','once');
        assert(~isempty(pair),'Référence attendue : X(omega) ou x(t).');
        timeBase=pair{1};
    end
end
rows={}; conditions={}; lines=sym(zeros(0,2));
if ~isempty(timeBase)
    base=resolve(timeBase,false);
end
X=resolve(op,true);
spectrumLatex=latexCalcul(simplify(X));
x=[];
if isempty(base) && isempty(regexp(op,'@|\<conv\(','once'))
    try, x=expressionSpectrale(op,t,known,'t'); catch, end
end

    function F=resolve(q,allowReference)
        q=unwrap(q);
        assert(~isempty(q),'Expression vide.');
        % Réutiliser les paires exponentielles et impulsions déjà reconnues.
        if ~contains(q,'x(') && ~contains(q,'diff(') && ~contains(q,'conv(') && ~contains(q,'@') && ...
                ~isempty(regexpi(q,'exp\(|dirac\(|delta\(','once'))
            try
                [~,F,R,C]=fourierProprietesSimple(q,known);
                rows=[rows R]; conditions=[conditions C]; return
            catch
            end
        end
        idx=operators(q,'+-');
        if ~isempty(idx)
            k=idx(end); A=resolve(q(1:k-1),allowReference); B=resolve(q(k+1:end),allowReference);
            if q(k)=='+', F=A+B; else, F=A-B; end
            step('Linéarité',q,F,{}, {latexCalcul(A),latexCalcul(B)}); return
        end
        if q(1)=='-' || q(1)=='+'
            F=resolve(q(2:end),allowReference);
            if q(1)=='-', F=-F; end
            step('Linéarité',q,F,{},{}); return
        end
        idx=operators(q,'@');
        if ~isempty(idx)
            k=idx(end); A=resolve(q(1:k-1),allowReference); B=resolve(q(k+1:end),allowReference);
            F=spectralProduct(A,B); step('Convolution',q,F,{}, {latexCalcul(A),latexCalcul(B)}); return
        end
        args=call(q,'conv');
        if ~isempty(args)
            assert(numel(args)==2,'conv requiert deux signaux.');
            A=resolve(args{1},allowReference); B=resolve(args{2},allowReference);
            F=spectralProduct(A,B); step('Convolution',q,F,{}, {latexCalcul(A),latexCalcul(B)}); return
        end
        args=call(q,'diff');
        if ~isempty(args)
            assert(numel(args)==2 || numel(args)==3,'Syntaxe : diff(signal,t,n).');
            assert(strcmp(args{2},'t'),'Dérivation par rapport à t uniquement.');
            n=1; if numel(args)==3, n=double(parse(args{3})); end
            assert(isscalar(n)&&isfinite(n)&&isreal(n)&&n>=0&&n==fix(n),'Ordre entier positif ou nul requis.');
            A=resolve(args{1},allowReference); F=(j*w)^n*A;
            step('Dérivée',q,F,{['n=' num2str(n)]},{['\frac{d^n x}{dt^n}\longleftrightarrow(j\omega)^nX(\omega)'],['(j\omega)^{' num2str(n) '}\,\left[' latexCalcul(A) '\right]']}); return
        end
        idx=operators(q,'*/');
        if ~isempty(idx)
            k=idx(end); left=q(1:k-1); right=q(k+1:end);
            [ca,a]=constant(left); [cb,b]=constant(right);
            if q(k)=='/'
                if ~cb
                    % Dualité : réutiliser la paire inverse de fraction à pôle unique.
                    if ~allowReference || ~contains(q,'x(')
                        try
                            v=parse(q); [num,den]=numden(v);
                            if ~has(num,t) && has(den,t)
                                [R,~,~,copy]=fourierInverse(['X(omega)=' char(subs(v,t,w))],known);
                                P=parse(erase(copy,'x(t)='));
                                F=2*sym(pi)*subs(P,t,-w);
                                rows=[rows R];
                                step('Dualité',q,F,{}, {['X(t)=' latexCalcul(v)],['x(t)=' latexCalcul(P)],'\mathcal{F}\{X(t)\}=2\pi x(-\omega)'}); return
                            end
                        catch
                        end
                    end
                end
                assert(cb && ~isequal(b,sym(0)),'Seule la division par une constante non nulle ou une paire de dualité reconnue est prise en charge.');
                F=resolve(left,allowReference)/b; step('Linéarité',q,F,{},{}); return
            elseif ca || cb
                if ca, F=a*resolve(right,allowReference); else, F=b*resolve(left,allowReference); end
                step('Linéarité',q,F,{},{}); return
            end
            [ok,poly]=polynomial(left);
            if ok, F=weighted(poly,resolve(right,allowReference),q); return; end
            [ok,poly]=polynomial(right);
            if ok, F=weighted(poly,resolve(left,allowReference),q); return; end
            A=resolve(left,allowReference); B=resolve(right,allowReference);
            F=productTransform(A,B,q); return
        end
        idx=operators(q,'^');
        if ~isempty(idx)
            k=idx(1); [ok,n]=constant(q(k+1:end));
            if ok && isempty(symvar(n)) && isAlways(n>=1) && isAlways(n==floor(n)) && double(n)<=12
                A=resolve(q(1:k-1),allowReference); F=A;
                for r=2:double(n), F=productTransform(F,A,q); end
                return
            end
        end
        args=call(q,'x');
        if allowReference && ~isempty(args)
            assert(~isempty(base)&&numel(args)==1,'Fournir le spectre ou signal de référence.');
            [a,b]=affine(args{1}); F=base;
            if ~isequal(a,sym(1))
                F=subs(F,w,w/a)/abs(a); step('Changement d’échelle',q,F,{['a=' latexCalcul(a)]},{});
            end
            if ~isequal(b,sym(0))
                delay=-b/a; F=exp(-j*w*delay)*F;
                step('Décalage',q,F,{['t_0=' latexCalcul(delay)]},{});
            end
            if isequal(a,sym(1))&&isequal(b,sym(0))
                rows=[rows etapeCalcul('Spectre de référence',{}, {}, {['X(\omega)=' latexCalcul(F)]})];
            end
            return
        end
        for name={'cos','sin','exp','dirac','heaviside'}
            args=call(q,name{1});
            if numel(args)~=1, continue; end
            v=parse(args{1}); a=diff(v,t); b=subs(v,t,0);
            assert(~has(a,t),'Argument affine requis.');
            if isequal(a,sym(0))
                assert(ismember(name{1},{'cos','sin','exp'}),'Argument de distribution constant non admis.');
                switch name{1}
                    case 'cos', F=2*sym(pi)*cos(b)*dirac(w);
                    case 'sin', F=2*sym(pi)*sin(b)*dirac(w);
                    otherwise, F=2*sym(pi)*exp(b)*dirac(w);
                end
                step('Linéarité',q,F,{},{}); return
            end
            switch name{1}
                case 'cos'
                    F=sym(pi)*(exp(j*b)*dirac(w-a)+exp(-j*b)*dirac(w+a)); rule='Cosinus';
                case 'sin'
                    F=sym(pi)/j*(exp(j*b)*dirac(w-a)-exp(-j*b)*dirac(w+a)); rule='Sinus';
                case 'exp'
                    assert(isAlways(real(a)==0,'Unknown','false'),'Une exponentielle réelle nécessite un support ou un amortissement admissible.');
                    F=2*sym(pi)*exp(b)*dirac(w-a/j); rule='Exponentielle complexe';
                case 'dirac'
                    if ~isempty(symvar(a)), conditions{end+1}=[latexCalcul(a) '\ne0']; end
                    F=exp(j*w*b/a)/abs(a); rule='Dirac décalé';
                otherwise
                    if ~isempty(symvar(a)), conditions{end+1}=[latexCalcul(a) '\ne0']; end
                    assert(isAlways(imag(a)==0),'Échelon réel requis.');
                    F=exp(j*w*b/a)*(sign(a)/(j*w)+sym(pi)*dirac(w)); rule='Échelon';
            end
            step(rule,q,F,{},{}); return
        end
        [ok,poly]=polynomial(q);
        if ok, F=weighted(poly,2*sym(pi)*dirac(w),q); return; end
        [ok,c]=constant(q);
        if ok
            F=2*sym(pi)*c*dirac(w);
            step('Exponentielle complexe',q,F,{},{}); return
        end
        if ~isempty(regexpi(q,'rect|trian|sinc','once'))
            sol=fourierFenetres(q,known,false);
            F=spectreFenetres(sol);
            pieces=arrayfun(@(term) latexFenetre(struct('terms',term)),sol.terms,'UniformOutput',false);
            rows=[rows demarcheFormes(sol.terms,pieces,'X')]; return
        end
        % Une paire unilatérale complète est traitée avant la décomposition.
        error('Aucune paire ou composition admissible pour %s.',q);
    end
    function F=weighted(poly,A,q)
        % Développer uniquement le facteur polynomial, pas le signal.
        c=coeffs(poly,t,'All'); n=numel(c)-1; F=sym(0);
        for k=1:numel(c)
            if ~isequal(c(k),sym(0)), F=F+c(k)*j^(n-k+1)*diff(A,w,n-k+1); end
        end
        step('Dérivée fréquentielle',q,F,{['p(t)=' latexCalcul(poly)]},{['X(\omega)=' latexCalcul(A)]});
    end
    function F=productTransform(A,B,q)
        % La convolution avec un train fini de Dirac est une somme de décalages.
        [ok,centers,weights]=fourierRaiesSimples(A,w);
        if ok, other=B; else, [ok,centers,weights]=fourierRaiesSimples(B,w); other=A; end
        assert(ok,'Convolution fréquentielle de deux spectres continus non résolue par les paires disponibles.');
        F=sym(0);
        for k=1:numel(centers), F=F+weights(k)*subs(other,w,w-centers(k))/(2*sym(pi)); end
        step('Multiplication',q,F,{}, {['X_1(\omega)=' latexCalcul(A)],['X_2(\omega)=' latexCalcul(B)], ...
            '\frac{1}{2\pi}(X_1\circledast X_2)(\omega)'});
    end
    function F=spectralProduct(A,B)
        [ok,c,h]=fourierRaiesSimples(A,w); if ok, other=B; else, [ok,c,h]=fourierRaiesSimples(B,w); other=A; end
        if ~ok
            assert(isempty(findSymType(A,'dirac'))&&isempty(findSymType(B,'dirac')),'Produit de distributions non certifié.');
            F=A*B; return
        end
        assert(isempty(findSymType(other,'dirac')),'Produit de deux spectres à raies non défini en général.');
        F=sym(0);
        for k=1:numel(c)
            assert(isempty(findSymType(other,'heaviside')),'Produit sur une frontière spectrale non certifié.');
            v=subs(other,w,c(k));
            if isempty(symvar(v)), assert(isfinite(double(v)),'Spectre singulier sur une raie.'); end
            F=F+h(k)*v*dirac(w-c(k));
        end
    end
    function step(rule,q,F,params,intermediate)
        rows=[rows etapeCalcul(rule,{paireFourier(rule)},params,[intermediate {['\mathcal{F}\{' strrep(strrep(q,'*','\cdot '),'_','\_') '\}=' latexCalcul(F)]}])];
    end
    function [a,b]=affine(input)
        v=parse(input); a=diff(v,t); b=subs(v,t,0);
        assert(~has(a,t)&&~isequal(a,sym(0)),'Argument affine non constant requis.');
        if ~isempty(symvar(a)), conditions{end+1}=[latexCalcul(a) '\ne0']; end
    end
    function v=parse(input)
        v=expressionSpectrale(input,t,known,'t');
        for parameter=setdiff(symvar(v),t), v=subs(v,parameter,sym(char(parameter),'real')); end
    end
    function [ok,v]=constant(q)
        ok=false; v=[];
        if ~isempty(regexp(q,'[A-Za-z]\w*\(','once')), return; end
        try, v=parse(q); ok=~has(v,t); catch, end
    end
    function [ok,v]=polynomial(q)
        ok=false; v=[];
        if ~isempty(regexp(q,'[A-Za-z]\w*\(','once')), return; end
        try
            v=parse(q); if ~has(v,t), return; end
            c=coeffs(v,t,'All'); ok=~any(has(c,t));
        catch
        end
    end
end
function q=unwrap(q)
while startsWith(q,'(')&&endsWith(q,')')
    depth=cumsum(double(q=='(')-double(q==')'));
    if any(depth(1:end-1)<=0), break; end
    q=q(2:end-1);
end
end
function idx=operators(q,chars)
depth=cumsum(double(q=='(')-double(q==')'));
assert(all(depth>=0)&&depth(end)==0,'Parenthèses déséquilibrées.');
idx=find(depth==0 & ismember(q,chars));
idx=idx(idx>1);
if any(ismember(chars,'+-'))
    idx=idx(~ismember(q(idx-1),'+-*/^@'));
    idx=idx(~(ismember(q(idx-1),'eE') & idx>2 & isstrprop(q(max(1,idx-2)),'digit')));
end
end
function args=call(q,name)
args={}; prefix=[name '('];
if ~startsWith(q,prefix)||~endsWith(q,')'), return; end
inner=q(numel(prefix)+1:end-1);
if isempty(inner), return; end
depth=cumsum(double(inner=='(')-double(inner==')'));
if any(depth<0)||depth(end)~=0, return; end
idx=[0 find(depth==0 & inner==',') numel(inner)+1];
for k=1:numel(idx)-1, args{end+1}=inner(idx(k)+1:idx(k+1)-1); end
end

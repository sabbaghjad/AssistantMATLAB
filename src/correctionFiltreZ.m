function S=correctionFiltreZ(input,draw)
% Égalisation exacte des modules sur le cercle unité.
parts=strtrim(strsplit(char(input),';'));
z=sym('z');
H=simplifyFraction(expressionRationnelleZ(regexprep(regexprep(parts{1},'^H\(z\)\s*=\s*',''),'\<q\>','(1/z)')));
assert(isscalar(H) && isempty(setdiff(symvar(H),z)),'Donner H(z) sans paramètre libre.');
opts=struct('Fe','','objectif','bas','egalisation','nyquist','correcteur','','f1','','f2','');
for k=2:numel(parts)
    p=regexp(parts{k},'^(\w+)\s*=\s*(.+)$','tokens','once');
    assert(~isempty(p) && isfield(opts,p{1}),'Option de correction inconnue.');
    opts.(p{1})=p{2};
end
assert(~isempty(opts.Fe),'Renseigner la fréquence d’échantillonnage Fe (Hz).');
Fe=nombre(opts.Fe); assert(isAlways(Fe>0),'Fe doit être positive.');
if strcmp(opts.egalisation,'nyquist')
    f=[sym(0) Fe/2];
else
    assert(strcmp(opts.egalisation,'personnalisee'),'Condition inconnue.');
    assert(~isempty(opts.f1) && ~isempty(opts.f2),'Renseigner les deux fréquences personnalisées (Hz).');
    f=[nombre(opts.f1) nombre(opts.f2)];
end
assert(all(isAlways(f>=0 & f<=Fe/2)) && isAlways(f(1)~=f(2)), ...
    'Choisir deux fréquences distinctes entre 0 et Nyquist.');
automatic=~strcmp(opts.objectif,'personnalise');
a=sym('z0');
switch opts.objectif
    case {'bas','haut'}, F=1-a/z;
    case 'personnalise'
        F=expressionRationnelleZ(regexprep(regexprep(opts.correcteur,'^F\(z\)\s*=\s*',''),'\<q\>','(1/z)'));
        a=setdiff(symvar(F),z);
        assert(isscalar(F) && isscalar(a),'Le correcteur doit contenir exactement un paramètre inconnu.');
    otherwise, error('Objectif de correction inconnu.');
end
% Le paramètre est réel : la conjugaison ne doit pas introduire conj(a).
ar=sym('correctionParametreReel','real');
F=subs(F,a,ar);
p=exp(sym(1i)*2*sym(pi)*f/Fe);
h=simplify(subs(H,z,p)); c=simplify(subs(F,z,p));
assert(all(isfinite(double(h))),'H(z) est indéfinie à une fréquence choisie.');
g=simplify(abs(h));
sq=simplify(h.*conj(h).*c.*conj(c));
eq=simplify(sq(1)-sq(2));
S=struct('rows',{{}},'answers',{{}},'copy','','copies',{{}},'copyLabels',{{}}, ...
    'plots',{{}},'parameters',sym([]),'alternatives',sym([]),'correctors',{{}},'systems',{{}});
label=latex(a);
intro={{'title','Correcteur et condition'}};
if automatic
    label='z_0';
    if strcmp(opts.objectif,'bas')
        reason='Pour atténuer les hautes fréquences, placer un zéro près de -1 (Nyquist).';
    else
        reason='Pour atténuer les basses fréquences, placer un zéro près de +1 (0 Hz).';
    end
    intro=[intro {{'text',reason},{'eq','F(z)=1-z_0z^{-1}'}}];
else
    intro=[intro {{'eq',['F(z)=' forme(subs(F,ar,a),z)]}}];
end
cText=cell(1,2);
for k=1:2
    cText{k}=latex(subs(c(k),ar,a));
    if automatic, cText{k}=strrep(cText{k},latex(a),label); end
end
S.rows=[intro { ...
    {'eq',['f_1=' latex(f(1)) '\,\mathrm{Hz},\quad f_2=' latex(f(2)) '\,\mathrm{Hz}']}, ...
    {'eq',['|H(f_1)|=' latex(g(1)) ',\quad |H(f_2)|=' latex(g(2))]}, ...
    {'eq','|H_T(f_1)|=|H_T(f_2)|'}, ...
    {'eq',[latex(g(1)) '\left|' cText{1} '\right|=' latex(g(2)) '\left|' cText{2} '\right|']}}];
if isAlways(eq==0,'Unknown','false')
    S.rows{end+1}={'text','La condition est identiquement satisfaite : elle ne détermine pas un paramètre unique.'};
    S.answers={'\text{Une infinité de valeurs possibles à vérifier}'}; return
end
[N,~]=numden(eq);
sol=solve(N==0,ar,'Real',true);
sol=unique(sol(:).');
if automatic && ~isempty(sol)
    preferred=isAlways(abs(sol)<=1,'Unknown','false');
    sol=[sol(preferred) sol(~preferred)];
end
for k=1:numel(sol)
    v=sol(k);
    if ~isempty(symvar(v)) || ~isfinite(double(v)) || ~isAlways(imag(v)==0,'Unknown','false'), continue; end
    if automatic
        if strcmp(opts.objectif,'bas'), compatible=isAlways(v<=0,'Unknown','false');
        else, compatible=isAlways(v>=0,'Unknown','false'); end
        if ~compatible, continue; end
    end
    cv=simplify(subs(c,ar,v));
    if any(~isfinite(double(cv))), continue; end
    if ~isAlways(subs(eq,ar,v)==0,'Unknown','false'), continue; end
    if automatic && ~isempty(S.parameters)
        S.alternatives(end+1)=v;
        continue
    end
    corrected=simplifyFraction(subs(F,ar,v));
    total=simplifyFraction(H*corrected);
    % Réutiliser le moteur pour vérifier la convergence et tracer le système total.
    R=reponseFrequentielle([char(total) '; Fe=' char(Fe) '; points=' char(f(1)) ',' char(f(2))],'Z',draw,false);
    if R.status~=1, continue; end
    S.parameters(end+1)=v;
    S.correctors{end+1}=corrected; S.systems{end+1}=total;
    [approx,rounded]=latexCalcul(v);
    valueText=[label '=' latex(v)];
    if rounded, valueText=[valueText '\approx ' approx]; end
    fText=forme(corrected,z);
    answer={valueText, ['F(z)=' fText], ['H_T(z)=' forme(total,z)], ...
        ['|H_T(e^{j\Omega})|=' moduleFrequentiel(total,z,R.response)]};
    if automatic && isAlways(v==0)
        S.rows{end+1}={'text','Le correcteur est neutre : les gains étaient déjà égaux.'};
    end
    if ~isempty(S.answers), S.rows{end+1}={'title','Autre solution compatible'}; end
    if automatic && isAlways(abs(v)>1)
        S.rows{end+1}={'text','Aucun zéro compatible dans le cercle unité ; solution extérieure retenue.'};
    end
    S.answers=[S.answers answer];
    S.rows=[S.rows cellfun(@(e) {'eq',e},answer,'UniformOutput',false)];
    S.copies=[S.copies {['F(z)=' char(corrected)],['H_T(z)=' char(total)]}];
    S.copyLabels=[S.copyLabels {['Copier F(z) · ' char(v)],['Copier H_T(z) · ' char(v)]}];
    for m=1:numel(R.plots)
        R.plots{m}.title=[R.plots{m}.title ' H_T · ' char(v)];
    end
    S.plots=[S.plots R.plots];
end
if isempty(S.parameters)
    S.rows{end+1}={'text','Aucune solution réelle compatible avec la condition et l’objectif.'};
    S.answers={'\text{Aucune solution compatible}'};
else
    S.copy=S.copies{1};
    if ~isempty(S.alternatives)
        S.rows{end+1}={'eq',['\text{Autre solution de l’égalité : }z_0=' latex(S.alternatives)]};
        if isAlways(abs(S.parameters(1))<=1,'Unknown','false')
            S.rows{end+1}={'text','Le zéro dans ou sur le cercle unité est privilégié.'};
        end
    end
    if numel(S.parameters)>1
        S.rows{end+1}={'text','Plusieurs solutions compatibles : chaque correcteur est présenté séparément.'};
    end
end
end

function v=nombre(raw)
assert(~isempty(raw),'Renseigner les fréquences demandées.');
v=expressionRationnelleZ(raw);
assert(isscalar(v) && isempty(symvar(v)) && isAlways(imag(v)==0) && isfinite(double(v)), ...
    'Indiquer une fréquence réelle finie.');
end

function text=forme(expr,z)
q=sym('q');
text=fractionZParPuissances(subs(expr,z,1/q),q,true,true);
end

function text=moduleFrequentiel(H,z,response)
% Norme exacte d'un quotient polynomial à coefficients réels.
% Les produits conjugués se regroupent en cosinus, sans développer des exponentielles.
q=sym('q'); omega=sym('Omega','real');
[N,D]=numden(subs(H,z,1/q));
n=coeffs(N,q,'All'); d=coeffs(D,q,'All');
if all(isAlways(imag([n d])==0,'Unknown','false'))
    m=sqrt(simplify(normeCarree(n,omega)/normeCarree(d,omega)));
    text=latex(m);
else
    text=['\left|' latex(subs(response,sym('omega','real'),omega)) '\right|'];
end
end

function result=normeCarree(c,omega)
result=sum(c.^2);
for k=1:numel(c)-1
    result=result+2*sum(c(1:end-k).*c(1+k:end))*cos(k*omega);
end
result=simplify(result);
end

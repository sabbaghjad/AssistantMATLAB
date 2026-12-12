function [x,X,steps,conditions,lines,spectrumLatex]=fourierProprietesSimple(raw,known)
% Règles de la table ELE-265. Les dérivées sont distributionnelles.
t=sym('t','real'); omega=sym('omega','real');
j=sym(1i);
raw=regexprep(char(raw),'\s+','');
raw=regexprep(raw,'^(x|y)\(t\)=','');
raw=regexprep(raw,'(?:echelon|u)\(','heaviside(','ignorecase');
raw=regexprep(raw,'(?:δ|delta|dirac)\(','dirac(','ignorecase');
steps={}; conditions={}; lines=sym(zeros(0,2));
parts=split(string(raw),';');
if numel(parts)>2, error('Une seule paire de base est attendue après le point-virgule.'); end
if numel(parts)==2
    pair=regexprep(char(parts(2)), '^X\(w\)=', 'X(omega)=');
    if startsWith(pair,'x(t)=')
        error('Calcule d’abord X(omega) dans Directe, puis fournis X(omega)=... après le point-virgule.');
    end
    if ~startsWith(pair,'X(omega)='), error('Indiquer X(omega)=... après le point-virgule.'); end
    F=expressionSpectrale(pair(10:end),omega,known);
    if isequal(F,sym(0))
        [X,steps,spectrumLatex]=applySpectrum(char(parts(1)),F);
        x=[];
        return
    end
    invF=expand(1/F);
    slope=diff(invF,omega);
    slopeSimple=simplify(slope);
    if isequal(slopeSimple,sym(0)) || has(slopeSimple,omega)
        [X,steps,spectrumLatex]=applySpectrum(char(parts(1)),F);
        x=[];
        return
    end
    C=simplify(j/slope); a=simplify(C*subs(invF,omega,0));
    if isempty(symvar(a)) && ~(real(double(a))>0)
        [X,steps,spectrumLatex]=applySpectrum(char(parts(1)),F);
        x=[];
        return
    end
    requireDecay(a);
    base=C*exp(-a*t)*heaviside(t);
    steps=etapeCalcul('Exponentielles causales',{paireFourier('Exponentielles causales')}, ...
        {['C=' latexCalcul(C) ',\quad a=' latexCalcul(a)]},{['X(\omega)=' latexCalcul(F) ',\quad x(t)=' latexCalcul(base)]});
    params={};
    op=char(parts(1));
    if strcmp(op,'t*x(t)')
        x=t*base; X=j*diff(F,omega); rule='Dérivation fréquentielle'; formula='t\,x(t)\longleftrightarrow j\frac{dX}{d\omega}';
    elseif strcmp(op,'x(t)^2')
        x=C^2*exp(-2*a*t)*heaviside(t); X=C^2/(2*a+j*omega); rule='Produit de deux exponentielles causales'; formula='x^2(t)=C^2e^{-2at}u(t)';
    elseif ismember(op,{'x(t)@x(t)','conv(x(t),x(t))'})
        x=C^2*t*exp(-a*t)*heaviside(t); X=F^2; rule='Convolution temporelle'; formula='(x*x)(t)\longleftrightarrow X^2(\omega)';
    else
        m=regexp(op,'^exp\((.+)\)\*x\(t\)$','tokens','once');
        c=regexp(op,'^x\(t\)\*cos\((.+)\)$','tokens','once');
        d=regexp(op,'^diff\(x\(t\),t,(\d+)\)$','tokens','once');
        z=regexp(op,'^x\((.+)\)$','tokens','once');
        if ~isempty(m)
            b=linearRate(parse(m{1})); requireDecay(a-b);
            x=C*exp(-(a-b)*t)*heaviside(t); X=C/(a-b+j*omega);
            params={['b=' latexCalcul(b)]};
            rule='Amortissement'; formula='Y(\omega)=\frac{C}{a-b+j\omega},\quad y(t)=e^{bt}x(t)';
        elseif ~isempty(c)
            b=linearRate(parse(c{1})); x=base*cos(b*t); X=(subs(F,omega,omega-b)+subs(F,omega,omega+b))/2;
            params={['b=' latexCalcul(b)]};
            rule='Modulation par cosinus'; formula='Y(\omega)=\frac{X(\omega-b)+X(\omega+b)}{2}';
        elseif ~isempty(d)
            n=str2double(d{1}); if n>12, error('Ordre pris en charge : 0 à 12.'); end
            x=diff(base,t,n); X=(j*omega)^n*F;
            rule='Dérivation temporelle au sens des distributions'; params={['n=' num2str(n)]}; formula='\frac{d^n x}{dt^n}\longleftrightarrow(j\omega)^n X(\omega)';
        elseif ~isempty(z)
            v=parse(z{1}); b=diff(v,t); c0=subs(v,t,0);
            if has(b,t) || isequal(b,sym(0)), error('Argument affine non constant requis.'); end
            x=subs(base,t,v); X=exp(j*omega*c0/b)*subs(F,omega,omega/b)/abs(b);
            params={['b=' latexCalcul(b) ',\quad t_0=-\frac{c}{b}=' latexCalcul(-c0/b)]};
            rule='Changement d’échelle et décalage'; formula='x(b(t-t_0))\longleftrightarrow\frac{e^{-j\omega t_0}}{|b|}X\left(\frac{\omega}{b}\right)';
        else
            error('Opération sur x(t) non reconnue.');
        end
    end
    switch rule
        case 'Dérivation fréquentielle', rule='Dérivée'; ref=paireFourier('Dérivée fréquentielle');
        case 'Dérivation temporelle au sens des distributions', rule='Dérivée'; ref=paireFourier(rule);
        case 'Convolution temporelle', rule='Convolution'; ref=paireFourier(rule); formula='(x\circledast x)(t)\longleftrightarrow X^2(\omega)';
        case 'Modulation par cosinus', rule='Modulation'; ref=paireFourier(rule);
        case 'Changement d’échelle et décalage', rule='Changement d’échelle · Décalage'; ref=paireFourier('Changement d’échelle');
        case 'Produit de deux exponentielles causales', rule='Exponentielles causales'; ref=paireFourier(rule);
        otherwise, ref=paireFourier(rule);
    end
    spectrumLatex=latexCalcul(simplify(X));
    steps=[steps etapeCalcul(rule,{ref,formula},params,{['Y(\omega)=' spectrumLatex]})];
    return
end
x=parse(char(parts(1))); X=sym(0);
expanded=expand(x,'ArithmeticOnly',true);
kids=children(expanded);
if numel(kids)>1 && isequal(sum([kids{:}]),expanded)
    terms=kids;
else
    terms={expanded};
end
for k=1:numel(terms)
    q=terms{k}; node=findSymType(q,'dirac');
    if ~isempty(node)
        if numel(node)~=1, error('Utiliser une somme de Dirac pondérés.'); end
        args=children(node); arg=args{end}; b=diff(arg,t);
        if has(b,t) || isequal(b,sym(0)), error('Argument affine requis pour le Dirac.'); end
        c=-subs(arg,t,0)/b; A=simplify(subs(q,node,1)); A=subs(A,t,c)/abs(b);
        Y=A*exp(-j*omega*c); lines(end+1,:)=[c A];
        rule='Dirac et décalage'; formula='A\delta(t-t_0)\ \longleftrightarrow\ Ae^{-j\omega t_0}';
    else
        e=findSymType(q,'exp'); step=findSymType(q,'heaviside'); cosine=findSymType(q,'cos');
        if numel(e)~=1 || numel(step)>1 || numel(cosine)>1, error('Forme exponentielle non reconnue.'); end
        p=children(e); p=p{1}; A=simplify(q/e);
        if isempty(step)
            a=simplify(-subs(p,t,1));
            if ~isAlways(simplify(p+a*abs(t))==0,'Unknown','false') || has(A,t), error('Préciser le support de l’exponentielle.'); end
            requireDecay(a);
            Y=A*(1/(a+j*omega)+1/(a-j*omega));
            rule='Exponentielle bilatérale et linéarité'; formula='e^{-a|t|}=e^{-at}u(t)+e^{at}u(-t)';
        else
            h=children(step); direction=linearRate(h{1}); A=simplify(subs(A,step,1));
            if ~isequal(direction,sym(1)) && ~isequal(direction,sym(-1)), error('Utiliser u(t) ou u(-t).'); end
            a=-direction*linearRate(p); requireDecay(a);
            F=@(w) 1/(a+direction*j*w);
            if isempty(cosine)
                Y=A*F(omega); rule='Exponentielle unilatérale'; formula='e^{-at}u(t)\ \longleftrightarrow\ \frac{1}{a+j\omega}';
                if direction==-1, formula='e^{at}u(-t)\ \longleftrightarrow\ \frac{1}{a-j\omega}'; end
            else
                c=children(cosine); b=linearRate(c{1}); A=simplify(subs(A,cosine,1));
                Y=A*(F(omega-b)+F(omega+b))/2;
                rule='Paire exponentielle puis modulation par cosinus'; formula='Y(\omega)=\frac{X(\omega-b)+X(\omega+b)}{2}';
            end
            if has(A,t), error('Le coefficient doit être indépendant du temps.'); end
        end
    end
    X=X+Y;
    if ~isempty(node)
        params={['A=' latexCalcul(A) ',\quad t_0=' latexCalcul(c)]};
    else
        params={['A=' latexCalcul(A) ',\quad a=' latexCalcul(a)]};
        if ~isempty(cosine), params{end+1}=['\omega_0=' latexCalcul(b)]; end
    end
    switch rule
        case 'Dirac et décalage', rule='Dirac décalé'; refs={paireFourier(rule)};
        case 'Exponentielle bilatérale et linéarité', rule='Linéarité'; refs={paireFourier(rule),paireFourier('Exponentielles causales')};
        case 'Paire exponentielle puis modulation par cosinus', rule='Modulation'; refs={paireFourier(rule),paireFourier('Exponentielles causales')};
        otherwise
            rule='Exponentielles causales'; refs={paireFourier(rule)};
            if direction==-1, rule='Inversion'; refs=[{paireFourier(rule)} refs]; end
    end
    timeLatex=latexCalcul(q);
    termLatex=latexCalcul(Y);
    steps=[steps etapeCalcul(rule,[refs {formula}],params,{['\mathcal{F}\{' timeLatex '\}=' termLatex]})]; %#ok<AGROW>
end
if numel(terms)>1
    steps=[etapeCalcul('Linéarité',{paireFourier('Linéarité')},{},{}) steps];
end


if nargout>=6
    shown=simplify(X);
    % Réutiliser le rendu du terme uniquement si la forme affichée est identique.
    if isscalar(terms) && isequal(shown,Y)
        spectrumLatex=termLatex;
    else
        spectrumLatex=latexCalcul(shown);
    end
end

    function [Y,rows,spectrumLatex]=applySpectrum(op,F)
        derivative=regexp(op,'^diff\(x\(t\),t,(\d+)\)$','tokens','once');
        affine=regexp(op,'^x\((.+)\)$','tokens','once');
        params={};
        if ~isempty(derivative)
            order=str2double(derivative{1});
            if order>12, error('Ordre pris en charge : 0 à 12.'); end
            names={'Dérivée'};
            params={['n=' num2str(order)]};
            Y=(j*omega)^order*F;
            formula='Y(\omega)=(j\omega)^n X(\omega)';
        elseif strcmp(op,'t*x(t)')
            names={'Dérivée fréquentielle'};
            Y=j*diff(F,omega);
            formula='Y(\omega)=j\frac{dX(\omega)}{d\omega}';
        elseif ismember(op,{'x(t)@x(t)','conv(x(t),x(t))'})
            if ~isempty(findSymType(F,'dirac'))
                error('Le produit de spectres à raies n’est pas pris en charge.');
            end
            names={'Convolution'};
            Y=F^2;
            formula='Y(\omega)=X(\omega)^2';
        elseif ~isempty(affine)
            arg=parse(affine{1});
            offset=subs(arg,t,0);
            scale=linearRate(arg-offset);
            if isequal(scale,sym(0)), error('Le facteur d’échelle doit être non nul.'); end
            delay=-offset/scale;
            names={'Changement d’échelle','Décalage'};
            params={['a=' latexCalcul(scale) ',\quad t_0=' latexCalcul(delay)]};
            Y=exp(-j*omega*delay)*subs(F,omega,omega/scale)/abs(scale);
            formula='Y(\omega)=\frac{e^{-j\omega t_0}}{|a|}X\left(\frac{\omega}{a}\right)';
        else
            error('Pour ce spectre, utiliser la dérivation, le changement d’échelle ou la convolution avec lui-même.');
        end
        refs=cellfun(@paireFourier,names,'UniformOutput',false);
        inputLatex=latexCalcul(F);
        spectrumLatex=latexCalcul(simplify(Y));
        rows=etapeCalcul(strjoin(names,' · '),refs,params, ...
            {['X(\omega)=' inputLatex],formula,['Y(\omega)=' spectrumLatex]});
    end

    function value=parse(input)
        value=expressionRationnelleZ(input);
        value=subs(value,[sym('t') sym('omega')],[t omega]);
        for ii=1:numel(known)
            p=regexp(known{ii},'^\s*([A-Za-z]\w*)\s*=\s*(.+)$','tokens','once');
            if isempty(p) || ismember(p{1},{'t','omega','pi'}), error('Utiliser un paramètre de la forme a=3.'); end
            b=expressionRationnelleZ(p{2});
            if ~isempty(symvar(b)) || ~isfinite(double(b)) || ~isreal(double(b)), error('Valeur réelle finie requise.'); end
            value=subs(value,sym(p{1}),b);
        end
    end
    function rate=linearRate(y)
        rate=diff(y,t);
        if has(rate,t) || ~isAlways(subs(y,t,0)==0,'Unknown','false'), error('Argument attendu sous la forme b*t, reçu : %s.',char(y)); end
    end
    function requireDecay(a0)
        if isempty(symvar(a0)) && ~(real(double(a0))>0), error('La partie réelle du taux de décroissance doit être positive.'); end
        conditions{end+1}=['\operatorname{Re}\left(' latexCalcul(a0) '\right)>0'];
    end
end

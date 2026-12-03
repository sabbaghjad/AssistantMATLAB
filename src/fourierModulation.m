function [rows,answers,data,copyText]=fourierModulation(raw,parameters)
% Modulation par cosinus et opérations composées sur le spectre.
if nargin<2, parameters={}; end
parts=split(string(raw),';');
[a,scale,c,T,extra,affine,nb,delays]=parametresSignal(parts(2:end));
data=struct('time',[],'spectrum',[],'discrete',false);
copyText='';
input=regexprep(char(parts(1)),'\s+','');
input=strrep(input,'\*','*');
product=regexp(input,'^(.+)\*cos\((.+)\)$','tokens','once');
if ~isempty(product)
    operand=product{1};
    if ~ismember(operand,{'x(t)','X(w)','x(w)','X(omega)'})
        if isempty(regexp(operand,'\<(w|omega)\>','once'))
            error('Saisir x(t)*cos(...) ou (expression de X(w))*cos(...).');
        end
        if startsWith(operand,'(') && endsWith(operand,')'), operand=operand(2:end-1); end
        extra=[string(operand);extra];
    end
    modulation=product(2);
else
    modulation=regexp(input,'^cos\((.+)\)$','tokens','once');
end
if isempty(modulation), error('Saisir un cosinus de la forme cos(b*t+phi).'); end
if numel(extra)>1, error('Donner une seule définition de X(w).'); end
t=sym('t','real');
phase=subs(expressionRationnelleZ(modulation{1}),sym('t'),t);
b=diff(phase,t); phi=subs(phase,t,0);
if ~isempty(symvar([b phi])) || ~isAlways(phase==b*t+phi)
    error('Le cosinus doit avoir une pulsation et une phase constantes.');
end
leftShift=latexCalcul(sym('omega','real')-b);
rightShift=latexCalcul(sym('omega','real')+b);
firstPhase=phaseExponentielle(phi,'');
secondPhase=phaseExponentielle(-phi,'');
firstTime=phaseExponentielle(b,'t');
secondTime=phaseExponentielle(-b,'t');
sumTerms=[firstPhase 'X(' leftShift ')+' secondPhase 'X(' rightShift ')'];
formula=['Y(\omega)=\frac{1}{2}\left[' sumTerms '\right]'];
rows={{'title','1. Écrire les identités d’Euler'}, ...
    {'eq','\cos(\theta)=\frac{e^{j\theta}+e^{-j\theta}}{2},\quad\sin(\theta)=\frac{e^{j\theta}-e^{-j\theta}}{2j}'}, ...
    {'eq',['\theta=\omega_0t+\phi,\quad\omega_0=' latexCalcul(b) ',\quad\phi=' latexCalcul(phi)]}, ...
    {'eq',['\cos\left(' latexCalcul(phase) '\right)=\frac{1}{2}\left[' firstTime firstPhase '+' secondTime secondPhase '\right]']}, ...
    {'title','Modulation'}, ...
    {'eq',paireFourier('Modulation')}, ...
    {'eq',['\mathcal{F}\{x(t)' firstTime '\}=X(' leftShift ')']}, ...
    {'eq',['\mathcal{F}\{x(t)' secondTime '\}=X(' rightShift ')']}, ...
    {'title','Linéarité'},{'eq',paireFourier('Linéarité')},{'eq',formula}};
answers={formula};
compact=false;
if ~isempty(extra)
    spectrum=regexprep(char(extra(1)),'^\s*[Xx]\((w|omega)\)\s*=','');
    if ~isempty(regexpi(spectrum,'(?:rect|trian)\(','once'))
        try
            sol=fourierFenetres(regexprep(spectrum,'\<(w|omega)\>','t'),parameters,false);
            bounds=double([sol.terms.center])+[-1;1].*double([sol.terms.width])/2;
            compact=all(isfinite(bounds),'all') && all(ismember({sol.terms.shape},{'rect','trian'}));
        catch
            % Une expression composée passe par la saisie symbolique.
        end
    end
    omega=sym('omega','real');
    X=expressionSpectrale(spectrum,omega,parameters);
    shifted=(exp(sym(1i)*phi)*subs(X,omega,omega-b) ...
        +exp(-sym(1i)*phi)*subs(X,omega,omega+b))/2;
    result=shifted;
    if affine
        result=sym(a)/abs(sym(scale))*exp(sym(1i)*omega*sym(c/scale))*subs(shifted,omega,omega/sym(scale));
    end
    if isempty(T)
        copyText=['X(w)=' char(subs(result,omega,sym('w')))];
        if ~affine && isempty(parameters) && ~isempty(regexpi(spectrum,'(?:rect|trian)\(','once'))
            wCopy=sym('w');
            left=regexprep(spectrum,'\<(w|omega)\>',['(' char(wCopy-b) ')']);
            right=regexprep(spectrum,'\<(w|omega)\>',['(' char(wCopy+b) ')']);
            copyText=sprintf('X(w)=(exp(1i*(%s))*(%s)+exp(-1i*(%s))*(%s))/2', ...
                char(phi),left,char(phi),right);
        end
    end
    if ~compact
        expanded=['Y(\omega)=' latexCalcul(shifted)];
        rows=[rows etapeCalcul('Substitution du spectre',{}, ...
            {['X(\omega)=' latexCalcul(X)]},{expanded})];
        answers{1}=expanded;
        if isempty(T) && isempty(setdiff(symvar(result),omega)) && isempty(findSymType(result,'dirac'))
            bound=max(10,2*abs(double(b))+2)*abs(scale);
            w=linspace(-bound,bound,2401);
            try
                fn=matlabFunction(result,'Vars',omega);
                values=arrayfun(fn,w);
                for idx=find(~isfinite(values))
                    values(idx)=double(limit(result,omega,w(idx)));
                end
                data.spectrum=[w;abs(values)];
            catch
                rows{end+1}={'text','Le tracé numérique est indisponible pour cette expression.'};
            end
        else
            rows{end+1}={'text','Le résultat est donné sous forme analytique pour ce spectre.'};
        end
    end
end
if compact
    Y=@(w) (exp(1i*double(phi))*fourierCourbes(sol.terms,w-double(b),[]) ...
        +exp(-1i*double(phi))*fourierCourbes(sol.terms,w+double(b),[]))/2;
    support=sort(scale*[min(bounds,[],'all')-abs(double(b)),max(bounds,[],'all')+abs(double(b))]);
    Z=@(w) a/abs(scale)*exp(1i*w*c/scale).*Y(w/scale);
    w=linspace(support(1)-1,support(2)+1,2401);
    data.spectrum=[w;abs(Z(w))];
    module=['|Y(\omega)|=\frac{1}{2}\left|' sumTerms '\right|'];
    rows(end+1:end+3)={{'title','3. Tracer le module'},{'eq','|Y(\omega)|=\sqrt{\Re\{Y(\omega)\}^2+\Im\{Y(\omega)\}^2}'},{'eq',module}};
end
name='Y';
if affine
    name='Z';
    changed=['Z(\omega)=' strtrim(latexCalcul(sym(a/abs(scale)))) ...
        phaseExponentielle(sym(c/scale),'\omega') 'Y\left(\frac{\omega}{' latexCalcul(sym(scale)) '}\right)'];
    rows(end+1:end+3)={{'title','Transformer le signal modulé'}, ...
        {'eq','z(t)=a\,y(bt+c)\ \longleftrightarrow\ \frac{a}{|b|}e^{j\omega\frac{c}{b}}Y\left(\frac{\omega}{b}\right)'},{'eq',changed}};
    answers{end+1}=changed;
    if ~isempty(extra) && ~compact
        answers{end+1}=['Z(\omega)=' latexCalcul(result)];
        rows{end+1}={'eq',answers{end}};
    end
end
if ~isempty(T)
    [rows,answers,spacing]=periodicRows(rows,answers,T,name);
    if compact
        first=floor(support(1)/spacing)-1; last=ceil(support(2)/spacing)+1;
        if last-first>10000, error('Trop de raies à afficher. Réduire la période ou la largeur du spectre.'); end
        k=first:last;
        w=spacing*k;
        weights=spacing*Z(w);
        data.spectrum=[w;abs(weights)]; data.discrete=true;
        t=linspace(-nb*T/2,nb*T/2,min(100001,300*nb+1));
        samples=zeros(size(t));
        for n=1:numel(w), samples=samples+weights(n)*exp(1i*w(n)*t)/(2*pi); end
        if ~isempty(delays)
            samples=zeros(size(t));
            for index=delays
                u=scale*(t-index*T)+c;
                [~,inverse]=fourierCourbes(sol.terms,[],-u);
                samples=samples+a*inverse/(2*pi).*cos(double(b)*u+double(phi));
            end
        end
        data.time=[t;real(samples)];
        if max(abs(imag(samples)))>1e-12, data.time(3,:)=imag(samples); end
    end
end
return
end

function [rows,answers,spacing]=periodicRows(rows,answers,T,name)
spacing=2*pi/T;
rows(end+1:end+6)={{'title','Signal périodique'},{'eq',paireFourier('Signal périodique')}, ...
    {'eq',['\omega_0=\frac{2\pi}{T},\quad T=' latexCalcul(sym(T)) ',\quad\omega_0=' latexCalcul(2*sym(pi)/sym(T))]}, ...
    {'eq',['F_n=\frac{1}{T}' name '(n\omega_0)=\frac{1}{' latexCalcul(sym(T)) '}' name '\left(' latexCalcul(2*sym(pi)/sym(T)) 'n\right)']}, ...
    {'title','Transformée du signal périodique'},{'eq','X(\omega)=2\pi\sum_{n=-\infty}^{\infty} F_n\delta(\omega-n\omega_0)'}};
answers(end+1:end+2)={rows{end-2}{2},rows{end}{2}};
end


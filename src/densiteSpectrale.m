function [rows,curve,X,formula]=densiteSpectrale(raw,known)
% Fenêtre [L,R] et enveloppe A exp(-at), paramètres réels.
t=sym('t','real');
src=regexprep(char(raw),'\s+','');
src=regexprep(src,'^x\(t\)=','');
src=regexprep(src,'(?:echelon|u)\(','u(','ignorecase');
m=regexp(src,'^(?<gain>.*?)\*?[\[(]u\((?<left>[^()]*)\)-u\((?<right>[^()]*)\)[\])]$','names','once');
if isempty(m), error('Saisir A*(u(t)-u(t-1)) ou A*exp(-a*t)*(u(t)-u(t-1)).'); end
g=m.gain; if isempty(g), g='1'; end
env=expressionRationnelleZ(g); L=simplify(t-expressionRationnelleZ(m.left)); R=simplify(t-expressionRationnelleZ(m.right));
for k=1:numel(known)
    p=split(string(known{k}),'=');
    if numel(p)~=2 || isempty(regexp(p(1),'^[A-Za-z]\w*$','once')) || p(1)=="t", error('Utiliser une valeur comme a=2.'); end
    val=str2double(p(2)); if ~isfinite(val), error('Valeur réelle finie requise.'); end
    env=subs(env,sym(p(1)),val); L=subs(L,sym(p(1)),val); R=subs(R,sym(p(1)),val);
end
A=subs(env,t,0); a=simplify(-diff(env,t)/env);
if isequal(env,sym(0)), a=sym(0); end
if any(has([L R a],t)) || ~isAlways(simplify(env-A*exp(-a*t))==0), error('La fenêtre doit multiplier une constante ou une exponentielle réelle.'); end
T=simplify(R-L);
if any(isAlways(imag([A a L R])~=0,'Unknown','false'))
    error('Cette démarche utilise une amplitude, un taux et des bornes réels.');
end
if isAlways(T<=0,'Unknown','false'), error('La borne droite doit dépasser la borne gauche.'); end
rows={{'title','Fenêtre par différence d’échelons'},{'eq','u(t-L)-u(t-R)=\Pi_{R-L}\left(t-\frac{L+R}{2}\right)'}, ...
    {'eq',['L=' latexCalcul(L) ',\quad R=' latexCalcul(R) ',\quad \tau=R-L=' latexCalcul(T) '>0']}, ...
    {'title','Définition de la transformée de Fourier'},{'eq','X(\omega)=\int_{-\infty}^{\infty}x(t)e^{-j\omega t}\,dt'}, ...
    {'eq',['X(\omega)=\int_{' latexCalcul(L) '}^{' latexCalcul(R) '}' latexCalcul(env) '\,e^{-j\omega t}\,dt']}};
hasDecay=~isAlways(a==0,'Unknown','false');
decay='';
if hasDecay, decay=latexCalcul(-a*T); end
frequency='j\omega';
if ~isAlways(T==1,'Unknown','false'), frequency=['j\omega\left(' latexCalcul(T) '\right)']; end
positive=['\left(1-e^{' decay '+' frequency '}\right)'];
negative=['\left(1-e^{' decay '-' frequency '}\right)'];
if isempty(decay), positive=strrep(positive,'^{+','^{'); end

rate='j\omega';
denominator='\omega^2';
if hasDecay
    rate=[latexCalcul(a) '+j\omega'];
    denominator=[latexCalcul(a^2) '+\omega^2'];
end
startFactor='';
energyFactor='';
if ~isAlways(L==0,'Unknown','false')
    startFactor=['e^{-\left(' rate '\right)\left(' latexCalcul(L) '\right)}'];
    if hasDecay, energyFactor=latexCalcul(exp(-2*a*L)); end
end
gain=latexCalcul(A);
energyGain=latexCalcul(A^2);
if isAlways(A==1,'Unknown','false'), gain=''; end
if isAlways(A^2==1,'Unknown','false'), energyGain=''; end
rows(end+1:end+2)={{'text','Évaluer la primitive aux deux bornes. Mettre le terme de la borne gauche en facteur.'}, ...
    {'eq',['X(\omega)=\frac{' gain startFactor negative '}{' rate '}']}};
rows(end+1:end+3)={{'title','Densité spectrale d’énergie'}, ...
    {'eq','P_D(\omega)=|X(\omega)|^2=X(\omega)X(-\omega)'}, ...
    {'eq',['P_D(\omega)=X(\omega)X(-\omega)=\frac{' energyGain energyFactor positive negative '}{' denominator '}']}};
if ~isAlways(a~=0,'Unknown','false')
    rows{end+1}={'text','Lorsque le dénominateur s’annule en ω = 0, prendre la limite. La densité vaut alors le carré de l’aire de la porte.'};
    rows{end+1}={'eq',['P_D(0)=' latexCalcul(A^2*T^2) '\quad\mathrm{si}\quad a=0']};
end
w=sym('omega','real');
q=a+1i*w;
X=A*exp(-q*L)*(1-exp(-q*T))/q;
formula=rows{end}{2};
for k=1:numel(rows)
    if strcmp(rows{k}{1},'eq') && startsWith(rows{k}{2},'P_D(\omega)=X(')
        formula=rows{k}{2};
        break
    end
end
curve=[];
if isempty(symvar([A a L R]))
    A=double(A); a=double(a); L=double(L); T=double(T);
    w=linspace(-max(12*pi/T,3*abs(a)),max(12*pi/T,3*abs(a)),1601); q=a+1i*w;
    samples=zeros(size(q)); nz=q~=0; samples(nz)=A*exp(-q(nz)*L).*(-expm1(-q(nz)*T))./q(nz); samples(~nz)=A*T;
    curve=[w;abs(samples).^2];
end
end

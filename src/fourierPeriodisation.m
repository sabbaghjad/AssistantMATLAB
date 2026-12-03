function [rows,answers,data]=fourierPeriodisation(raw)
% Périodiser un motif et calculer les coefficients de sa série de Fourier.
parts=split(string(raw),';');
[a,scale,c,T,extra,affine,nb,delays]=parametresSignal(parts(2:end));
data=struct('time',[],'spectrum',[],'discrete',false);
if isempty(T) || ~isempty(extra), error('Ajouter la période après le motif, par exemple ; T=11.'); end
spectral=~isempty(regexp(char(parts(1)),'\<(w|omega)\>','once'));
motif=regexprep(char(parts(1)),'\<(w|omega)\>','t');
sol=fourierFenetres(motif,{},false);
if ~all(ismember({sol.terms.shape},{'rect','trian'})) || any(~cellfun(@isempty,{sol.terms.mod}))
    error('Saisir un motif formé de rectangles et de triangles non modulés.');
end
if affine && ~spectral
    for idx=1:numel(sol.terms)
        sol.terms(idx).amp=a*sol.terms(idx).amp;
        sol.terms(idx).center=(sol.terms(idx).center-c)/scale;
        sol.terms(idx).width=sol.terms(idx).width/abs(scale);
    end
end
base=latexFenetre(sol);
center=double([sol.terms.center]); widths=double([sol.terms.width]);
L=min(center-widths/2); R=max(center+widths/2);
w0=2*sym(pi)/sym(T);
mid=(L+R)/2; if spectral, mid=-c/scale; end
t=mid+linspace(-nb*T/2,nb*T/2,min(100001,1200*nb+1));
samples=zeros(size(t));
if spectral
    band=sort(scale*[L R]);
    k=ceil(band(1)/double(w0)):floor(band(2)/double(w0));
    w=double(w0)*k;
    X=a/abs(scale)*exp(1i*w*c/scale).*fourierCourbes(sol.terms,w/scale,[]);
    if isempty(delays)
        for j=1:numel(k), samples=samples+X(j)/T*exp(1i*w(j)*t); end
    else
        for index=delays
            [~,inverse]=fourierCourbes(sol.terms,[],-(scale*(t-index*T)+c));
            samples=samples+a*inverse/(2*pi);
        end
    end
else
    if isempty(delays), indices=ceil((t(1)-R)/T):floor((t(end)-L)/T); else, indices=delays; end
    for index=indices, samples=samples+fourierCourbes(sol.terms,t-index*T,[]); end
    k=-15:15; w=double(w0)*k;
    [~,X]=fourierCourbes(sol.terms,[],w);
end
data.time=[t;real(samples)]; data.spectrum=[w;abs(X)*(2*pi/T)]; data.discrete=true;
if any(abs(imag(samples))>1e-12), data.time(3,:)=imag(samples); end
period=['T=' latexCalcul(sym(T))];
formula='X(\omega)=2\pi\sum_{n=-\infty}^{\infty}F_n\delta(\omega-n\omega_0)';
arg=['\left(' latexCalcul(w0) 'n\right)'];
if spectral
    arg=['\left(' latexCalcul(w0/sym(scale)) 'n\right)'];
    gain=latexCalcul(sym(a)/(abs(sym(scale))*sym(T)));
    phase=''; if c~=0, phase=phaseExponentielle(w0*sym(c)/sym(scale),'n'); end
else
    gain=latexCalcul(1/sym(T)); phase='';
end
fn=['F_n=' gain phase '\left[' strrep(base,'\omega',arg) '\right]'];
if spectral
    % The input shapes already live in frequency. Evaluate their shapes, not their transforms.
    shapeFormula=latexFenetre(sol,true);
    fn=['F_n=' gain phase '\left[' strrep(shapeFormula,'t-', [arg '-']) '\right]'];
end
rows={{'title','1. Période et pulsation'},{'eq','\omega_0=\frac{2\pi}{T}'},{'eq',[period ',\quad\omega_0=' latexCalcul(w0)]}, ...
    {'title','Signal périodique'},{'eq',paireFourier('Signal périodique')},{'eq','F_n=\frac{1}{T}X_{\rm motif}(n\omega_0)'},{'eq',fn}, ...
    {'title','3. Spectre du signal périodique'},{'eq',formula}};
if ~spectral
    pieces=arrayfun(@(term) latexFenetre(struct('terms',term)),sol.terms,'UniformOutput',false);
    rows=[demarcheFormes(sol.terms,pieces,'X_{\rm motif}') rows];
end
if ~isempty(delays), rows{end+1}={'text',['Copies du tracé temporel (indices n) : ' num2str(delays)]}; end
answers={period,fn,formula};
end


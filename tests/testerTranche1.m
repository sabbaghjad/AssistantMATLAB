function testerTranche1
% Vérifier les résultats du cours, les frontières et les entrées publiques.
energy='20*exp(-2*t)*u(t); bandes=0,2*sqrt(3); miroir=oui; facteur=40';
[~,formula,~,copy,band]=fourierEnergie(energy,'bande',{},true);
assert(contains(formula,'\frac{2}{3}') && contains(copy,'E_totale=4000') && contains(copy,'proportion=2/3'));
assert(abs(band.bands(1,1)+2*sqrt(3))<eps(4) && size(band.bands,1)==2);
[~,~,~,zero,withoutPlot]=fourierEnergie('X(omega)=0; bandes=0,1','bande',{},false);
assert(strcmp(zero,'E_bande=0') && isempty(withoutPlot));
[~,gaussian]=fourierEnergie('X(omega)=exp(-omega^2); bandes=-1,1','bande',{},false);
assert(contains(gaussian,'\approx') && ~contains(gaussian,'\frac{19}{20}'));

discrete='H(z)=3*(1+z^-2); support=causal; Fe=120';
Z=reponseFrequentielle(discrete,'Z',true);
assert(contains(Z.rows{2}{2},'z^{-2}'));
assert(Z.status==1 && all(isAlways(Z.frequencies==[0 30 60])) && all(isAlways(abs(Z.values)==[6 0 6])));
assert(numel(Z.plots)==2 && abs(Z.plots{1}.x(end)-60)<1e-12);
notch=['H(z)=(1-sqrt(2)*q+q^2)*(1+q/sqrt(2)); ' ...
    'support=causal; Fe=480; points=0,60,240'];
Z=reponseFrequentielle(notch,'Z',false);
assert(isAlways(Z.values(2)==0) && isAlways(abs(Z.values(1))==abs(Z.values(3))));
cut=reponseFrequentielle('Fe=480; f0=60','Z',true,true);
assert(strcmp(cut.answers{1},'H(z)=1-\sqrt{2}z^{-1}+z^{-2}'));
assert(all(isAlways(cut.frequencies==[0 60 240])) && isAlways(cut.values(2)==0));
assert(any(abs(cut.plots{1}.x-60)<1e-12 & cut.plots{1}.y==0));
assert(isAlways(cut.values(1)==2-sqrt(sym(2))) && isAlways(cut.values(end)==2+sqrt(sym(2))));
relire=reponseFrequentielle([cut.copy '; Fe=480; points=0,60,240'],'Z',false);
assert(all(isAlways(relire.values==cut.values)));
for f={'0','137','500'}
    other=reponseFrequentielle(['f0=' f{1} '; Fe=1000'],'Z',false,true);
    assert(isempty(other.plots) && isAlways(other.values(other.frequencies==str2double(f{1}))==0));
end
try
    reponseFrequentielle('Fe=480; f0=241','Z',false,true);
    error('test:frequenceNonRefusee','Une fréquence hors bande a été acceptée.');
catch err
    assert(contains(err.message,'entre 0 et Fe/2'));
end
unstable='H(z)=(1-3*q/2)/(1-7*q/2+q^2/2); support=causal';
U=reponseFrequentielle(unstable,'Z',true);
assert(U.status==0 && isempty(U.values) && isempty(U.plots));
U=reponseFrequentielle([unstable '; formelle; points=0,pi'],'Z',false);
assert(U.status==0 && numel(U.values)==2);
edge=reponseFrequentielle('1/(1-q); support=causal; formelle','Z',false);
assert(edge.status==0 && isnan(double(edge.values(1))));
near=reponseFrequentielle(['1/((z-1+2^-60)*(z-1-2^-60)); ' ...
    'rocMin=1-2^-60; rocMax=1+2^-60; points=0'],'Z',true);
assert(near.status==1 && isAlways(near.values(1)==-sym(2)^120));
assert(near.plots{1}.y(1)==2^120);

continuous='H(s)=s^2/(s+10)^2; support=causal; points=10';
L=reponseFrequentielle(continuous,'Laplace',true);
assert(isAlways(L.values==sym(1i)/2) && numel(L.plots)==2 && L.plots{1}.log);
assert(numel(L.plots{1}.extra)==numel(L.plots{1}.x));

fourier="y'(t)+y(t)=x(t); x(t)=sinc(t)/pi";
F=reponseFrequentielle(fourier,'Fourier',true);
w=sym('omega','real');
assert(all(isAlways(subs(F.response,w,[0 2])==[1 0])) && numel(F.plots)==3);
F=reponseFrequentielle('H(omega)=1/(1+1i*omega); X(omega)=rect(omega,2)+2*delta(omega-1)', ...
    'Fourier',true);
assert(all(isAlways(F.lines==[1 1-sym(1i)])) && size(F.plots{3}.lines,1)==1);

fig=AssistantMATLAB; cleanup=onCleanup(@() delete(fig));
mode=findall(fig,'Type','uidropdown','Value','Fourier');
op=findall(fig,'Type','uidropdown','Value','Directe');
input=findall(fig,'Tag','equationSignal');
button=findall(fig,'Tag','resoudre');
draw=findall(fig,'Tag','tracerGraphiques');
draw.Value=true;
scenarios={'Fourier','Énergie',energy,'Spectre de Fourier'; ...
    'Fourier','Réponse fréquentielle',char(fourier),'Réponse fréquentielle'; ...
    'Z','Réponse fréquentielle',discrete,'Réponse fréquentielle'; ...
    'Laplace','Réponse fréquentielle',continuous,'Réponse fréquentielle'};
for k=1:size(scenarios,1)
    [domain,operation,expression,tabName]=deal(scenarios{k,:});
    if ~strcmp(mode.Value,domain)
        mode.Value=domain; mode.ValueChangedFcn(mode,[]);
    end
    op.Value=operation; op.ValueChangedFcn(op,[]);
    if strcmp(domain,'Z'), assert(strcmp(input.Value,extractBefore(discrete,';'))); end
    if strcmp(operation,'Énergie')
        control=findall(fig,'Tag','zInterpretation'); control.Value='bande'; control.ValueChangedFcn(control,[]);
    end
    input.Value=expression; button.ButtonPushedFcn(button,[]); drawnow;
    labels=findall(fig,'Type','uilabel');
    assert(~any(arrayfun(@(h) any(contains(string(h.Text),'Resolution impossible')),labels)),expression);
    tab=findall(fig,'Type','uitab','Title',tabName);
    assert(isscalar(tab) && ~isempty(findall(tab,'Type','line')),expression);
end
mode.Value='Z'; mode.ValueChangedFcn(mode,[]);
op.Value='Réponse fréquentielle'; op.ValueChangedFcn(op,[]);
control=findall(fig,'Tag','zInterpretation');
control.Value='coupeBande'; control.ValueChangedFcn(control,[]);
assert(isempty(input.Value));
example=findall(fig,'Tag','exempleSaisie'); example.ButtonPushedFcn(example,[]);
assert(strcmp(findall(fig,'Tag','saisie_Fe').Value,'480'));
assert(strcmp(findall(fig,'Tag','saisie_f0').Value,'60'));
button.ButtonPushedFcn(button,[]); drawnow;
answer=findall(fig,'Tag','resultatMathematique');
assert(any(contains(answer.Text,'H(z)=1-\sqrt{2}z^{-1}+z^{-2}')));
control.Value='analyse'; control.ValueChangedFcn(control,[]);
assert(strcmp(input.Value,extractBefore(discrete,';')));
end

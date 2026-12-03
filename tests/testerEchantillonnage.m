function testerEchantillonnage
% Vérification des onglets et comparaison des courbes avec la somme directe.
fig=AssistantMATLAB;
cleanup=onCleanup(@() delete(fig));
op=findall(fig,'Type','uidropdown','Value','Directe');
answerTab=findall(fig,'Type','uitab','Title','Réponse');
run=findall(fig,'Tag','resoudre');
box=findall(fig,'Tag','equationSignal');
op.Value='Énergie'; op.ValueChangedFcn(op,[]);
method=findall(fig,'Type','uidropdown','Tag','zInterpretation');
method.Value='parseval';
energyCases={
    'sinc(t)',{'\pi\,\Pi_{2}','<\infty'}
    '2*sinc(3*t)',{'\Pi_{6}','<\infty'}
    'omega0*sinc(omega0*t)^2',{'\Lambda_{','\omega_0','<\infty'}
    '2*sinc(3*t)^2',{'\Lambda_{12}','<\infty'}
};
for k=1:size(energyCases,1)
    box.Value=energyCases{k,1}; run.ButtonPushedFcn(run,[]);
    verifierReponse(fig,answerTab,energyCases{k,2},box.Value);
    assert(isempty(findall(fig,'Type','line')));
end

op.Value='Échantillonnage'; op.ValueChangedFcn(op,[]);
sampleCases={
    'omega0*sinc(omega0*t)^2',{'\frac{\pi}{T_e}','\sum_{k=-\infty}^{\infty}'}
    '2*sinc(3*t)^2',{'\Lambda_{12}','\sum_{k=-\infty}^{\infty}'}
};
for k=1:size(sampleCases,1)
    box.Value=sampleCases{k,1}; run.ButtonPushedFcn(run,[]);
    verifierReponse(fig,answerTab,sampleCases{k,2},box.Value);
end

box.Value='4cos(20t)+2sin(40t); omegae=100';
run.ButtonPushedFcn(run,[]);
verifierReponse(fig,answerTab,{'X_e(\omega)','\delta'},box.Value);
raies=findall(fig,'Type','stem');
central=abs(raies.XData)<50;
assert(isequal(reshape(raies.XData(central),1,[]),[-40 -20 20 40]));
assert(max(abs(reshape(raies.YData(central),1,[])-[100 200 200 100]))<1e-10);
[~,raies,~,sampledLines]=fourierEchantillonnage('4*cos(20*t)+2*sin(40*t); omegae=60','Échantillonnage');
central=abs(raies.w)<30;
assert(isequal(reshape(raies.w(central),1,[]),[-20 20]));
assert(max(abs(raies.y(central)-60*sqrt(5)))<1e-10);
[~,raies]=fourierEchantillonnage('sin(20*t); omegae=40','Échantillonnage');
assert(isscalar(raies) && raies.discrete && isempty(raies.w));
[~,compared]=comparerSpectres([sampledLines '; X(omega)=exp(-omega^2)']);
assert(isequal([compared.discrete],[true false]));
for input={'x(t)=exp(-t^2); omegae=8','2*sinc(3*t); omegae=10','2*sinc(3*t)^2; omegae=8'}
    [~,curve]=fourierEchantillonnage(input{1},'Échantillonnage');
    assert(isscalar(curve) && ~curve.discrete && all(isfinite(curve.y)),input{1});
end
for input={'2*sinc(3*t)^2; r=4,2,1','X(omega)=trian(omega,4); r=4,2,1'}
    try
        fourierEchantillonnage(input{1},'Échantillonnage');
        error('Échec du test : l’ancien réglage a été accepté.');
    catch err
        assert(contains(err.message,'omegae=8'),err.message);
    end
end

for spacing=[4 2]
    box.Value=sprintf('X(omega)=trian(omega,4); omegae=%g',spacing);
    run.ButtonPushedFcn(run,[]);
    verifierReponse(fig,answerTab,{'X_e(\omega)','\sum_{k=-\infty}^{\infty}'},box.Value);
    line=findall(fig,'Type','line');
    assert(isscalar(line));
    expected=spacing/(2*pi)*sommeTriangles(line.XData,spacing);
    assert(max(abs(line.YData-expected))<1e-11);
end

op.Value='Comparer les spectres'; op.ValueChangedFcn(op,[]);
for rates={[4 1 2],[5 1.5]}
    ratios=rates{1};
    spectra=arrayfun(@(rate)sprintf('repliquesSpectre(trian(omega,4),%g)',rate), ...
        ratios,'UniformOutput',false);
    box.Value=strjoin(spectra,'; '); run.ButtonPushedFcn(run,[]);
    assert(isempty(findall(fig,'Text','Resolution impossible avec les donnees actuelles')));
    assert(numel(findall(fig,'Type','line'))==numel(ratios));
    [~,curves]=comparerSpectres(box.Value);
    for k=1:numel(ratios)
        expected=ratios(k)/(2*pi)*sommeTriangles(curves(k).w,ratios(k));
        assert(max(abs(curves(k).y-expected))<1e-11);
    end
end

% Le parcours de restitution passe maintenant par Fourier inverse avec un filtre.
op.Value='Inverse'; op.ValueChangedFcn(op,[]);
for spacing=[4 2 1]
    [~,~,~,sampled]=fourierEchantillonnage( ...
        sprintf('X(omega)=trian(omega,4); omegae=%g',spacing),'Échantillonnage',{},false);
    box.Value=[sampled '*rect(omega,omegae)']; run.ButtonPushedFcn(run,[]);
    verifierReponse(fig,answerTab,{'x(t)='},box.Value);
    [~,~,data]=fourierInverse(box.Value,{},true);
    t=data.t;
    v=spacing*t/2;
    if spacing==4
        expected=2/pi^2*sinc(t/pi).^2;
    else
        expected=spacing/(2*pi^2)*sinc(v/pi);
    end
    assert(data.canPlot && max(abs(data.x-expected))<1e-11,box.Value);
end

% Conserver la comparaison numérique des anciens cas de restitution.
for scenario={'omega0*sinc(omega0*t)^2',[4 2]; 'repliques(2*sinc(3*t)^2,15)',5}.'
    [~,curves]=fourierEchantillonnage(scenario{1},'Restitution');
    ratios=scenario{2};
    assert(numel(curves)==numel(ratios));
    for k=1:numel(ratios)
        w=curves(k).w;
        expected=sommeTriangles(w,ratios(k));
        expected(abs(w)>ratios(k)/2)=0;
        assert(max(abs(curves(k).y-expected))<1e-11);
    end
end
% Les deux égalités du TP dans la bande de restitution.
[~,curves]=fourierEchantillonnage('omega0*sinc(omega0*t)^2','Restitution');
assert(abs(trapz(curves(1).w,curves(1).y)-2)<0.02);
assert(abs(trapz(curves(2).w,curves(2).y)-2)<0.02);
inside=abs(curves(2).w)<1;
assert(max(abs(curves(2).y(inside)-1))<1e-12);

signal='sinc(t)^2';
[~,~,~,triangle]=fourierEchantillonnage(signal,'Énergie par Parseval');
[~,~,~,spec]=fourierEchantillonnage([triangle '; omegae=4'],'Échantillonnage');
[~,curve]=comparerSpectres(spec);
assert(isscalar(curve) && max(abs(curve.y-2*sommeTriangles(curve.w,4)))<1e-12);
op.Value='Comparer les spectres'; op.ValueChangedFcn(op,[]);
box=findall(fig,'Type','uieditfield','Visible','on');
box.Value=['X(w)=sin(w);Y(w)=cos(w);Z(w)=exp(-w^2);W(w)=w;V(w)=0'];
run.ButtonPushedFcn(run,[]);
assert(numel(findall(fig,'Type','line'))==5);
box.Value=spec; run.ButtonPushedFcn(run,[]);
assert(numel(findall(fig,'Type','line'))==1);

motif='-rect(t+3.5,3)+trian(t-1,4)';
for task={'Transformation du signal','Périodisation','Modulation'}
    switch task{1}
        case 'Transformation du signal', input=[motif '; a=-2,b=-1,c=5'];
        case 'Périodisation', input=[motif '; T=11'];
        otherwise, input='cos(-t+pi/13); -rect(w+3.5,3)+trian(w-1,4)';
    end
    op.Value='Directe';
    op.ValueChangedFcn(op,[]);
    box.Value=input; run.ButtonPushedFcn(run,[]);
    assert(isempty(findall(fig,'Text','Resolution impossible avec les donnees actuelles')),input);
end
[~,answers,data]=fourierPeriodisation([motif '; T=11']);
assert(strcmp(answers{1},'T=11'));
assert(abs(data.spectrum(2,16)-2*pi/11)<1e-12);
[~,~,data]=fourierModulation('cos(-t+pi/13); -rect(w+3.5,3)+trian(w-1,4)');
[~,idx]=min(abs(data.spectrum(1,:)+5));
assert(abs(data.spectrum(2,idx)-0.5)<1e-12);
[~,idx]=min(abs(data.spectrum(1,:)-1));
assert(abs(data.spectrum(2,idx)-0.5*cos(pi/13))<1e-12);
[steps,answer]=fourierModulation('cos(-t+pi/13)');
clean=regexprep(answer{1},'\s+','');
assert(contains(clean,'X(\omega+1)') && contains(clean,'X(\omega-1)'));
assert(any(cellfun(@(row) contains(row{2},'e^{-jt}'),steps)));
motifW='-rect(w+3.5,3)+trian(w-1,4)';
plain='x(t)*cos(-t+pi/13)';
[~,productAnswer]=fourierModulation(plain);
assert(isequal(productAnswer,answer));
[~,~,inline]=fourierModulation(['(' motifW ')*cos(-t+pi/13)']);
assert(max(abs(inline.spectrum-data.spectrum),[],'all')<1e-12);
[~,~,composed]=fourierModulation(['cos(-t+pi/13); ' motifW '; a=-2,b=-1,c=5; T=11']);
assert(composed.discrete && abs(diff(composed.spectrum(1,1:2))-2*pi/11)<1e-12);
atZero=composed.spectrum(1,:)==0;
assert(abs(composed.spectrum(2,atZero)-2*pi/11)<1e-12);
op.Value='Directe'; op.ValueChangedFcn(op,[]);
box.Value=plain; run.ButtonPushedFcn(run,[]);
assert(isempty(findall(fig,'Text','Resolution impossible avec les donnees actuelles')));
box.Value=[plain '; X(w)=' motifW '; a=-2,b=-1,c=5; T=11'];
run.ButtonPushedFcn(run,[]);
assert(~isempty(findall(fig,'Type','stem')));
box.Value=[motif '; a=-2,b=-1,c=5; T=11'];
run.ButtonPushedFcn(run,[]);
assert(~isempty(findall(fig,'Type','stem')));
disp('Exercices 4.4 et 4.5 : dix cas validés.');
input='-rect(w+3.5,3)+trian(w-1,4); a=-2,b=-1,c=5; T=11; nb=3;n=1,0,1';
box.Value=input; run.ButtonPushedFcn(run,[]);
assert(isempty(findall(fig,'Text','Resolution impossible avec les donnees actuelles')));
[rows,~,d]=fourierPeriodisation(input);
assert(abs(diff(d.time(1,[1 end]))-33)<1e-10 && d.discrete);
assert(any(cellfun(@(r) startsWith(r{2},'F_n='),rows)));
[~,~,long]=fourierPeriodisation(strrep(input,'nb=3','nb=5'));
assert(abs(diff(long.time(1,[1 end]))-55)<1e-10 && isequal(d.spectrum,long.spectrum));
[~,~,one]=fourierPeriodisation(strrep(input,'n=1,0,1','n=1'));
[~,~,central]=fourierPeriodisation(strrep(input,'n=1,0,1','n=0'));
assert(max(abs(d.time(2:end,:)-2*one.time(2:end,:)-central.time(2:end,:)),[],'all')<1e-10);
end

function verifierReponse(fig,answerTab,fragments,input)
assert(isempty(findall(fig,'Text','Resolution impossible avec les donnees actuelles')),input);
answer=findall(answerTab,'Tag','resultatMathematique');
for fragment=fragments
    assert(any(contains(string(answer.Text),fragment{1})),input);
end
end

function values=sommeTriangles(w,spacing)
values=sum(max(0,1-abs(w-(-12:12)'*spacing)/2),1);
end

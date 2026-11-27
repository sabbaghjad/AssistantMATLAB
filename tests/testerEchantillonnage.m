function testerEchantillonnage
% Vérification des onglets et comparaison des courbes avec la somme directe.
fig=AssistantMATLAB;
cleanup=onCleanup(@() delete(fig));
op=findall(fig,'Type','uidropdown','Value','Directe');
answerTab=findall(fig,'Type','uitab','Title','Réponse');
run=findall(fig,'Text','RESOUDRE');
cases={
    'Énergie par Parseval','sinc(t)',{'\Pi_{2}','<\infty'},[]
    'Énergie par Parseval','2*sinc(3*t)',{'\Pi_{6}','<\infty'},[]
    'Énergie par Parseval','omega0*sinc(omega0*t)^2',{'\Lambda_{','\omega_0','<\infty'},[]
    'Énergie par Parseval','2*sinc(3*t)^2',{'\Lambda_{12}','<\infty'},[]
    'Échantillonnage','omega0*sinc(omega0*t)^2',{'\frac{3{,}1416}{T_e}','\sum_{k=-\infty}^{\infty}'},[]
    'Échantillonnage','2*sinc(3*t)^2',{'\Lambda_{12}','\sum_{k=-\infty}^{\infty}'},[]
    'Comparer les spectres','omega0*sinc(omega0*t)^2',{ },[4 1 2]
    'Comparer les spectres','2*sinc(3*t)^2; r=5,1.5',{ },[5 1.5]
    'Restitution','omega0*sinc(omega0*t)^2',{'x_r(t)','\mathrm{sinc}^{2}','\mathrm{sinc}\left('},[4 2]
    'Restitution','2*sinc(3*t)^2; r=5,1,3',{'x_r(t)','\mathrm{sinc}^{2}','\int_{-\frac{\omega_e}{2}}'},[5 1 3]
};
for i=1:size(cases,1)
    operation=cases{i,1}; raw=cases{i,2}; ratios=cases{i,4};
    op.Value=operation;
    op.ValueChangedFcn(op,[]);
    box=findall(fig,'Type','uieditfield','Visible','on');
    box.Value=raw;
    run.ButtonPushedFcn(run,[]);
    answer=findall(answerTab,'Type','uilabel');
    assert(isempty(findall(fig,'Text','Resolution impossible avec les donnees actuelles')),raw);
    for fragment=cases{i,3}
        assert(any(contains(string(answer.Text),fragment{1})),raw);
    end
    [~,curves]=fourierEchantillonnage(raw,operation);
    assert(numel(findall(fig,'Type','line'))==numel(ratios),raw);
    for j=1:numel(ratios)
        r=ratios(j); w=curves(j).w;
        expected=sum(max(0,1-abs(w-(-12:12)'*r)/2),1);
        if strcmp(operation,'Restitution'), expected(abs(w)>r/2)=0; end
        assert(max(abs(curves(j).y-expected))<1e-11,raw);
    end
end
% Les deux égalités du TP dans la bande de restitution.
[~,curves]=fourierEchantillonnage('omega0*sinc(omega0*t)^2','Restitution');
assert(abs(trapz(curves(1).w,curves(1).y)-2)<0.02);
assert(abs(trapz(curves(2).w,curves(2).y)-2)<0.02);
inside=abs(curves(2).w)<1;
assert(max(abs(curves(2).y(inside)-1))<1e-12);

signal='omega0*sinc(omega0*t)^2';
[~,~,~,triangle]=fourierEchantillonnage(signal,'Énergie par Parseval');
[~,~,~,replica]=fourierEchantillonnage(triangle,'Échantillonnage');
spec=strrep(replica,',we)',',4wo)');
[~,curve]=comparerSpectres(spec);
assert(numel(curve)==1 && abs(max(curve.y)-1)<1e-12);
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

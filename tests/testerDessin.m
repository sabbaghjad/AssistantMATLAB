function testerDessin
fig=AssistantMATLAB; cleanup=onCleanup(@() delete(fig));
box=findall(fig,'Tag','equationSignal');
box.Value='';
open=findall(fig,'Text','Dessiner une fenêtre');
open.ButtonPushedFcn(open,[]);
editor=findall(groot,'Type','figure','Name','Dessiner le signal');
editorCleanup=onCleanup(@() delete(editor(isvalid(editor))));
shape=findall(editor,'Type','uidropdown');
add=findall(editor,'Text','Ajouter la forme');
add.ButtonPushedFcn(add,[]);
shape.Value='Triangle'; shape.ValueChangedFcn(shape,[]);
first=findall(editor,'Tooltip','Début ou position (s)'); first.Value=-1;
last=findall(editor,'Tooltip','Fin (s)'); last.Value=3;
amplitude=findall(editor,'Tooltip','Amplitude, poids ou valeur finale'); amplitude.Value=1;
add.ButtonPushedFcn(add,[]);
entry=findall(editor,'Tag','expressionDessinee');
assert(contains(entry.Value,'rect') && contains(entry.Value,'trian'));
solve=findall(editor,'Text','Résoudre'); solve.ButtonPushedFcn(solve,[]);
box=findall(fig,'Type','uieditfield','Visible','on');
base=box.Value;
[~,~,original]=fourierSignalDessine(base);
assert(abs(original.X(original.w==0)+1)<1e-12);
copy=findall(fig,'Text','Copier pour la saisie');
assert(strcmp(copy.Enable,'on'));
box.Value=[base '; a=-2,b=-1,c=5'];
run=findall(fig,'Text','RESOUDRE'); run.ButtonPushedFcn(run,[]);
assert(isempty(findall(fig,'Text','Resolution impossible avec les donnees actuelles')));
[rows,result,transformed]=fourierSignalDessine(box.Value);
assert(any(cellfun(@(row) contains(row{2},'X_1\left(-\omega\right)='),rows)));
assert(contains(result{1},'6\,\mathrm{sinc}') && contains(result{1},'e^{-j4\omega}'));
assert(strcmp(copy.Enable,'on'));
[~,copied]=comparerSpectres(transformed.copyText);
assert(abs(copied.y(copied.w==0)-2)<1e-10);
assert(max(abs(transformed.X+2*exp(-5i*original.w).*fliplr(original.X)))<1e-10);
[~,~,mixed]=fourierSignalDessine('2*u(t-1)+3*delta(t+2)+4*pente(t,0,2)');
assert(isequal(mixed.impulses,[-2 3]) && mixed.time(2,mixed.time(1,:)==2)==6);
[~,~,ramp]=fourierSignalDessine('4*pente(t,0,2)');
reference=arrayfun(@(w)integral(@(t)2*t.*exp(-1i*w*t),0,2),ramp.w([101 1201 2001]));
assert(max(abs(ramp.X([101 1201 2001])-reference))<1e-10);
box.Value=base;
open.ButtonPushedFcn(open,[]);
editor=findall(groot,'Type','figure','Name','Dessiner le signal');
period=findall(editor,'Tag','periodeMotif');
period.Value=11; period.ValueChangedFcn(period,[]);
solve=findall(editor,'Text','Résoudre'); solve.ButtonPushedFcn(solve,[]);
assert(endsWith(box.Value,'; T=11'));
assert(~isempty(findall(fig,'Type','stem')));
for exercise={ [base '; T=11; nb=3; n=-1,0,1'], '2*rect(t-0.5,2)-trian(t+1,2); T=7; nb=3; n=-1,0,1'}
    raw=exercise{1};
    T=11; if contains(raw,'T=7'), T=7; end
    box.Value=raw; run.ButtonPushedFcn(run,[]);
    answer=findall(findall(fig,'Type','uitab','Title','Réponse'),'Type','uilabel');
    assert(any(startsWith(string(answer.Text),'$X(\omega)=')));
    assert(any(strcmp(string(answer.Text),"$T="+T+"$")));
    [~,~,periodic]=fourierPeriodisation(raw);
    assert(abs(diff(periodic.time(1,[1 end]))-3*T)<1e-10);
    weights=periodic.spectrum(2,15:17);
    w=2*pi/T*(-1:1);
    if T==7
        reference=arrayfun(@(v) integral(@(t) 2*exp(-1i*v*t),-0.5,1.5) ...
            -integral(@(t) (1-abs(t+1)).*exp(-1i*v*t),-2,0,'Waypoints',-1),w);
    else
        reference=arrayfun(@(v) -integral(@(t) exp(-1i*v*t),-5,-2) ...
            +integral(@(t) (1-abs(t-1)/2).*exp(-1i*v*t),-1,3,'Waypoints',1),w);
    end
    assert(max(abs(weights-2*pi/T*abs(reference)))<1e-10);
end
disp('Dessin et transformation dans Fourier directe validés.');
end

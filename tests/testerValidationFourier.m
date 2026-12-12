function testerValidationFourier
% Validation ciblée des quatre corrections de Fourier.
tests={@reconstruction,@reponse,@interface,@testerDessin,@testerFourierComposee};
names={'TP4 4.5 d et copie paramétrée','TP4 4.7 et variante','Champs et retour de l’échantillonnage','Éditeur de dessin existant','Propriétés Fourier composées'};
failed=0;
for k=1:numel(tests)
    run=tests{k};
    try
        run();
        fprintf('[RÉUSSI] %s\n',names{k});
    catch err
        failed=failed+1;
        fprintf(2,'[ÉCHEC] %s\n%s\n',names{k},getReport(err,'extended','hyperlinks','off'));
    end
end
fprintf('\nBILAN — %d réussis, %d échoués.\n',numel(tests)-failed,failed);
assert(failed==0,'AssistantMATLAB:ValidationFourier','%d groupe(s) en échec.',failed);
end

function reconstruction
signal='omega0*sinc(omega0*t)^2';
w=sym('omega','real');
for ratio=[4 2]
    raw=[signal '; omegae=' num2str(ratio) '*omega0'];
    [~,~,~,copy]=fourierEchantillonnage(raw,'Échantillonnage',{},false);
    [~,formula]=fourierInverse([copy '*rect(omega,omegae)'],{},false);
    assert(contains(formula,'\mathrm{sinc}'));
    [~,equivalent]=fourierInverse(['rect(w,' num2str(ratio) '*omega0)*(' copy ')'],{},false);
    assert(strcmp(formula,equivalent),'La position du spectre copié ne doit pas changer le résultat.');
    [~,~,~,copy]=fourierEchantillonnage(raw,'Échantillonnage',{'omega0=3'},false);
    [~,~,D]=fourierInverse([copy '*rect(omega,omegae)'],{},true);
    expected=9/pi*sinc(3*D.t/pi);
    if ratio==4, expected=18/pi*sinc(3*D.t/pi).^2; end
    assert(D.canPlot && max(abs(D.x-expected),[],'all')<1e-10);
    [~,~,D]=fourierInverse(['2*(rect(omega,omegae)*' copy ')+rect(omega,2)'],{},true);
    assert(D.canPlot && max(abs(D.x-2*expected-sinc(D.t/pi)/pi),[],'all')<1e-10);
    [~,~,D]=fourierInverse(['(2+3)*(rect(omega,omegae)*(' copy '))'],{},true);
    assert(D.canPlot && max(abs(D.x-5*expected),[],'all')<1e-10);
end
[~,~,~,copy]=echantillonnerSpectre('A*trian(omega,B)','B',{'A=2','B=8'},false);
[filtered,~,~]=filtrerSpectreEchantillonne([copy '*rect(omega,omegae)'],{});
value=expressionSpectrale(filtered,w,{});
assert(isAlways(subs(value,w,0)==8/sym(pi)));
[~,plain]=fourierInverse('repliquesSpectre(pi*trian(omega,4*omega0),4*omega0)*rect(omega,4*omega0)',{},false);
assert(contains(plain,'\mathrm{sinc}^2'));
end

function reponse
w=sym('omega','real');
F=@(s,d) reponseFrequentielle(s,'Fourier',d);
S=F('diff(y(t),t) = -y(t)+x(t)',true);
assert(isAlways(S.response==1/(1+sym(1i)*w)) && isempty(S.input) && isscalar(S.plots));
S=F('diff(y(t),t,2)+3*diff(y(t),t)+2*y(t)=diff(x(t),t)+x(t)',false);
assert(isAlways(simplifyFraction(S.response-1/(2+sym(1i)*w))==0,'Unknown','false'));
P=F("y''(t)+3*y'(t)+2*y(t)=x'(t)+x(t)",false);
assert(isAlways(simplifyFraction(S.response-P.response)==0,'Unknown','false'));
S=F('y(t)=diff(x(t),t,3)',false);
assert(isAlways(S.response==(sym(1i)*w)^3,'Unknown','false'));
S=F('diff(y(t),t)=-y(t)+x(t); X(omega)=2',false);
assert(isAlways(S.response==2/(1+sym(1i)*w)));
S=F('diff(y(t),t)=-y(t)+x(t); support=anticausal; rocMax=-1',false);
assert(isAlways(S.response==1/(1+sym(1i)*w)));
end

function interface
fig=AssistantMATLAB; clean=onCleanup(@()delete(fig));
op=findall(fig,'Type','uidropdown','Value','Directe');
button=findall(fig,'Tag','dessinerFenetre');
panel=findall(fig,'Tag','champsSaisie');
assert(strcmp(button.Visible,'on') && button.Layout.Row<panel.Layout.Row);
op.Value='Échantillonnage'; op.ValueChangedFcn(op,[]);
draw=findall(fig,'Tag','tracerGraphiques'); draw.Value=true;
input=findall(fig,'Tag','equationSignal'); input.Value='omega0*sinc(omega0*t)^2';
run=findall(fig,'Tag','resoudre'); run.ButtonPushedFcn(run,[]);
drawnow;
assert(~isempty(findall(fig,'Type','line')));
op.Value='Directe'; op.ValueChangedFcn(op,[]);
assert(strcmp(button.Visible,'on'));
op.Value='Réponse fréquentielle'; op.ValueChangedFcn(op,[]);
fields=champsSaisie('Fourier','Réponse fréquentielle','');
assert(~any(ismember({fields.key},{'support','rocMin','rocMax'})));
assert(all(ismember({'entree','intervalle','condition'},{fields.key})));
input.Value='diff(y(t),t)=-y(t)+x(t)';
run.ButtonPushedFcn(run,[]);
answer=findall(fig,'Tag','resultatMathematique');
assert(any(contains(string(answer.Text),'H(\omega)')));
assert(strcmp(run.Enable,'on'),'Résoudre doit être réactivé après un succès.');
input.Value='équation invalide';
run.ButtonPushedFcn(run,[]);
assert(strcmp(run.Enable,'on'),'Résoudre doit être réactivé après une erreur.');
assert(contains(string(answer.Text),'corriger la saisie'));
for domain={'Z','Laplace'}
    fields=champsSaisie(domain{1},'Réponse fréquentielle','analyse');
    assert(all(ismember({'support','rocMin','rocMax'},{fields.key})));
end
end

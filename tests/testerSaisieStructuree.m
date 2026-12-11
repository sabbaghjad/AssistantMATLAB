function testerSaisieStructuree()
% Conversion historique/graphique et non-régression des moteurs.
cases={
    'Fourier','Directe','', 'diff(x(t),t,1); X(omega)=10/(4+1i*omega)';
    'Fourier','Directe','', '-rect(t+3.5,3)+trian(t-1,4); a=-2,b=-1,c=5; T=11; nb=3; n=-1,0,1';
    'Fourier','Énergie','bande','20*exp(-2*t)*u(t); bandes=0,2*sqrt(3); miroir=oui; facteur=40';
    'Fourier','Échantillonnage','','4*cos(20*t)+2*sin(40*t); omegae=100';
    'Fourier','Comparer les spectres','','X(w)=sin(w); Y(w)=cos(w); Z(w)=exp(-w^2)';
    'Fourier','Réponse fréquentielle','','H(omega)=1/(1+1i*omega); X(omega)=rect(omega,2)';
    'Z','Directe','','a^n*u[n]; condition=abs(a)<1; condition=a~=0';
    'Z','Inverse','suite','1/(1-z^-1/2); support=causal; rocMin=1/2; intervalle=-5,12';
    'Z','Fonction de transfert','','Y(z)=1/(1-q/2); X(z)=1';
    'Z','Réalisation de filtre','','H(z)=1/(1-0.49*z^-2)';
    'Z','Équation aux différences','excitation','y[n]+6*y[n-1]+8*y[n-2]=8*delta[n]; y[-1]=5; y[-2]=2';
    'Z','Équation aux différences','conditions','y[n]=x[n]+y[n-2]/4; y[n]=(1/2)^n*u[n]; x[n]=0';
    'Z','Équation aux différences','entree','y[n]=x[n]+y[n-2]/4; y[n]=(1/2)^n*u[n]; repos';
    'Z','Équation aux différences','conversion','y[n]=x[n]+y[n-2]/4; x[n]=delta[n]; repos';
    'Z','Réponse fréquentielle','analyse','H(z)=3*(1+z^-2); support=causal; Fe=120; points=0,60';
    'Z','Réponse fréquentielle','coupeBande','Fe=480; f0=60; points=0,60,240';
    'Laplace','Directe','','exp(-a*t)*u(t); condition=a>0';
    'Laplace','Inverse','','1/(s+2); support=causal; rocMin=-2';
    'Laplace','Réponse à une entrée','','H(s)=1/(s+2); X(s)=1/(s-1); support=causal; rocMinX=1; supportX=causal; stable';
    'Laplace','Réponse à l’échelon','','H(s)=1/(s+2); stable';
    'Laplace','Équation différentielle','',"y''(t)+3*y'(t)+2*y(t)=1; y(0)=1; y'(0)=1";
    'Laplace','Réponse fréquentielle','','H(s)=s^2/(s+10)^2; support=causal; points=1,10,100'
};
for k=1:size(cases,1)
    domain=cases{k,1}; operation=cases{k,2}; mode=cases{k,3}; old=char(cases{k,4});
    F=champsSaisie(domain,operation,mode);
    [expr,values]=saisieStructuree('import',old,F);
    new=saisieStructuree('compose',expr,F,values);
    assert(isequal(sort(strtrim(strsplit(old,';'))),sort(strtrim(strsplit(new,';')))), ...
        'Perte de données : %s / %s',domain,operation);
    switch domain
        case 'Fourier'
            if strcmp(operation,'Énergie')
                [ar,af,~,ac]=fourierEnergie(old,'bande',{},false);
                [br,bf,~,bc]=fourierEnergie(new,'bande',{},false);
                assert(isequal(ar,br) && isequal(af,bf) && isequal(ac,bc));
            elseif strcmp(operation,'Réponse fréquentielle')
                A=reponseFrequentielle(old,domain,false); B=reponseFrequentielle(new,domain,false);
                assert(isequal(A.rows,B.rows) && isequal(A.copy,B.copy));
            elseif strcmp(operation,'Échantillonnage')
                [ar,~,af,ac]=fourierEchantillonnage(old,operation,{},false);
                [br,~,bf,bc]=fourierEchantillonnage(new,operation,{},false);
                assert(isequal(ar,br) && isequal(af,bf) && isequal(ac,bc));
            elseif strcmp(operation,'Comparer les spectres')
                [ar,ac]=comparerSpectres(old); [br,bc]=comparerSpectres(new);
                assert(isequal(ar,br) && isequaln(ac,bc));
            elseif strcmp(operation,'Directe') && contains(old,'; T=')
                [ar,af,ac]=fourierPeriodisation(old); [br,bf,bc]=fourierPeriodisation(new);
                assert(isequal(ar,br) && isequal(af,bf) && isequaln(ac,bc));
            end
        case 'Z'
            if ismember(operation,{'Directe','Inverse'})
                if isempty(mode), mode='impulsion'; end
                A=transformeeZ(old,operation,mode); B=transformeeZ(new,operation,mode);
                assert(isequal(A.copy,B.copy) && isequal(A.rows,B.rows) && isequal(A.answers,B.answers));
            elseif strcmp(operation,'Réponse fréquentielle')
                A=reponseFrequentielle(old,domain,false,strcmp(mode,'coupeBande'));
                B=reponseFrequentielle(new,domain,false,strcmp(mode,'coupeBande'));
                assert(isequal(A.rows,B.rows) && isequal(A.copy,B.copy));
            elseif strcmp(operation,'Équation aux différences')
                if strcmp(mode,'excitation'), solver=@equationDifferencesZ;
                else, solver=@(x) conversionRecurrenceZ(x,mode); end
                A=solver(old); B=solver(new);
                assert(isequal(A.rows,B.rows) && isequal(A.copy,B.copy));
            end
        case 'Laplace'
            if strcmp(operation,'Réponse fréquentielle')
                A=reponseFrequentielle(old,domain,false); B=reponseFrequentielle(new,domain,false);
            else
                A=transformeeLaplace(old,operation); B=transformeeLaplace(new,operation);
            end
            assert(isequal(A.rows,B.rows) && isequal(A.copy,B.copy));
    end
end
% Les substitutions restent possibles dans la saisie historique sans champ dédié.
for legacy={'a^n*u[n]; trace=a=1/2','a^n*u[n]; param=a=1/2'}
    G=champsSaisie('Z','Directe','');
    assert(~any(ismember({G.key},{'param','trace','affectations'})));
    assert(strcmp(saisieStructuree('compose',legacy{1},G),legacy{1}));
end
G=champsSaisie('Fourier','Directe','');
assert(~any(ismember({G.key},{'param','trace','affectations'})));
assert(strcmp(saisieStructuree('compose','exp(-a*t)*u(t); a=2',G),'exp(-a*t)*u(t); a=2'));
F=champsSaisie('Laplace','Inverse','');
expectError(@() saisieStructuree('compose','1/(s+2); support=causal; support=anticausal',F));
[~,values]=saisieStructuree('import','1/(s+2); support=causal',F);
expectError(@() saisieStructuree('compose','1/(s+2); support=anticausal',F,values));
fig=AssistantMATLAB; clean=onCleanup(@()delete(fig)); %#ok<NASGU>
drawnow;
assert(isempty(findall(fig,'Tag','saisie_intervalle')),'Les options avancées doivent être différées.');
input=findall(fig,'Tag','equationSignal');
solve=findall(fig,'Tag','resoudre');
draw=findall(fig,'Tag','tracerGraphiques'); draw.Value=false;
input.Value='diff(x(t),t,1); X(omega)=10/(4+1i*omega)';
solve.ButtonPushedFcn(solve,[]);
answer=findall(fig,'Tag','resultatMathematique'); expected=answer.Text;
import=findall(fig,'Tag','importSaisie'); import.ButtonPushedFcn(import,[]);
assert(~contains(input.Value,';'));
solve.ButtonPushedFcn(solve,[]);
assert(isequal(answer.Text,expected));
advanced=findall(fig,'Tag','toggleParametres');
interval=findall(fig,'Tag','saisie_intervalle');
assert(isscalar(interval));
interval.Value='-5,5';
advanced.ButtonPushedFcn(advanced,[]);
assert(strcmp(interval.Visible,'off'));
advanced.ButtonPushedFcn(advanced,[]);
assert(strcmp(interval.Visible,'on') && strcmp(interval.Value,'-5,5'));
disp('Saisie structurée : conversions, conflits et équivalence contrôlés.');
end
function expectError(f)
failed=false;
try, f(); catch, failed=true; end
assert(failed,'Une contradiction aurait dû être refusée.');
end

function testerPrioritesExamen
% Tests des nouveaux parcours et des composants existants directement réutilisés.
tests={
    'Valeurs de Laplace · TP6 6.19 et pôles limites', @valeursLaplace
    'Valeurs en Z · causalité et cercle unité', @valeursZ
    'Transfert Z et Laplace · quatre calculs et TP6 6.13 a', @transferts
    'Pôles-zéros Laplace · cartes du TP6 6.8', @cartes
    'Pôles-zéros Laplace · annulations, inverse et fréquences', @reponses
    'Interface · champs, calcul et sélection des graphiques', @interface
    'Régression · analyse depuis les racines en Z', @testerAnalysePolesZerosZ
    'Régression · saisie structurée et moteurs existants', @testerSaisieStructuree
    };
failed=0;
for k=1:size(tests,1)
    try
        tests{k,2}();
        fprintf('[RÉUSSI] %s\n',tests{k,1});
    catch err
        failed=failed+1;
        fprintf(2,'[ÉCHEC] %s\n%s\n',tests{k,1},getReport(err,'extended','hyperlinks','off'));
    end
end
fprintf('\nBILAN — %d réussis, %d échoués, %d groupes.\n',size(tests,1)-failed,failed,size(tests,1));
assert(failed==0,'AssistantMATLAB:TestsPrioritesEnEchec','%d groupe(s) en échec.',failed);
end

function valeursLaplace
solve=@(x,a,b) valeursInitialeFinale(x,'Laplace',a,b);
S=solve('Y(s)=(s^2+4*s+1)/(s*(s+1)*(s+2)); support=causal',true,true);
verifierEgalite(S.initiale,1); verifierEgalite(S.finale,sym(1)/2);
S=solve('1/(s-1); support=causal',true,true);
verifierEgalite(S.initiale,1); assert(isempty(S.finale));
S=solve('1/s^2; support=causal',false,true);
assert(isempty(S.initiale) && isempty(S.finale));
S=solve('s/(s^2+1); support=causal',false,true);
assert(isempty(S.finale));
S=solve('1+1/(s+1); support=causal',true,true);
assert(isempty(S.initiale)); verifierEgalite(S.finale,0);
S=solve('1/(s+a); support=causal; condition=a>0',false,true);
verifierEgalite(S.finale,0);
S=solve('1/(s+1); rocMax=-1',true,true);
assert(isempty(S.initiale) && isempty(S.finale));
end

function valeursZ
solve=@(x,a,b) valeursInitialeFinale(x,'Z',a,b);
S=solve('2/(1-q); support=causal',true,true);
verifierEgalite(S.initiale,2); verifierEgalite(S.finale,2);
S=solve('q/(1-q/2); support=causal',true,false);
verifierEgalite(S.initiale,0); assert(isempty(S.finale));
S=solve('(a-q)/(1-a*q); support=causal',true,false);
verifierEgalite(S.initiale,sym('a'));
S=solve('1/(1+q); support=causal',false,true);
assert(isempty(S.finale));
S=solve('1/(1-q)^2; support=causal',true,true);
verifierEgalite(S.initiale,1); assert(isempty(S.finale));
S=solve('1/(1-(1-2^-30)*q); support=causal',false,true);
verifierEgalite(S.finale,0);
S=solve('z; rocMin=0',true,true);
assert(isempty(S.initiale) && isempty(S.finale));
end

function transferts
s=sym('s'); z=sym('z');
for domain={'Z','Laplace'}
    if strcmp(domain{1},'Z'), v=z; else, v=s; end
    compute=@(value,goal) fonctionTransfert(value,domain{1},goal);
    name=@(letter) [letter '(' char(v) ')='];
    X=[name('X') '2']; Y=[name('Y') '6']; H=[name('H') '3'];
    S=compute([X '; ' Y],'transfert'); verifierEgalite(S.value,3);
    S=compute([Y '; ' H],'entree'); verifierEgalite(S.value,2);
    S=compute([H '; ' X],'sortie'); verifierEgalite(S.value,6);
    S=compute(H,'inverse'); verifierEgalite(S.value,sym(1)/3);
end
S=fonctionTransfert('H(s)=2-1/s-3/(s+2)','Laplace','inverse');
verifierEgalite(S.value,s*(s+2)/(2*(s-1)*(s+1)));
assert(numel(S.branches)==3,'Le quotient du 6.13 a admet trois RdC.');
assert(nnz([S.branches.stable])==1);
verifierEgalite(S.branches([S.branches.stable]).bounds,[-1 1]);
S=fonctionTransfert('H(s)=2-1/s-3/(s+2); stable','Laplace','inverse');
assert(isscalar(S.branches)); verifierEgalite(S.branches.bounds,[-1 1]);
inverse=transformeeLaplace(S.copy,'Inverse');
verifierEgalite(inverse.branches.bounds,[-1 1]);
S=fonctionTransfert('H(z)=1/(1-q/2); 1; support=causal','Z','sortie');
verifierEgalite(S.value,1/(1-1/(2*z))); verifierEgalite(S.branches.bounds,[sym(1)/2 inf]);
refus(@()fonctionTransfert('Y(s)=1; X(s)=0','Laplace','transfert'),'non identiquement nulle');
refus(@()fonctionTransfert('H(s)=exp(-s)','Laplace','inverse'),'rationnelles');
end

function cartes
% Coordonnées représentatives des quatre diagrammes qualitatifs du 6.8.
A=@(x) analysePolesZerosLaplace(x,false);
S=A('poles=-2,-1+1i,-1-1i; zeros=1; support=causal');
verifierEgalite(S.branches.bounds,[-1 inf]); assert(S.branches.stable);
S=A('poles=-1+1i,-1-1i,1; zeros=2+1i,2-1i; rocMin=-1; rocMax=1');
verifierEgalite(S.branches.bounds,[-1 1]); assert(S.branches.stable && strcmp(S.branches.causality,'bilateral'));
S=A('poles=0,1+1i,1-1i; zeros=-1');
assert(numel(S.branches)==3 && ~any([S.branches.stable]));
S=A('poles=1; zeros=-1+1i,-1-1i; gain=1; support=anticausal');
verifierEgalite(S.branches.bounds,[-inf 1]); assert(~S.branches.stable,'Le transfert impropre ajoute une dérivée de Dirac.');
S=A('poles=1; gain=1; support=anticausal');
verifierEgalite(S.branches.bounds,[-inf 1]); assert(S.branches.stable);
S=A('poles=-2^-30,2^-30; stabilite=stable');
verifierEgalite(S.branches.bounds,[-sym(2)^-30 sym(2)^-30]); assert(S.branches.stable);
end

function reponses
A=@(x) analysePolesZerosLaplace(x,false);
s=sym('s'); t=sym('t');
S=A('poles=-2,-2,-2; zeros=-2; gain=3; support=causal; resultats=analyse,transfert,impulsion,frequence; points=0,2');
verifierEgalite(S.H,3/(s+2)^2);
assert(S.roots.multiplicity==2);
verifierEgalite(subs(S.branches.expression,t,1),3*exp(sym(-2)));
verifierEgalite(S.frequency.values,[sym(3)/4 -sym(3i)/8]);
assert(isempty(S.plots));
S=A('poles=1; gain=0; resultats=analyse,transfert,impulsion');
verifierEgalite(S.H,0); verifierEgalite(S.branches.expression,0); assert(isempty(S.roots.poles));
S=A('poles=-1; gain=1; support=anticausal; resultats=impulsion,frequence');
verifierEgalite(subs(S.branches.expression,t,-1),-exp(sym(1))); assert(~isfield(S,'frequency'));
S=A('poles=-a; gain=1; support=causal; condition=a>0; resultats=analyse');
assert(S.branches.stable); assert(isempty(assumptions(sym('a'))));
end

function interface
fig=AssistantMATLAB; cleanup=onCleanup(@()delete(fig));
domain=findall(fig,'Type','uidropdown','Value','Fourier');
op=findall(fig,'Type','uidropdown','Value','Directe');
domain.Value='Laplace'; domain.ValueChangedFcn(domain,[]);
op.Value='Valeurs initiale et finale'; op.ValueChangedFcn(op,[]);
input=findall(fig,'Tag','equationSignal'); button=findall(fig,'Tag','resoudre');
answer=findall(fig,'Tag','resultatMathematique'); calc=findall(fig,'Tag','zInterpretation');
initial=findall(fig,'Tag','saisie_result_initiale'); initial.Value=false;
button.ButtonPushedFcn(button,[]);
assert(any(contains(string(answer.Text),'infty')) && ~any(contains(string(answer.Text),'0^+')));
op.Value='Fonction de transfert'; op.ValueChangedFcn(op,[]);
calc.Value='sortie'; calc.ValueChangedFcn(calc,[]);
input.Value='1/(s+2)';
operand=findall(fig,'Tag','saisie_entree'); operand.Value='2';
button.ButtonPushedFcn(button,[]);
assert(any(contains(string(answer.Text),'Y(s)=')));
calc.Value='inverse'; calc.ValueChangedFcn(calc,[]);
assert(isempty(findall(fig,'Tag','saisie_entree')));
op.Value='Inverse'; op.ValueChangedFcn(op,[]);
calc.Value='polesZeros'; calc.ValueChangedFcn(calc,[]);
assert(strcmp(input.Visible,'off') && isempty(findall(fig,'Tag','saisie_rocMin')));
pole=findall(fig,'Tag','saisie_poles'); pole.Value='-1,2';
gain=findall(fig,'Tag','saisie_gain'); gain.Value='1';
mapCheck=findall(fig,'Tag','saisie_result_carte'); mapCheck.Value=true;
draw=findall(fig,'Tag','tracerGraphiques'); draw.Value=true;
button.ButtonPushedFcn(button,[]); drawnow;
map=findall(fig,'Type','uitab','Title','Pôles-zéros et RdC');
assert(~isempty(findall(map,'Type','patch')),'La carte sélectionnée doit être tracée.');
time=findall(fig,'Type','uitab','Title','Signal temporel');
assert(isempty(findall(time,'Type','line')),'Le signal temporel doit être tracé sur demande.');
domain.Value='Z'; domain.ValueChangedFcn(domain,[]);
if ~strcmp(op.Value,'Inverse'), op.Value='Inverse'; op.ValueChangedFcn(op,[]); end
assert(all(ismember({'impulsion','echelon','suite','polesZeros'},calc.ItemsData)));
end

function verifierEgalite(actual,expected)
assert(isequal(size(actual),size(expected)),'Dimensions inattendues.');
finite=~isequalInf(actual,expected);
same=actual(finite)==expected(finite);
assert(all(isAlways(same,'Unknown','false'),'all'),'Attendu %s, obtenu %s.',char(sym(expected)),char(sym(actual)));
end

function mask=isequalInf(a,b)
mask=false(size(a));
for k=1:numel(a)
    mask(k)=isequal(a(k),sym(inf)) && isequal(sym(b(k)),sym(inf)) || ...
        isequal(a(k),-sym(inf)) && isequal(sym(b(k)),-sym(inf));
end
end

function refus(f,message)
try
    f();
catch err
    assert(contains(err.message,message),'Erreur inattendue : %s',err.message);
    return
end
error('Un refus était attendu : %s.',message);
end

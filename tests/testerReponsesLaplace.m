function testerReponsesLaplace
% Comparer les sorties et les RdC des exercices 6.6 et 6.7 au corrigé.
addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
t=sym('t','real');
u=heaviside(t); v=heaviside(-t);
entree='Réponse à une entrée'; echelon='Réponse à l’échelon';

H='H(s)=(s+2)/(s^2+2*s-3); stable; x(t)=';
cases66={
    'u(t)', (-sym(2)/3-exp(-3*t)/12)*u-3*exp(t)*v/4, [0 1]
    'exp(-2*abs(t))', -exp(-3*t)*u/5+(4*exp(2*t)/5-exp(t))*v, [-3 1]
    'delta(t)+exp(-2*t)*u(t)', -exp(t)*v, [-inf 1]
    'delta(t)-3*u(-t)', (2-3*exp(t))*v, [-inf 0]
};
for k=1:size(cases66,1)
    S=transformeeLaplace([H cases66{k,1}],entree);
    verifier(S,cases66{k,2},cases66{k,3});
end

cases67={
    'H(s)=1/((s+1)*(s+2)); rocMin=-1', (sym(1)/2-exp(-t)+exp(-2*t)/2)*u, [0 inf]
    'H(s)=1/(s^2-1); rocMin=-1; rocMax=1', (exp(-t)/2-1)*u-exp(t)*v/2, [0 1]
    'H(s)=s/(s^2-1); rocMin=-1; rocMax=1', -(exp(-t)*u+exp(t)*v)/2, [-1 1]
    'H(s)=1/(s^2+1); rocMin=0', (1-cos(t))*u, [0 inf]
    'H(s)=s/(s^2+1); rocMin=0', sin(t)*u, [0 inf]
};
for k=1:size(cases67,1)
    S=transformeeLaplace(cases67{k,1},echelon);
    verifier(S,cases67{k,2},cases67{k,3});
    if k==4, assert(contains(S.answers{1},'\cos')); end
    if k==5, assert(contains(S.answers{1},'\sin')); end
end

S=transformeeLaplace('H(s)=1/(s-1)',echelon);
assert(isequal([S.branches.bounds],sym([1 inf 0 1])));
S=transformeeLaplace('H(s)=s; support=causal',echelon);
verifier(S,dirac(t),[-inf inf]);
S=transformeeLaplace('H(s)=1/(s-1); instable',echelon);
verifier(S,(exp(t)-1)*u,[1 inf]);
S=transformeeLaplace('H(s)=s; instable',echelon);
verifier(S,dirac(t),[-inf inf]);
S=transformeeLaplace('H(s)=1/(s^2-1); x(t)=exp(-2*abs(t)); instable',entree);
assert(isequal(vertcat(S.branches.bounds),sym([1 2; -2 -1])));
for invalid={'H(s)=1/(s+2); support=causal; instable', ...
        'H(s)=1/(s+2); stable; instable'}
    try
        transformeeLaplace(invalid{1},echelon);
        error('Une indication de stabilité contradictoire a été acceptée.');
    catch err
        assert(contains(err.message,'instable pour H(s)') || ...
            contains(err.message,'Aucune RdC admissible de H(s)'),err.message);
    end
end
try
    transformeeLaplace('H(s)=1/(s-2); x(t)=exp(t)*u(-t); support=causal',entree);
    error('Le calcul a accepté des RdC disjointes.');
catch err
    assert(contains(err.message,'ne se chevauchent pas'),err.message);
end
S=transformeeLaplace('H(s)=(s+2)/(s^2+2*s-3); stable; X(s)=1/s; rocMinX=0',entree);
verifier(S,cases66{1,2},cases66{1,3});
assert(strcmp(S.branches.causality,'bilatéral'));
productStep=find(cellfun(@(r)strcmp(r{2},'Convolution'),S.rows),1);
assert(~any(cellfun(@(r)strcmp(r{2},'Échelon'),S.rows(1:productStep-1))));

S=transformeeLaplace('H(s)=1/(s+2); X(s)=1/s; support=causal',entree);
assert(isequal([S.branches.bounds],sym([0 inf -2 0])));
assert(strcmp(S.branches(1).causality,'causal'));
assert(strcmp(S.branches(2).causality,'bilatéral'));
S=transformeeLaplace('H(s)=1/(s+2); X(s)=1/s; support=causal; supportX=anticausal',entree);
verifier(S,-u*exp(-2*t)/2-v/2,[-2 0]);
S=transformeeLaplace('H(s)=1/(s+3); X(s)=1/(s+a); support=causal; rocMaxX=-a; param=a=2',entree);
assert(isequal(S.branches.bounds,sym([-3 -2])));
testerInterface(entree,echelon,[H 'delta(t)-3*u(-t)'],cases67{3,1});
fprintf('TP6 6.6 a–d et 6.7 a–e, variantes et interface : vérifiés.\n');
end

function verifier(S,expected,bounds)
assert(isscalar(S.branches) && isequal(S.branches.bounds,sym(bounds)), ...
    'RdC de Y(s) inattendue.');
difference=simplify(rewrite(S.branches.expression-expected,'exp'));
assert(isAlways(difference==0,'Unknown','false'), ...
    'Sortie %s, attendu %s.',char(S.branches.expression),char(expected));
assert(startsWith(S.answers{1},'y(t)') && ~any(startsWith(S.answers,'Y(s)')));
assert(any(cellfun(@(r) strcmp(r{2},'Convolution'),S.rows)));
assert(any(contains(S.answers,'Sortie\')));
end

function testerInterface(entree,echelon,timeInput,stepInput)
fig=AssistantMATLAB;
cleanup=onCleanup(@() delete(fig));
fig.Visible='off';
menus=findall(fig,'Type','uidropdown');
mode=menus(arrayfun(@(m) any(strcmp(m.Items,'Laplace')),menus));
mode.Value='Laplace'; mode.ValueChangedFcn(mode,[]);
op=menus(arrayfun(@(m) any(strcmp(m.Items,entree)),menus));
input=findall(fig,'Tag','equationSignal');
button=findall(fig,'Tag','resoudre');
tabs=findall(fig,'Type','uitabgroup');
frequencyInput='H(s)=1/(s+2); X(s)=1/s; support=causal; rocMinX=0';
for example={entree,timeInput,'anticausale'; echelon,stepInput,'bilat'; ...
        entree,frequencyInput,'causale'; echelon,'H(s)=1/(s-1); instable','causale'}.'
    op.Value=example{1}; op.ValueChangedFcn(op,[]);
    input.Value=example{2}; button.ButtonPushedFcn(button,[]);
    assert(strcmp(tabs.SelectedTab.Title,'Réponse'));
    label=findall(tabs.SelectedTab,'Tag','resultatMathematique');
    answer=string(label.Text);
    assert(startsWith(answer(1),'$y(t)='));
    assert(any(contains(answer,['Sortie\ ' example{3}])));
    axes=findall(fig,'Type','axes');
    map=axes(arrayfun(@(ax) strcmp(ax.XLabel.String,'Re(s)'),axes));
    assert(isscalar(map) && ~isempty(findall(map,'Type','patch')));
end
end

function testerEquationDifferentielleLaplace
% Exercice 6.19 : vérifier la solution, l’équation et les conditions à droite.
operation='Équation différentielle';
input="y''(t)+3*y'(t)+2*y(t)=1; y(0)=1; y'(0)=1";
S=transformeeLaplace(input,operation);
t=sym('t'); s=sym('s');
verifier(S.X,(s^2+4*s+1)/(s*(s+1)*(s+2)));
y=subs(S.branches.expression,heaviside(t),sym(1));
verifier(y,sym(1)/2+2*exp(-t)-3*exp(-2*t)/2);
verifier(diff(y,t,2)+3*diff(y,t)+2*y,sym(1));
verifier(limit(y,t,0,'right'),sym(1));
verifier(limit(diff(y,t),t,0,'right'),sym(1));
verifier(limit(y,t,inf),sym(1)/2);
assert(contains(S.answers{2},'mathrm{tr}') && contains(S.answers{3},'mathrm{perm}'));
assert(any(cellfun(@(r)strcmp(r{2},'Dérivation unilatérale'),S.rows)));

% Variantes de saisie et de régime.
S=transformeeLaplace("y'(t)+2*y(t)=cos(t); y(0+)=0",operation);
y=subs(S.branches.expression,heaviside(t),sym(1));
verifier(y,(2*cos(t)+sin(t)-2*exp(-2*t))/5);
assert(~any(contains(S.answers,'\lim')));
S=transformeeLaplace("y''(t)=1; y(0)=0; y'(0)=0",operation);
verifier(subs(S.branches.expression,heaviside(t),sym(1)),t^2/2);
assert(any(contains(S.answers,'absent')));
S=transformeeLaplace("y'''(t)=0; y(0)=1; y'(0)=2; y''(0)=3",operation);
verifier(subs(S.branches.expression,heaviside(t),sym(1)),1+2*t+3*t^2/2);
try
    transformeeLaplace("y''(t)+y(t)=0; y(0)=1",operation);
    error('Une condition initiale manquante a été acceptée.');
catch err
    assert(contains(err.message,'valeurs à 0+'),err.message);
end
testerInterface(input,operation);
fprintf('TP6 6.19, variantes et parcours de l’interface : vérifiés.\n');
end

function verifier(actual,expected)
assert(isAlways(simplify(actual-expected)==0,'Unknown','false'), ...
    'Résultat %s, attendu %s.',char(actual),char(expected));
end

function testerInterface(example,operation)
fig=AssistantMATLAB;
cleanup=onCleanup(@() delete(fig));
fig.Visible='off';
menus=findall(fig,'Type','uidropdown');
mode=menus(arrayfun(@(m)any(strcmp(m.Items,'Laplace')),menus));
mode.Value='Laplace'; mode.ValueChangedFcn(mode,[]);
op=menus(arrayfun(@(m)any(strcmp(m.Items,operation)),menus));
op.Value=operation; op.ValueChangedFcn(op,[]);
input=findall(fig,'Tag','equationSignal');
input.Value=example;
button=findall(fig,'Tag','resoudre');
button.ButtonPushedFcn(button,[]);
tabs=findall(fig,'Type','uitabgroup');
assert(strcmp(tabs.SelectedTab.Title,'Réponse'));
answer=findall(tabs.SelectedTab,'Tag','resultatMathematique');
shown=string(answer.Text);
assert(startsWith(shown(1),'$y(t)=') && any(contains(shown,'mathrm{perm}')));
axes=findall(fig,'Type','axes');
time=axes(arrayfun(@(ax)strcmp(ax.YLabel.String,'y(t)'),axes));
assert(isscalar(time) && time.XLim(1)==0);
curve=findall(time,'Type','line');
assert(isscalar(curve) && curve.XData(1)==0 && abs(curve.YData(1)-1)<1e-12);
end

function testerLaplace
% TP6 6.1, 6.2, 6.3, 6.8, puis variantes et parcours de l’interface.
addpath(fullfile(fileparts(mfilename('fullpath')),'..','src'));
syms s
syms t a T omega0 real
direct=@(input)transformeeLaplace(input,'Directe');
inverse=@(input)transformeeLaplace(input,'Inverse');

% 6.1 a–c : le sens du support et l’inclusion stricte de l’axe imaginaire.
S=direct('sin(omega0*t)*u(-t); condition=omega0>0');
egal(S.X,-omega0/(s^2+omega0^2));
egal(S.branches.bounds,[-inf 0]);
assert(~S.branches.stable && strcmp(S.branches.causality,'anticausal'));
assert(any(cellfun(@(r) strcmp(r{2},'Sinus causal'),S.rows)));
assert(any(cellfun(@(r) strcmp(r{2},'Inversion'),S.rows)));
S=direct('delta(t+T)-delta(t-T); condition=T>0');
egal(expand(S.X),exp(s*T)-exp(-s*T));
egal(S.branches.bounds,[-inf inf]);
assert(S.branches.stable && strcmp(S.branches.causality,'bilatéral'));
S=direct('exp(-a*abs(t)); condition=a>0');
egal(S.X,2*a/(a^2-s^2));
egal(S.branches.bounds,[-a a]);
assert(S.branches.stable && strcmp(S.branches.causality,'bilatéral'));
assert(isempty(assumptions(a)) || ~isAlways(a>0,'Unknown','false'));

% 6.2 a–b : singularité amovible de la fenêtre et familles de zéros.
S=direct('exp(-a*t)*(u(t)-u(t-T)); condition=T>0');
egal(S.X,(1-exp(-(s+a)*T))/(s+a));
egal(S.branches.bounds,[-inf inf]);
assert(isempty(S.roots.poles) && S.roots.zerosKnown);
egal(S.roots.family(1),-a);
egal(abs(imag(S.roots.family(2))),2*pi/abs(T));
egal(S.roots.excluded,-a);
assert(strcmp(S.branches.causality,'causal'));
S=direct('delta(t)+exp(-a*t)*delta(t-T); condition=T>0');
egal(S.X,1+exp(-(s+a)*T));
assert(isempty(S.roots.poles) && isempty(S.roots.excluded));
egal(real(S.roots.family(1)),-a);
egal(abs(imag(S.roots.family(1))),pi/abs(T));
egal(abs(imag(S.roots.family(2))),2*pi/abs(T));

% 6.3 a–d : même fraction, supports différents, puis terme direct.
S=inverse('3*s/(s^2-s-2); rocMin=2');
assert(startsWith(S.answers{1},'x(t)=') && ~any(startsWith(S.answers,'X(s)')));
assert(strcmp(S.answers{3},'\mathrm{Z\acute{e}ros}\quad 0,\quad \infty'));
assert(any(cellfun(@(r) contains(r{2},'D(s)=0'),S.rows)));
assert(any(cellfun(@(r) contains(r{2},'N(s)=0'),S.rows)));
assert(nnz(cellfun(@(r)isequal(r,{'title','Décomposition en fractions partielles'}),S.rows))==1);
egal(S.branches.expression,(2*exp(2*t)+exp(-t))*heaviside(t));
egal(S.branches.bounds,[2 inf]);
S=inverse('2/(s-2)+1/(s+1); rocMin=-1; rocMax=2');
egal(S.branches.expression,-2*exp(2*t)*heaviside(-t)+exp(-t)*heaviside(t));
assert(S.branches.stable && strcmp(S.branches.causality,'bilatéral'));
S=inverse('2/(s-2)+1/(s+1); rocMax=-1');
egal(S.branches.expression,-(2*exp(2*t)+exp(-t))*heaviside(-t));
S=inverse('(s^2+4*s+5)/(s^2+5*s+6); rocMin=-2');
egal(S.branches.expression,dirac(t)+(exp(-2*t)-2*exp(-3*t))*heaviside(t));

% 6.8 a–d : fractions qui reproduisent les cartes qualitatives.
% Chaque RdC admissible définit une réponse et un verdict distincts.
S=inverse('H(s)=(s-1)/((s+3)*((s+1)^2+1))');
assert(numel(S.branches)==3 && nnz([S.branches.stable])==1);
assert(S.branches(1).stable && strcmp(S.branches(1).causality,'causal'));
S=inverse('H(s)=((s-2)^2+1)/(((s+1)^2+1)*(s-1))');
assert(nnz([S.branches.stable])==1 && S.branches(2).stable);
assert(strcmp(S.branches(2).causality,'bilatéral'));
S=inverse('H(s)=(s+1)/(s*((s-1)^2+1))');
assert(~any([S.branches.stable]));
S=inverse('H(s)=((s+1)^2+1)/(s-1)');
assert(strcmp(S.branches(end).causality,'anticausal'));
% La carte ne décrit pas la partie polynomiale. Un modèle propre
% avec le même pôle permet de vérifier le critère de RdC.
S=inverse('H(s)=1/(s-1)');
assert(S.branches(end).stable && strcmp(S.branches(end).causality,'anticausal'));

% Variantes : déplacement et pondération, pôle double, annulation, impropre.
S=direct('3*(t-2)*exp(-4*(t-2))*u(t-2)+delta(t+1)');
egal(S.X,3*exp(-2*s)/(s+4)^2+exp(s));
egal(S.branches.bounds,[-4 inf]);
assert(strcmp(S.branches.causality,'bilatéral'));
S=inverse('1/(s+2)^2');
assert(nnz(cellfun(@(r)isequal(r,{'title','Décomposition en fractions partielles'}),S.rows))==1);
assert(numel(S.branches)==2 && S.roots.multiplicity==2);
egal(S.branches(2).expression,-t*exp(-2*t)*heaviside(-t));
S=inverse('(s-1)/((s-1)*(s+2)); support=causal');
egal(S.roots.poles,sym(-2));
assert(S.branches.stable);
S=inverse('(s^2+1)/(s+1); support=causal');
assert(~S.branches.stable);
doitEchouer(@()inverse('1/(s^2-1); rocMin=-1; rocMax=2'));
doitEchouer(@()direct('cos(2*t)'));
S=direct('25*exp(-5*t)*u(t)');
assert(strcmp(S.answers{3},'\mathrm{Z\acute{e}ros}\quad \infty'));
S=direct('u(t)');
assert(~any(contains(S.answers,'\varnothing')));
S=direct('delta(t)');
assert(strcmp(S.answers{3},'\mathrm{Z\acute{e}ros}\quad \mathrm{aucun}'));
S=direct('exp(-2*t)*(u(t)-u(t-3))');
assert(nnz(cellfun(@(r)isequal(r,{'title','Linéarité'}),S.rows))==1);
S=direct('(exp(-t)*u(t))@(exp(-2*t)*u(t))');
egal(S.X,1/((s+1)*(s+2)));
egal(S.branches.bounds,[-1 inf]);
egal(S.branches.expression,(exp(-t)-exp(-2*t))*heaviside(t));
assert(any(cellfun(@(r)isequal(r,{'title','Convolution'}),S.rows)));
S=direct('(delta(t)-2*exp(-3*t)*u(t))@(exp(-t)*u(t))');
egal(S.X,1/(s+3));
egal(S.branches.bounds,[-3 inf]);
S=direct('delta(t+2)@u(t)');
egal(S.X,exp(2*s)/s);
egal(S.branches.bounds,[0 inf]);
assert(strcmp(S.branches.causality,'indéterminée'));
doitEchouer(@()direct('u(t)@u(-t)'));
testerInterface;
fprintf('TP6 6.1, 6.2, 6.3 et 6.8, variantes et interface : vérifiés.\n');
end

function egal(actual,expected)
assert(isequal(size(actual),size(expected)),'Dimensions inattendues.');
for k=1:numel(actual)
    if isequal(actual(k),sym(expected(k))), continue; end
    assert(isAlways(simplify(actual(k)-expected(k))==0,'Unknown','false'), ...
        'Résultat inattendu : %s, attendu : %s.',char(actual(k)),char(sym(expected(k))));
end
end

function doitEchouer(action)
rejected=false;
try
    action();
catch
    rejected=true;
end
assert(rejected,'Les données incompatibles ont été acceptées.');
end

function testerInterface
fig=AssistantMATLAB;
cleanup=onCleanup(@() delete(fig));
fig.Visible='off';
menus=findall(fig,'Type','uidropdown');
mode=menus(arrayfun(@(m)any(strcmp(m.Items,'Laplace')),menus));
mode.Value='Laplace';
mode.ValueChangedFcn(mode,[]);
menus=findall(fig,'Type','uidropdown');
op=menus(arrayfun(@(m)any(strcmp(m.Items,'Réponse à une entrée')),menus));
assert(isscalar(op),'Le menu Laplace doit offrir les transformées et les réponses de systèmes.');
input=findall(fig,'Tag','equationSignal');
button=findall(fig,'Tag','resoudre');
tabs=findall(fig,'Type','uitabgroup');
for item={'Directe','Inverse'}
    op.Value=item{1};
    op.ValueChangedFcn(op,[]);
    if strcmp(item{1},'Directe')
        input.Value='exp(-2*t)*(u(t)-u(t-3))';
    else
        input.Value='3*s/(s^2-s-2)';
    end
    button.ButtonPushedFcn(button,[]);
    assert(strcmp(tabs.SelectedTab.Title,'Réponse'));
    textTab=findall(fig,'Type','uitab','Title','Démarche');
    grid=findall(textTab,'Type','uigridlayout');
    labels=findall(grid,'Type','uilabel');
    layoutRows=arrayfun(@(label)label.Layout.Row(1),labels);
    [~,order]=sort(layoutRows);
    labels=arrayfun(@(label)string(label.Text),labels(order));
    isTitle=startsWith(labels,'Étape');
    assert(~isTitle(end) && ~any(isTitle(1:end-1) & isTitle(2:end)));
    axes=findall(fig,'Type','axes');
    maps=axes(arrayfun(@(ax)strcmp(ax.XLabel.String,'Re(s)'),axes));
    if ~isscalar(maps) || isempty(findall(maps,'Type','patch'))
        labels=findall(fig,'Type','uilabel');
        messages=arrayfun(@(label)join(string(label.Text),newline),labels,'UniformOutput',false);
        error('Carte manquante pour %s : %s',item{1},strjoin(string(messages),newline));
    end
    if strcmp(item{1},'Directe')
        markers=findall(maps,'Type','line','Marker','o');
        assert(isscalar(markers) && numel(markers.XData)==10);
        assert(all(abs(markers.YData)>0));
    else
        answerLabels=findall(tabs.SelectedTab,'Tag','resultatMathematique');
        answerLines=string(answerLabels.Text);
        assert(startsWith(answerLines(1),'$x(t)=') && ~any(startsWith(answerLines,'$X(s)=')));
        branch=findall(fig,'Tag','laplaceRocBranch');
        assert(strcmp(branch.Visible,'on') && numel(branch.Items)==3);
        branch.Value=branch.Items{2}; branch.ValueChangedFcn(branch,[]);
        shaded=findall(maps,'Type','patch');
        assert(min(shaded.XData)==-1 && max(shaded.XData)==2);
    end
end
op.Value='Directe'; op.ValueChangedFcn(op,[]);
input.Value='(exp(-t)*u(t))@(exp(-2*t)*u(t))';
button.ButtonPushedFcn(button,[]);
assert(strcmp(tabs.SelectedTab.Title,'Réponse'));
plots=findall(fig,'Type','axes');
time=plots(arrayfun(@(ax)strcmp(ax.XLabel.String,'t (s)'),plots));
assert(isscalar(time) && ~isempty(findall(time,'Type','line')));
end

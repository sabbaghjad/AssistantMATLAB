function testerEquationDifferencesZ
input='y[n]+6*y[n-1]+8*y[n-2]=8*delta[n]; y[-1]=5; y[-2]=2';
S=equationDifferencesZ(input);
z=sym('z');
assert(isAlways(simplifyFraction(S.Y-(-38-40*z^(-1))/(1+6*z^(-1)+8*z^(-2)))==0));
n=0:12;
expected=-56*(-4).^n+18*(-2).^n;
actual=S.branches.sample(n);
assert(isequal(actual,expected) && isequal(actual(1:2),[-38 188]));
history=[2 5 actual];
assert(isequal(history(3:end)+6*history(2:end-1)+8*history(1:end-2),8*(n==0)));
assert(any(cellfun(@(row) contains(row{2},'y[-1]=5') && contains(row{2},'y[-2]=2'),S.rows)));
assert(any(cellfun(@(row) contains(row{2},'y[n-2]\longmapsto z^{-2}Y(z)+z^{-1}y[-1]+y[-2]'),S.rows)));
formula='Y(z)=\frac{-38-40z^{-1}}{1+6z^{-1}+8z^{-2}}';
assert(strcmp(S.answers{2},formula));
assert(any(cellfun(@(row) strcmp(row{2},formula),S.rows)));
equations=S.rows(cellfun(@(row) strcmp(row{1},'eq'),S.rows));
assert(all(cellfun(@(row) isempty(regexp(row{2},'(?<![A-Za-z\\])q(?![A-Za-z])','once')),equations)));

variant=equationDifferencesZ('2y[n]-y[n-1]=4δ[n-2]; y[-1]=0');
assert(isequal(variant.branches.sample(0:5),[0 0 2 1 1/2 1/4]));
assert(any(cellfun(@(row) strcmp(row{2},'4\delta[n-2]\longleftrightarrow 4z^{-2}'),variant.rows)));
assert(any(cellfun(@(row) strcmp(row{2},'-4\delta[n-1]\longleftrightarrow -4z^{-1}'),variant.rows)));
variant=equationDifferencesZ('y[n]-0.5*y[n-1]=0; y[-1]=2');
assert(isequal(variant.branches.sample(0:5),.5.^(0:5)));
missing=false;
try
    equationDifferencesZ('y[n]-y[n-2]=delta[n]; y[-1]=0');
catch err
    missing=contains(err.message,'y[-2]');
end
assert(missing,'La condition initiale manquante doit être identifiée.');

fig=AssistantMATLAB;
cleanup=onCleanup(@()delete(fig));
mode=findall(fig,'Type','uidropdown','Value','Fourier');
op=findall(fig,'Type','uidropdown','Value','Directe');
mode.Value='Z'; mode.ValueChangedFcn(mode,[]);
op.Value='Équation aux différences'; op.ValueChangedFcn(op,[]);
entry=findall(fig,'Tag','equationSignal');
assert(strcmp(entry.Value,extractBefore(input,';')));
example=findall(fig,'Tag','exempleSaisie'); example.ButtonPushedFcn(example,[]);
initialField=findall(fig,'Tag','saisie_passeY');
assert(isequal(string(initialField.Value(:)),["y[-1]=5";"y[-2]=2"]));
run=findall(fig,'Tag','resoudre'); run.ButtonPushedFcn(run,[]);
tab=findall(fig,'Type','uitab','Title','Réponse');
answer=findall(tab,'Tag','resultatMathematique');
assert(startsWith(string(answer.Text{1}),'$y[n]='));
assert(strcmp(answer.Text{2},['$' notationCours(formula) '$']));
plotTab=findall(fig,'Type','uitab','Title','Signal discret');
graph=findall(plotTab,'Type','stem');
assert(isscalar(graph) && isequal(graph.XData,n) && isequal(graph.YData,expected));
assert(strcmp(graph.Parent.YLabel.String,'y[n]'));
conversion=conversionRecurrenceZ('y[n]=x[n]+y[n-2]/4');
transfer=1/(1-z^(-2)/4);
assert(isAlways(simplifyFraction(conversion.H-transfer)==0) && isempty(conversion.branches));
assert(contains(conversion.answers{1},'z^{-2}') && contains(conversion.answers{2},'y[n-2]'));
reverse=conversionRecurrenceZ('h(z)=1/(1-z^-2/4)');
assert(strcmp(reverse.answers{1},conversion.answers{2}));
assert(strcmp(reverse.copy,'y[n]=x[n]+(1/4)*y[n-2]'));
initialState=conversionRecurrenceZ('y[n]=x[n]+y[n-2]/4; x[n]=0; y[-1]=2; y[-2]=4');
assert(max(abs(initialState.branches.sample(0:5)-(1/2).^(0:5)))<1e-12);
inputHistory=conversionRecurrenceZ('y[n]=x[n-1]; x[n]=delta[n]; x[-1]=2');
assert(isequal(inputHistory.branches.sample(0:3),[2 1 0 0]));
implicit=conversionRecurrenceZ(input);
assert(isAlways(simplifyFraction(implicit.Y-S.Y)==0));
target='y[n]=x[n]+y[n-2]/4; y[n]=(1/2)^n*u[n]';
findHistory=conversionRecurrenceZ([target '; x[n]=0'],'conditions');
assert(all(isAlways(findHistory.initial==[2;4])));
findInput=conversionRecurrenceZ([target '; repos'],'entree');
assert(isAlways(simplifyFraction(findInput.X-(1+z^(-1)/2))==0));
assert(isequal(findInput.branches.sample(0:3),[1 1/2 0 0]));
try
    conversionRecurrenceZ('y[n]=x[n-1]; y[n]=delta[n]; repos','entree');
    error('test:avanceAcceptee','Une solution non causale a été acceptée.');
catch err
    assert(contains(err.message,'avant n=0'));
end

method=findall(fig,'Tag','zInterpretation');
method.Value='conversion'; method.ValueChangedFcn(method,[]);
entry.Value='H(z)=1/(1-z^-2/4); x[n]=delta[n]; repos';
run.ButtonPushedFcn(run,[]);
assert(any(contains(string(answer.Text),'y[n-2]')));
graph=findall(plotTab,'Type','stem');
assert(isscalar(graph) && isequal(graph.YData(1:5),[1 0 1/4 0 1/16]));
method.Value='conditions'; method.ValueChangedFcn(method,[]);
example=findall(fig,'Tag','exempleSaisie'); example.ButtonPushedFcn(example,[]);
run.ButtonPushedFcn(run,[]);
assert(any(contains(string(answer.Text),'y[-2]=4')));
method.Value='entree'; method.ValueChangedFcn(method,[]);
example=findall(fig,'Tag','exempleSaisie'); example.ButtonPushedFcn(example,[]);
run.ButtonPushedFcn(run,[]);
assert(any(startsWith(string(answer.Text),'$x[n]=')));
graph=findall(plotTab,'Type','stem');
assert(isscalar(graph) && isequal(graph.YData(1:4),[1 1/2 0 0]));
method.Value='excitation'; method.ValueChangedFcn(method,[]);
assert(strcmp(entry.Value,extractBefore(input,';')));
drawnow;
disp('TP5 5.16 : Y(z), récurrence, conditions initiales et interface validés.');
end

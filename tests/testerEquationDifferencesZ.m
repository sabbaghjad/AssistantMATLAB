function testerEquationDifferencesZ
input='y[n]+6*y[n-1]+8*y[n-2]=8*delta[n]; y[-1]=5; y[-2]=2';
S=equationDifferencesZ(input);
z=sym('z'); q=1/z;
assert(isAlways(simplifyFraction(S.Y-(-38-40*q)/(1+6*q+8*q^2))==0));
n=0:12;
expected=-56*(-4).^n+18*(-2).^n;
actual=S.branches.sample(n);
assert(isequal(actual,expected) && isequal(actual(1:2),[-38 188]));
history=[2 5 actual];
assert(isequal(history(3:end)+6*history(2:end-1)+8*history(1:end-2),8*(n==0)));
assert(any(cellfun(@(row) contains(row{2},'y[-1]=5') && contains(row{2},'y[-2]=2'),S.rows)));
assert(any(cellfun(@(row) contains(row{2},'y[n-2]\longmapsto q^{2}Y(z)'),S.rows)));

variant=equationDifferencesZ('2y[n]-y[n-1]=4δ[n-2]; y[-1]=0');
assert(isequal(variant.branches.sample(0:5),[0 0 2 1 1/2 1/4]));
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
assert(strcmp(entry.Value,input));
run=findall(fig,'Text','RESOUDRE'); run.ButtonPushedFcn(run,[]);
tab=findall(fig,'Type','uitab','Title','Réponse');
answer=findall(tab,'Type','uilabel');
assert(startsWith(string(answer.Text{1}),'$y[n]='));
plotTab=findall(fig,'Type','uitab','Title','Signal discret');
graph=findall(plotTab,'Type','stem');
assert(isscalar(graph) && isequal(graph.XData,n) && isequal(graph.YData,expected));
assert(strcmp(graph.Parent.YLabel.String,'y[n]'));
drawnow;
disp('TP5 5.16 : Y(z), récurrence, conditions initiales et interface validés.');
end

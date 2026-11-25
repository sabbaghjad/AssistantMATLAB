function testerDemarches
% Le contenu du calcul du motif doit être identique dans les deux parcours.
for motif={'-rect(t+3.5,3)+trian(t-1,4)','3*trian(t+2,6)-2*rect(t,5)+rect(t-4,1)'}
    sol=fourierFenetres(motif{1});
    pieces=arrayfun(@(term) latexFenetre(struct('terms',term)),sol.terms,'UniformOutput',false);
    expected=demarcheFormes(sol.terms,pieces,'X_1');
    [direct,~,~]=fourierSignalDessine(motif{1});
    affine=fourierSignalDessine([motif{1} ';a=3,b=-2,c=4']);
    assert(isequal(expected,direct) && isequal(direct,affine(1:numel(direct))));
    assert(nnz(cellfun(@(r) strcmp(r{1},'title'),direct))==numel(pieces)+2);
end
fig=AssistantMATLAB; cleanup=onCleanup(@() delete(fig));
mode=findall(fig,'Type','uidropdown','Value','Fourier');
op=findall(fig,'Type','uidropdown','Value','Directe');
box=findall(fig,'Type','uieditfield','Visible','on');
run=findall(fig,'Text','RESOUDRE');
for input={'h(t)@x(t)','rect(t,2)@trian(t-1,4)','x(t)@x(t); X(w)=3/(2+1i*w)'}
    box.Value=input{1}; run.ButtonPushedFcn(run,[]);
    labels=string({findall(fig,'Type','uilabel').Text});
    assert(any(contains(labels,notationCours(paireFourier('Convolution')))),strjoin(labels,newline));
end
[~,F]=fourierProprietes('x(t)@x(t); X(omega)=3/(2+1i*omega)',{});
assert(isAlways(subs(F,sym('omega','real'),0)==sym(9)/4));
rows=fourierEchantillonnage('omega0*sinc(omega0*t)^2','Échantillonnage');
for name={'Sinc','Multiplication','Train d’impulsion'}
    i=find(cellfun(@(row) isequal(row,{'title',name{1}}),rows),1);
    assert(~isempty(i) && isequal(rows{i+1},{'eq',paireFourier(name{1})}));
end
cases={'Laplace','Directe','2*exp(-3*t); support=t>=0','C=2'; ...
    'Z','Directe','3*2^n; support=n<=-1','a=2'; ...
    'Laplace','Inverse','1/(s+2); support=causal','e^{pt}u(t)'; ...
    'Z','Inverse','z/(z-2); support=causal','a^nu[n]'};
for i=1:size(cases,1)
    mode.Value=cases{i,1}; mode.ValueChangedFcn(mode,[]);
    op.Value=cases{i,2}; op.ValueChangedFcn(op,[]);
    box.Value=cases{i,3}; run.ButtonPushedFcn(run,[]);
    labels=arrayfun(@(label) join(reshape(string(label.Text),[],1),newline),findall(fig,'Type','uilabel'),'UniformOutput',false);
    labels=string(labels);
    assert(~any(contains(labels,'Resolution impossible')) && any(contains(labels,cases{i,4})),strjoin(labels,newline));
end
disp('Démarches communes et paires Z/Laplace validées.');
end

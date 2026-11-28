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
formatTests={'Fourier','Directe','sqrt(2)*exp(-t)*u(t)',{'1{,}4142'}, {'\sqrt{2}'}; ...
    'Fourier','Inverse','0.5/(1+1i*w)',{'}{2}'}, {'0{,}5'}; ...
    'Laplace','Directe','0.5*exp(-sqrt(2)*t)*u(t)',{'1{,}4142'}, {'\sqrt{2}'}; ...
    'Laplace','Inverse','1/(s+sqrt(2)); support=causal',{'1{,}4142'}, {'\sqrt{2}'}; ...
    'Laplace','Directe','exp(1)*exp(-t)*u(t)',{'\mathrm{e}'}, {'2{,}7183'}};
answer=findall(findall(fig,'Type','uitab','Title','Réponse'),'Type','uilabel');
for i=1:size(formatTests,1)
    mode.Value=formatTests{i,1}; mode.ValueChangedFcn(mode,[]);
    op.Value=formatTests{i,2}; op.ValueChangedFcn(op,[]);
    box.Value=formatTests{i,3}; run.ButtonPushedFcn(run,[]);
    shown=join(string(answer.Text));
    assert(all(cellfun(@(token) contains(shown,token),formatTests{i,4})),shown);
    assert(~any(contains(shown,formatTests{i,5})),shown);
end
assert(strcmp(notationCours(['a=' latexCalcul(sym(3)/4)]),'a=\frac{3}{4}'));
assert(strcmp(notationCours(['a=' latexCalcul(sym(111)/101)]),'a\approx 1{,}099'));
[~,formula,~,copy]=fourierInverse('0.5/(sqrt(2)+1i*w)',{});
assert(contains(notationCours(formula),'1{,}4142') && contains(copy,'2^(1/2)') && ~contains(copy,'1.4142'));
mixed=notationCours(latexCalcul(sym(3)/4+sym(1i)*sqrt(sym(2))));
assert(contains(mixed,'\frac{3}{4}') && contains(mixed,'1{,}4142') && contains(mixed,'j'));
piExact=sym(pi);
assert(strcmp(latexCalcul(piExact/13),latex(piExact/13)));
assert(strcmp(latexCalcul(exp(sym(2))),latex(exp(sym(2)))));
assert(strcmp(latexCalcul(exp(sqrt(sym(2)))),latex(exp(sqrt(sym(2))))));
assert(strcmp(latexCalcul(str2sym('catalan')),latex(str2sym('catalan'))));
assert(strcmp(texteCalcul(piExact/13),'π/13'));
mixed=notationCours(latexCalcul(piExact+sqrt(sym(2))));
assert(contains(mixed,'\pi') && contains(mixed,'1{,}4142'));
disp('Affichage des fractions simples et valeurs arrondies vérifié en Fourier et Laplace.');
end

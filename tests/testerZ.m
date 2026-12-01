function testerZ
z=sym('z'); q=1/z;
w=sym(pi)/4; t=q/2;
direct={
'x[n]=sin(π*n/4)u[n]',sin(w)*q/(1-2*cos(w)*q+q^2)
'x[n]=δ[n+3]−δ[n−3]',z^3-q^3
'x[n]=(1/2)^|n|; condition=(1/2)<1',1/(1-q/2)-1/(1-2*q)
'x[n]=(1/2)^(n−1)u[n−1]',q/(1-q/2)
'x[n]=(1/2)^(n+1)u[n+1]',z/(1-q/2)
'x[n]=n³(0.5)ⁿu[n]',t*(1+4*t+t^2)/(1-t)^4
'x[n]=10cos(n*π/4+π/4)',10*(cos(w)-q)/(1-2*cos(w)*q+q^2)
'x[n]=(n+1)²u[n]',(1+q)/(1-q)^3
'3*(2/3)^(n-2)*u[n-2]',3*q^2/(1-2*q/3)
};
failures={};
ranges=[1 inf;0 inf;.5 2;.5 inf;.5 inf;.5 inf;1 inf;1 inf;2/3 inf];
catalogue=catalogueZ; assert(numel(catalogue)==21);
plots=figure('Visible','off'); plotCleanup=onCleanup(@() delete(plots));
layout=tiledlayout(plots,1,2); time=nexttile(layout); map=nexttile(layout);
for k=1:size(direct,1)
    try
        S=transformeeZ(direct{k,1},'Directe');
        assert(isAlways(simplify(S.X-direct{k,2})==0));
        v=-5:12; y=S.branches.sample(v);
        assert(numel(y)==numel(v) && all(isfinite(y)));
        assert(max(abs(S.branches.bounds(1)-ranges(k,1)))<1e-12 && isequal(S.branches.bounds(2),ranges(k,2)));
        tracerZ(time,map,S,1,'Partie réelle');
        assert(isequal(findobj(time,'Type','stem').YData,real(S.branches.sample(S.n))));
        assert(~isempty(findobj(map,'Type','patch')));
        if k==4
            titles=cellfun(@(r)r{2},S.rows(cellfun(@(r)strcmp(r{1},'title'),S.rows)),'UniformOutput',false);
            assert(isequal(titles,{'Exponentielle','Décalage'}));
            assert(any(cellfun(@(r)strcmp(r{2},catalogue(2).paire),S.rows)));
        elseif k==6
            assert(nnz(cellfun(@(r) isequal(r,{'title','Dérivé'}),S.rows))==3);
            assert(isequal(S.poles,repmat(0.5,4,1)));
            assert(contains(strjoin(S.answers),'m=4') && contains(strjoin(S.answers),'\mathrm{Stable}'));
        end
        % Comparaison indépendante avec les coefficients de la série de Laurent.
        if k~=3
            Q=sym('q'); series=taylor(subs(S.X,z,1/Q)*Q^5,Q,'Order',19);
            for j=1:numel(v)
                assert(abs(y(j)-double(subs(diff(series,Q,v(j)+5),Q,0)/factorial(v(j)+5)))<1e-8);
            end
        else
            assert(max(abs(y-0.5.^abs(v)))<1e-12);
        end
        fprintf('OK directe %d\n',k);
    catch err
        failures{end+1}=sprintf('Directe %d : %s',k,getReport(err,'basic','hyperlinks','off'));
    end
end
v=-5:6;
capture=transformeeZ('1/(1-0.25*(z^-2));rocMin=0.5','Inverse');
assert(startsWith(capture.answers{1},'x[n]='));
assert(any(strcmp(capture.answers,'\mathrm{Stable}')));
assert(isequal(capture.branches.sample(-1:3),[0 1 0 0.25 0]));
tests={
'1/(1-q^2/4); rocMin=1/2',.5*(.5.^v+(-.5).^v).*(v>=0)
'1/(1-q^2/4); rocMax=1/2',-.5*(.5.^v+(-.5).^v).*(v<0)
'1/(1+q^2/4); rocMin=1/2',.5*((.5i).^v+(-.5i).^v).*(v>=0)
'H(z)=(1-q)/(1-q-3*q^2/4); rocMin=3/2',(.25*1.5.^v+.75*(-.5).^v).*(v>=0)
'(1-q)/((1-q)*(1-q-3*q^2/4)); support=causal',(.75*1.5.^v+.25*(-.5).^v).*(v>=0)
'H(z)=(1-q/4)/((1-q/4)*(1-q/3)); support=causal',(1/3).^v.*(v>=0)
'1/(1-q/3)^2; support=causal',(v+1).*(1/3).^v.*(v>=0)
'(2-q)/(1-q-3*q^2/4); rocMin=3/2',(1.5.^v+(-.5).^v).*(v>=0)
'(1-q-3*q^2/4)/(2-q); rocMin=1/2',-2*.5.^v.*(v>=0)+2.5*(v==0)+.75*(v==1)
'1/((1-q)*(1+q)); support=causal',(1+(-1).^v)/2.*(v>=0)
'(1-q^3)/(1-q); support=causal',double(v>=0 & v<=2)
'(q-q^2)/((1-q)*(1-2*q+2*q^2)); support=causal',sqrt(2).^v.*sin(pi*v/4).*(v>=0)
};
for k=1:size(tests,1)
    try
        S=transformeeZ(tests{k,1},'Inverse');
        assert(max(abs(S.branches.sample(v)-tests{k,2}))<1e-8);
        tracerZ(time,map,S,1,'Partie réelle');
        assert(~isempty(findobj(time,'Type','stem')) && ~isempty(findobj(map,'Type','patch')));
        if k==4
            assert(isequal(sort(S.poles(:)),[-.5;1.5]) && isequal(sort(S.zeros(:)),[0;1]));
            assert(isequal(S.branches.bounds,[1.5 inf]) && contains(strjoin(S.answers),'\mathrm{Instable}'));
        elseif k==6
            assert(numel(S.poles)==1 && contains(strjoin(S.answers),'\mathrm{Stable}'));
        end
        fprintf('OK inverse %d\n',k);
    catch err
        failures{end+1}=sprintf('Inverse %d : %s',k,getReport(err,'basic','hyperlinks','off'));
    end
end
S=transformeeZ('1/((1-q/2)*(1-2*q))','Inverse');
assert(numel(S.branches)==3 && isequal(S.branches(2).bounds,[.5 2]));
expected=(.5.^v/(-3)).*(v>=0)-(4/3)*2.^v.*(v<0);
assert(max(abs(S.branches(2).sample(v)-expected))<1e-10);
S=transformeeZ('H(z)=1/(1-q); support=causal','Inverse');
assert(contains(strjoin(S.answers),'\mathrm{Instable}'));
S=transformeeZ('H(z)=(1-3*q/2)/(1-7*q/2+q^2/2); support=causal','Inverse');
p=(7+[1 -1]*sqrt(41))/4; A=(p(1)-1.5)/diff(fliplr(p));
assert(max(abs(sort(S.poles(:))-sort(p(:))))<1e-10 && isequal(sort(S.zeros(:)),[0;1.5]));
assert(abs(S.branches.bounds(1)-p(1))<1e-10 && contains(strjoin(S.answers),'\mathrm{Instable}'));
h=(A*p(1).^v+(1-A)*p(2).^v).*(v>=0);
assert(max(abs(S.branches.sample(v)-h))<1e-9);
shown=notationCours(S.answers{1});
assert(startsWith(shown,'h[n]\approx') && count(shown,'\right)^{n}')==2);
assert(count(shown,'u[n]')==2 && ~contains(shown,{'\sqrt','\frac','(-1)^{n}'}));
decimal=transformeeZ('H(z)=(1-1.5*z^-1)/(1-3.5*z^-1+0.5*z^-2); support=causal','Inverse');
assert(isequal(decimal.X,S.X) && isequal(decimal.answers,S.answers));
assert(contains(decimal.rows{1}{2},'1.5') && contains(decimal.rows{1}{2},'3.5'));
assert(any(contains(decimal.answers,'0{,}1492') & contains(decimal.answers,'3{,}3508') & contains(decimal.answers,'m=1')));
zerosRow=decimal.answers(contains(decimal.answers,'Z\acute{e}ros'));
assert(isscalar(zerosRow) && contains(zerosRow{1},'\frac{3}{2}') && ~contains(zerosRow{1},'1{,}5'));
assert(contains(shown,'0{,}4219') && contains(shown,'0{,}5781'));
partial=cellfun(@(row) notationCours(row{2}),decimal.rows,'UniformOutput',false);
partial=partial(startsWith(partial,'H(z)\approx '));
assert(isscalar(partial) && contains(partial{1},'\frac{0{,}4219}{1-0{,}1492z^{-1}}') && ...
    contains(partial{1},'\frac{0{,}5781}{1-3{,}3508z^{-1}}'));
assert(strcmp(decimal.copy,S.copy) && contains(decimal.copy,'41') && ~contains(decimal.copy,'3.3508'));
tracerZ(time,map,S,1,'Partie réelle');
assert(~isempty(findobj(time,'Type','stem')) && ~isempty(findobj(map,'DisplayName','Pôles')));
devoirH='H(z)=(1-3*q/2)/(1-7*q/2+q^2/2); support=causal';
devoirStep='S(z)=(1-3*q/2)/((1-q)*(1-7*q/2+q^2/2)); support=causal';
step=transformeeZ(devoirStep,'Inverse','echelon');
assert(max(abs(step.branches.sample(v)-cumsum(h)))<1e-9);
assert(isAlways(simplifyFraction(step.H-S.X)==0));
assert(any(contains(step.answers,'\mathrm{Instable}')));
assert(startsWith(step.copy,'s[n]=') && ~contains(step.copy,'3.3508'));
assert(startsWith(notationCours(step.branches.displayLabel),'|z|>3{,}3508') && ...
    startsWith(notationCours(step.rocCarte{1}.displayLabel),'|z|>3{,}3508'));
assert(isequal(step.branches.limits,S.branches.limits));
sameInput='(2-q)/(1-q-0.75*q^2); support=causal';
fromStep=transformeeZ(['S(z)=' sameInput],'Inverse','echelon');
fromImpulse=transformeeZ(sameInput,'Inverse','impulsion');
indices=-1:3;
assert(isequal(fromImpulse.branches.sample(indices),[0 2 1 2.5 3.25]));
assert(isequal(fromStep.branches.sample(indices),fromImpulse.branches.sample(indices)));
assert(isequal(fromStep.rocCarte{1}.bounds,[1.5 inf]));
assert(numel(fromStep.answers)==8 && ~any(cellfun(@(row)contains(row{2},'h[n]='),fromStep.rows)));
assert(startsWith(fromStep.copy,'s[n]=') && ~contains(fromStep.copy,'h[n]='));
devoirD=transformeeZ(devoirH,'Inverse','impulsion');
devoirE=transformeeZ(devoirH,'Inverse','echelon');
devoirEBare=transformeeZ(erase(devoirH,'H(z)='),'Inverse','echelon');
assert(isequal(devoirE.X,step.X) && isequal(devoirEBare.X,step.X));
assert(max(abs(devoirD.branches.sample(0:3)-[1 2 6.5 21.75]))<1e-9);
assert(max(abs(devoirE.branches.sample(0:3)-[1 3 9.5 31.25]))<1e-9);
assert(any(strcmp(devoirD.answers,'\mathrm{Instable}')) && any(contains(devoirE.answers,'\mathrm{Instable}')));
assert(~any(cellfun(@(row) any(contains(row{2},{'h[n]\not\to 0','absolument\ sommable','Longleftrightarrow\quad \max_k'})),devoirD.rows)));
assert(any(cellfun(@(row) startsWith(row{2},'S(z)=H(z)U(z)'),devoirE.rows)));
eqs=cellfun(@(row)row{2},devoirE.rows,'UniformOutput',false);
assert(~any(contains(eqs,'-u[-n-1]\longleftrightarrow')));
negative=find(contains(eqs,'1-4{,}5z^{-1}+4z^{-2}-0{,}5z^{-3}'),1);
positive=find(contains(eqs,'z^{3}-4{,}5z^{2}+4z-0{,}5'),1);
decomposition=find(strcmp(eqs,'Fractions partielles'),1);
assert(isscalar(negative) && isscalar(positive) && isscalar(decomposition));
assert(negative<positive && positive<decomposition);
assert(contains(eqs{decomposition+1},'1-z^{-1}') && count(eqs{decomposition+1},'z^{-1}')==3);
assert(numel(devoirE.answers)==8 && startsWith(devoirE.answers{1},'s[n]='));
assert(any(contains(devoirE.answers,'Analyse\ LTI')) && any(strcmp(devoirE.answers,'\mathrm{IIR}')));
assert(any(contains(devoirE.answers,'P\hat{o}les\ de}\ H(z)')) && ...
    any(contains(devoirE.answers,'Z\acute{e}ros\ de}\ H(z)')));
assert(nnz(contains(devoirE.answers,'RdC\ de}\ S(z)\ \mathrm{et}\ H(z)'))==1);
assert(any(contains(devoirE.answers,'est\ hors\ de\ la\ RdC')));
assert(nnz(cellfun(@(row)startsWith(row{2},'s[n]='),devoirE.rows))==1);
assert(~any(cellfun(@(row)contains(row{2},'h[n]='),devoirE.rows)));
assert(startsWith(devoirE.copy,'s[n]=') && ~contains(devoirE.copy,'h[n]='));
cancelledStep=transformeeZ('H(z)=(1-q)/(1-q/2); support=causal','Inverse','echelon');
assert(isequal(cancelledStep.branches.bounds,[0.5 inf]));
assert(isequal(cancelledStep.branches.sample(0:3),[1 0.5 0.25 0.125]));
suite=transformeeZ(devoirH,'Inverse','suite');
assert(~suite.system && ~isfield(suite,'H') && isequal(suite.X,S.X));
assert(~any(contains(suite.answers,{'Analyse','Instable','Causal','IIR'})));
assert(startsWith(suite.copy,'x[n]=') && startsWith(notationCours(suite.branches.displayLabel),'|z|>3{,}3508'));
delay=transformeeZ('u[n-1]','Directe','echelon');
assert(isAlways(delay.H==q) && isequal(delay.branches.bounds,[1 inf]));
assert(isequal(delay.rocCarte{1}.bounds,[0 inf]) && ~delay.rocCarte{1}.includesZero);
assert(any(strcmp(delay.answers,'\mathrm{FIR}')));
assert(any(contains(delay.answers,'RdC\ de}\ S(z)')) && any(contains(delay.answers,'RdC\ de}\ H(z)')));
assert(startsWith(delay.answers{1},'S(z)=') && startsWith(delay.copy,'S(z)='));
assert(any(cellfun(@(row)startsWith(row{2},'FIR.'),delay.rows)) && any(contains(delay.answers,'\mathrm{Stable}')));
impulseDelay=transformeeZ('delta[n-1]','Directe','impulsion');
assert(strcmp(impulseDelay.branches.label,'|z|>0'));
withPi=transformeeZ('pi*u[n]','Directe','suite');
assert(contains(withPi.answers{1},'\pi') && ~contains(withPi.answers{1},'3{,}1416'));
withE=transformeeZ('1/(1-exp(-1)*q); support=causal','Inverse');
assert(contains(withE.answers{1},'\mathrm{e}') && ~contains(withE.answers{1},'0{,}3679'));
assert(contains(withE.copy,'exp(-1)'));
convolution=transformeeZ('delta[n-2]@(0.5^n*u[n])','Directe');
assert(isAlways(simplifyFraction(convolution.X-q^2/(1-q/2))==0));
assert(isequal(convolution.branches.bounds,[0.5 inf]));
assert(isequal(convolution.branches.sample(0:4),[0 0 1 0.5 0.25]));
assert(any(cellfun(@(r)isequal(r,{'title','Convolution'}),convolution.rows)));
cancelled=transformeeZ('(delta[n]-0.5*delta[n-1])@(0.5^n*u[n])','Directe');
assert(isequal(cancelled.X,sym(1)) && isequal(cancelled.branches.bounds,[0 inf]));
assert(cancelled.branches.includesZero && cancelled.branches.includesInfinity);
twoSided=transformeeZ('(0.5^n*u[n])@(2^n*u[-n-1])','Directe');
assert(isAlways(simplifyFraction(twoSided.X+1/((1-q/2)*(1-2*q)))==0));
assert(isequal(twoSided.branches.bounds,[0.5 2]));
nearUnit=transformeeZ('1/(1-0.99996*q); support=causal','Inverse','impulsion');
assert(startsWith(notationCours(nearUnit.branches.displayLabel),'|z|>1') && ...
    contains(nearUnit.branches.displayLabel,'\mathrm{exact}') && any(strcmp(nearUnit.answers,'\mathrm{Stable}')));
assert(isAlways(simplifyFraction(transformeeZ(S.copy,'Directe','impulsion').X-S.X)==0));
stepDirect=transformeeZ(step.copy,'Directe','echelon');
assert(isAlways(simplifyFraction(stepDirect.X-step.X)==0) && isAlways(simplifyFraction(stepDirect.H-S.X)==0));
suiteDirect=transformeeZ(suite.copy,'Directe','suite');
assert(~suiteDirect.system && isAlways(simplifyFraction(suiteDirect.X-S.X)==0));
assert(isempty(failures),'%s',strjoin(failures,newline));
symbolic={'sin(Ω₀n)u[n]','δ[n+N]-δ[n-N]','a^|n|; condition=|a|<1; condition=a~=0','a^(n-1)u[n-1]','a^(n+1)u[n+1]'};
a=sym('a'); omega=sym('Omega0'); N=sym('N');
reference={sin(omega)*q/(1-2*cos(omega)*q+q^2),z^N-z^(-N), ...
    1/(1-a*q)-1/(1-q/a),q/(1-a*q),z/(1-a*q)};
saved=assumptions(a);
parenthesized=transformeeZ('(a^abs(n));condition=abs(a)<1','Directe');
assert(isAlways(simplify(parenthesized.X-reference{3})==0));
assert(contains(parenthesized.branches.label,'<|z|<'));
for k=1:numel(symbolic)
    S=transformeeZ(symbolic{k},'Directe');
    assert(isAlways(simplify(S.X-reference{k})==0,'Unknown','false'));
    if k==2, assert(contains(S.branches.label,'0<|z|<\infty')); end
    if k==3
        assert(contains(S.branches.label,'a') && contains(S.branches.label,'<|z|<'));
        assert(contains(strjoin(S.answers),'\mathrm{Stable}') && contains(strjoin(S.answers),'Non\ causal'));
    end
end
assert(isequal(assumptions(a),saved));
s=transformeeZ('X(z)=1/(1-2*q)','Inverse');
assert(~s.branches(1).includesInfinity && s.branches(2).includesInfinity);
assert(contains(strjoin(s.answers),'\mathrm{Stable}') && contains(strjoin(s.answers),'\mathrm{Instable}'));
fig=AssistantMATLAB; cleanup=onCleanup(@() delete(fig));
boxes=findall(fig,'Type','uidropdown');
mode=boxes(arrayfun(@(b) any(strcmp(b.Items,'Fourier')),boxes));
op=boxes(arrayfun(@(b) any(strcmp(b.Items,'Directe')),boxes));
component=boxes(arrayfun(@(b) any(strcmp(b.Items,'Module')),boxes));
branch=boxes(arrayfun(@(b) isequal(b.Parent,component.Parent) && any(strcmp(b.Items,'RdC')),boxes));
mode.Value='Z'; mode.ValueChangedFcn(mode,[]);
box=findall(fig,'Tag','equationSignal'); run=findall(fig,'Text','RESOUDRE');
interpretation=findall(fig,'Tag','zInterpretation');
assert(strcmp(interpretation.Parent.Visible,'off') && strcmp(interpretation.Value,'impulsion'));
box.Value='a^(n-1)*u[n-1]; trace=a=1/2'; run.ButtonPushedFcn(run,[]);
st=findall(fig,'Type','stem'); assert(numel(st)==1 && st.YData(st.XData==1)==1);
op.Value='Inverse'; op.ValueChangedFcn(op,[]);
assert(strcmp(interpretation.Parent.Visible,'on'));
box.Value=tests{4,1}; run.ButtonPushedFcn(run,[]);
tab=findall(fig,'Type','uitab','Title','Pôles-zéros et ROC');
ax=findall(tab,'Type','axes');
assert(numel(findall(ax,'Type','patch'))==1 && isequal(ax.DataAspectRatio,[1 1 1]));
assert(isequal(findobj(ax,'DisplayName','Zéros').Marker,'o'));
assert(isequal(findobj(ax,'DisplayName','Pôles').Marker,'x'));
assert(isequal(findobj(ax,'DisplayName','Cercle unité').Color,[0 .55 .17]));
box.Value='H(z)=(1-1.5*z^-1)/(1-3.5*z^-1+0.5*z^-2); support=causal';
run.ButtonPushedFcn(run,[]);
answer=findall(findall(fig,'Type','uitab','Title','Réponse'),'Type','uilabel');
assert(any(contains(string(answer.Text),'0{,}5781')));
assert(~isempty(findobj(ax,'String','$\ 3{,}3508$')));
assert(contains(ax.Title.String,'|z|>3{,}3508'));
assert(contains(branch.Items{1},'3,3508'));
box.Value=devoirH; run.ButtonPushedFcn(run,[]);
impulseAnswer=string(answer.Text{1});
interpretation.Value='echelon'; box.Value=devoirH; run.ButtonPushedFcn(run,[]);
assert(startsWith(string(answer.Text{1}),'$s[n]\approx '));
assert(numel(answer.Text)==8 && ~strcmp(extractAfter(impulseAnswer,'\approx '), ...
    extractAfter(string(answer.Text{1}),'\approx ')));
assert(any(contains(string(answer.Text),'H(z)')) && ~any(contains(string(answer.Text),'h[n]')));
assert(startsWith(ax.Title.String,'$H(z)') && contains(ax.Title.String,'3{,}3508'));
interpretation.Value='suite'; box.Value=devoirH; run.ButtonPushedFcn(run,[]);
assert(startsWith(string(answer.Text{1}),'$x[n]\approx ') && ~any(contains(string(answer.Text),'Instable')));
assert(contains(ax.Title.String,'3{,}3508'));
op.Value='Directe'; op.ValueChangedFcn(op,[]);
assert(strcmp(interpretation.Parent.Visible,'off'));
box.Value='delta[n-2]@(0.5^n*u[n])'; run.ButtonPushedFcn(run,[]);
st=findall(fig,'Type','stem'); assert(isscalar(st) && st.YData(st.XData==2)==1);
box.Value=suite.copy; run.ButtonPushedFcn(run,[]);
assert(startsWith(string(answer.Text{1}),'$X(z)') && any(contains(string(answer.Text),'Analyse')));
op.Value='Inverse'; op.ValueChangedFcn(op,[]);
interpretation.Value='impulsion';
box.Value='1/((1-1i*q/3)*(1-2*q))'; run.ButtonPushedFcn(run,[]);
assert(numel(branch.Items)==3); branch.Value=branch.Items{2}; branch.ValueChangedFcn(branch,[]);
selector=boxes(arrayfun(@(b) contains(b.Tooltip,'équation à copier'),boxes));
assert(numel(selector.Items)==3); selector.Value=2;
copy=findall(fig,'Text','Copier la réponse');
savedClipboard=clipboard('paste'); clipboardCleanup=onCleanup(@()clipboard('copy',savedClipboard));
copy.ButtonPushedFcn(copy,[]);
reference=transformeeZ(box.Value,'Inverse');
assert(strcmp(clipboard('paste'),reference.copies{2}));
for label=component.Items
    component.Value=label{1}; component.ValueChangedFcn(component,[]);
    st=findall(fig,'Type','stem'); assert(all(isfinite(st.YData)));
end
op.Value='Fonction de transfert'; op.ValueChangedFcn(op,[]);
assert(strcmp(interpretation.Parent.Visible,'off'));
box.Value='Y(z)=3/(1-q/2); X(z)=3'; run.ButtonPushedFcn(run,[]);
copy=findall(fig,'Text','Copier la réponse'); copy.ButtonPushedFcn(copy,[]);
result=regexp(clipboard('paste'),'^H\(z\)=(.+)$','tokens','once');
assert(~isempty(result) && isAlways(simplify(str2sym(result{1})-1/(1-q/2))==0));
answer=findall(findall(fig,'Type','uitab','Title','Réponse'),'Type','uilabel');
assert(strcmp(answer.VerticalAlignment,'top') && strcmp(answer.HorizontalAlignment,'left'));
assert(isscalar(answer.Text) && contains(string(answer.Text{1}),'H(z)='));
drawnow;
disp('OK symboles, carte 5.10, tiges, trois branches et quatre composantes dans Version2.');
end

function testerFourier
% Vérification de l'entrée utilisateur jusqu'aux cinq courbes affichées.
fig=AssistantMATLAB; cleanup=onCleanup(@() delete(fig));
eq=findall(fig,'Type','uieditfield','Tag','equationSignal');
button=findall(fig,'Text','RESOUDRE');
assert(isscalar(eq) && isscalar(button));
assert(strcmp(eq.Value,'-rect(t+3.5,3)+trian(t-1,4)'));
operation=findall(fig,'Type','uidropdown','Value','Directe');
assert(isscalar(operation));
answer=findall(findall(fig,'Type','uitab','Title','Réponse'),'Type','uilabel');
operation.Value='Énergie'; operation.ValueChangedFcn(operation,[]);
method=findall(fig,'Type','uidropdown','Tag','zInterpretation');
assert(isscalar(method) && any(strcmp(method.Items,'Parseval')));
method.Value='parseval';
eq.Value='sinc(t)'; button.ButtonPushedFcn(button,[]);
assert(any(startsWith(string(answer.Text),'$E_x=') & contains(string(answer.Text),'\pi')));
operation.Value='Directe'; operation.ValueChangedFcn(operation,[]);
% Premier calcul sur une session neuve sans exemple sélectionné.
eq.Value='2*cos(3*t)*rect(t+1,4)'; button.ButtonPushedFcn(button,[]);
assert(numel(findall(fig,'Type','line'))==5);
free=fourierFenetres(eq.Value); [~,value]=fourierCourbes(free.terms,0,0.7);
expected=integral(@(t) 2*cos(3*t).*exp(-0.7i*t),-3,1); assert(abs(value-expected)<1e-9);
signals={'cos(pi*t)*rect(t,2)','sin(pi*t)*rect(t,2)', ...
    '(1+cos(pi*t))*rect(t,2)','T*trian(t,2*T)', ...
    'T*rect(t,2*T)-T*trian(t,2*T)','-rect(t+3.5,3)+trian(t-1,4)','5*sinc(3*t)'};
for k=1:numel(signals)
    eq.Value=signals{k}; button.ButtonPushedFcn(button,[]);
    if ~any(startsWith(string(answer.Text),'$X(\omega)'))
        disp({findall(fig,'Type','uilabel').Text}'); error('Échec : %s',signals{k});
    end
end
% Variante libre sans ouvrir d'exemple : comparaison avec la définition.
eq.Value='x(t)=-2*RECTANGLE(t+2,3)+3*TRIANGLE(t-1,4)';
button.ButtonPushedFcn(button,[]);
assert(any(startsWith(string(answer.Text),'$X(\omega)')));
assert(numel(findall(fig,'Type','line'))==5);
s=fourierFenetres(eq.Value);
w=[0 0.5 1 3];
[~,X]=fourierCourbes(s.terms,0,w);
ref=arrayfun(@(v) integral(@(t) -2*exp(-1i*v*t),-3.5,-0.5)+ ...
    integral(@(t) 3*(1-abs(t-1)/2).*exp(-1i*v*t),-1,3,'Waypoints',1),w);
assert(max(abs(X-ref))<1e-9);
d=fourierFenetres('-rect(t+3.5,3)+trian(t-1,4)');
[x,X]=fourierCourbes(d.terms,[-4 -2.4 1 3],0);
assert(isequal(x,[-1 -1 1 0]) && X==-1);
for form={'sin(pi*t)*rect(t,2)','cos(pi*t)*rect(t,2)','[1+cos(pi*t)]*[u(t+1)-u(t-1)]'}
    sol=fourierFenetres(form{1}); [~,X]=fourierCourbes(sol.terms,0,w);
    switch sol.terms.mod
        case 'sin', f=@(t) sin(pi*t);
        case 'cos', f=@(t) cos(pi*t);
        otherwise, f=@(t) 1+cos(pi*t);
    end
    assert(max(abs(X-arrayfun(@(v) integral(@(t) f(t).*exp(-1i*v*t),-1,1),w)))<1e-9);
end
for form={'T*trian(t,2*T)','T*rect(t,2*T)-T*trian(t,2*T)'}
    s=fourierFenetres(form{1}); assert(contains(s.result,'T'));
    s=fourierFenetres(form{1},{'T=3'}); [~,X]=fourierCourbes(s.terms,0,0);
    assert(X==9);
    [~,Y]=fourierCourbes(s.terms,0,w);
    if numel(s.terms)==1, f=@(t) 3-abs(t); else, f=@(t) abs(t); end
    expected=arrayfun(@(v) integral(@(t) f(t).*exp(-1i*v*t),-3,3,'Waypoints',0),w);
    assert(max(abs(Y-expected))<1e-9);
end
% Un triangle symbolique donne une formule, puis les valeurs numériques permettent le tracé.
eq.Value='T*trian(t,2*T)';
button.ButtonPushedFcn(button,[]);
assert(isempty(findall(fig,'Type','line')));
eq.Value='4*trian(t,8)'; button.ButtonPushedFcn(button,[]);
assert(numel(findall(fig,'Type','line'))==5);
axes=findall(fig,'Type','axes');
moduleAxes=axes(arrayfun(@(ax) strcmp(ax.Title.String,'Module'),axes));
magnitude=findall(moduleAxes,'Type','line');
assert(isscalar(magnitude) && abs(magnitude.YData(magnitude.XData==0)-16)<1e-12);
a=fourierFenetres('sin(3*t)*[u(t+2)-u(t-4)]'); assert(a.terms.center==1 && a.terms.width==6);
for form={'sinc(t)','sincpi(t)','5*sinc(3*t)'}
    c=fourierFenetres(form{1});
    [x,X]=fourierCourbes(c.terms,[0 1],[0 4]);
    if strcmp(form{1},'sinc(t)'), assert(norm(x-[1 sin(1)])<1e-12 && X(1)==pi);
    elseif strcmp(form{1},'sincpi(t)'), assert(norm(x-[1 0])<1e-12 && X(1)==1);
    else, assert(norm(x-[5 5*sin(3)/3])<1e-12 && abs(X(1)-5*pi/3)<1e-12); end
    assert(X(2)==0);
end
eq.Value='rect(t,-1)'; button.ButtonPushedFcn(button,[]);
assert(isempty(findall(fig,'Type','line')) && ~isempty(findall(fig,'Text','La largeur totale doit être strictement positive.')));
disp('Parcours Fourier directe validé.');
end

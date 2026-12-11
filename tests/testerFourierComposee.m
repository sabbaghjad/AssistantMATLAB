function testerFourierComposee
% Exercices de composition et variantes, moteur puis saisie structurée.
syms omega t0 t1 real
j=sym(1i); F=exp(-omega^2);
p=sym(pi);
cases={
    'diff(x(t-t1),t,3)', 'X(omega)=2/(5+1i*omega)', (j*omega)^3*exp(-j*omega*t1)*2/(5+j*omega)
    '(t-t0)*x(t-t0)', 'X(omega)=2/(5+1i*omega)', exp(-j*omega*t0)*2/(5+j*omega)^2
    't*x(t-t0)', 'X(omega)=2/(5+1i*omega)', exp(-j*omega*t0)*(2/(5+j*omega)^2+2*t0/(5+j*omega))
    '4/(5+1i*t)^2', '', -8*p*omega*exp(5*omega)*heaviside(-omega)
    'cos(t)*cos(10*t)', '', p/2*(dirac(omega-11)+dirac(omega+11)+dirac(omega-9)+dirac(omega+9))
    'diff(x(t-t1),t,3)', 'X(omega)=exp(-omega^2)', (j*omega)^3*exp(-j*omega*t1)*F
    '(t-t0)*x(t-t0)', 'X(omega)=exp(-omega^2)', j*diff(F,omega)*exp(-j*omega*t0)
    '(t-2)^2*x(t-2)', 'X(omega)=exp(-omega^2)', -diff(F,omega,2)*exp(-2*j*omega)
    'diff(x(2*t-4),t,4)', 'X(omega)=exp(-omega^2)', (j*omega)^4*exp(-2*j*omega)*subs(F,omega,omega/2)/2
    'x(t-2)*cos(3*t)', 'X(omega)=exp(-omega^2)', (subs(F,omega,omega-3)*exp(-2*j*(omega-3))+subs(F,omega,omega+3)*exp(-2*j*(omega+3)))/2
    'exp(1i*5*t)*x(t-1)', 'X(omega)=exp(-omega^2)', subs(F,omega,omega-5)*exp(-j*(omega-5))
    'x(t-2)@diff(x(t),t,2)', 'X(omega)=exp(-omega^2)', exp(-2*j*omega)*(j*omega)^2*F^2
    '2*x(t-1)-x(-t)', 'X(omega)=exp(-omega^2)', 2*exp(-j*omega)*F-subs(F,omega,-omega)
    'diff(exp(-2*t)*u(t),t,3)', '', (j*omega)^3/(2+j*omega)
    'cos(2*t)*sin(5*t)', '', p/(2*j)*(dirac(omega-7)-dirac(omega+7)+dirac(omega-3)-dirac(omega+3))
    'diff(x(t-2),t,2)', 'x(t)=exp(-2*t)*u(t)', (j*omega)^2*exp(-2*j*omega)/(2+j*omega)
    };
fields=champsSaisie('Fourier','Directe','');
fig=AssistantMATLAB; cleanup=onCleanup(@() delete(fig));
input=findall(fig,'Tag','equationSignal'); solve=findall(fig,'Tag','resoudre');
draw=findall(fig,'Tag','tracerGraphiques'); draw.Value=false;
reference=findall(fig,'Tag','saisie_reference');
assert(isscalar(reference),'Champ de référence Fourier absent.');
for k=1:size(cases,1)
    values=repmat({''},1,numel(fields));
    values{strcmp({fields.key},'reference')}=cases{k,2};
    raw=saisieStructuree('export',cases{k,1},fields,values);
    [~,actual,steps,~,~,shown]=fourierProprietes(raw,{});
    if ~isempty(findSymType(cases{k,3},'dirac'))
        [ok,c,h]=fourierRaiesSimples(simplify(actual-cases{k,3}),omega);
        assert(ok && all(isAlways(h==0,'Unknown','false')),cases{k,1});
    else
        assert(isAlways(simplify(actual-cases{k,3})==0,'Unknown','false'),cases{k,1});
    end
    assert(~isempty(steps)&&strcmp(shown,latexCalcul(simplify(actual))),cases{k,1});
    input.Value=cases{k,1}; reference.Value=cases{k,2};
    solve.ButtonPushedFcn(solve,[]);
    assert(any(endsWith(string({findall(fig,'Type','uilabel').Text}),'· Résultat')),cases{k,1});
end
fprintf('%d compositions Fourier vérifiées (moteur et interface).\n',size(cases,1));
end

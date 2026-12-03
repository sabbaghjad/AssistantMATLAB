function testerFourierProprietes
% Faire passer chaque expression par le champ de saisie et vérifier le spectre.
fig=AssistantMATLAB; cleanup=onCleanup(@() delete(fig));
box=findall(fig,'Type','uieditfield','Tag','equationSignal');
button=findall(fig,'Text','RESOUDRE');
syms omega real
w=[-2.1 -.3 0 1.2 4.7];
for variant=[false true]
    if variant
        a=3; C=7; h=1.4; b=1.5; d=3; scale=-3; offset=2;
        q={ '2*exp(3*t)*u(-t)', '3*exp(-3*abs(t))', ...
            '2*delta(t-1.4)+3*delta(t+1.4)', '2*delta(t-1.4)-3*delta(t+1.4)', ...
            '4*exp(-3*t)*cos(1.5*t)*u(t)'};
        weights=[2 3 2 3 4];
    else
        a=4; C=10; h=1.4; b=2; d=2; scale=2; offset=-3;
        q={'exp(a*t)*u(-t)','exp(-a*abs(t))','delta(t-t0)+delta(t+t0)', ...
            'delta(t-t0)-delta(t+t0)','exp(-a*t)*cos(w0*t)*u(t)'};
        weights=ones(1,5);
    end
    known={{'a=4'},{'a=4'},{'t0=1.4'},{'t0=1.4'},{'a=4','w0=2'}};
    if variant, known=repmat({{}},1,5); end
    references={weights(1)./(a-1i*w),weights(2)*2*a./(a^2+w.^2), ...
        weights(3)*exp(-1i*w*h)+weights(4)*exp(1i*w*h), ...
        weights(3)*exp(-1i*w*h)-weights(4)*exp(1i*w*h), ...
        weights(5)/2*(1./(a+1i*(w-b))+1./(a+1i*(w+b)))};
    pair=sprintf('; X(omega)=%g/(%g+1i*omega)',C,a);
    ops={'t*x(t)',sprintf('exp(-%g*t)*x(t)',b),sprintf('x(t)*cos(%g*t)',b), ...
        sprintf('diff(x(t),t,%d)',d),sprintf('x(%g*t%+g)',scale,offset),'x(t)^2','conv(x(t),x(t))'};
    q=[q strcat(ops,pair)];
    known=[known repmat({{}},1,7)];
    F=@(v) C./(a+1i*v);
    references=[references,{C./(a+1i*w).^2,C./(a+b+1i*w), ...
        (F(w-b)+F(w+b))/2,(1i*w).^d.*F(w),exp(1i*w*offset/scale).*F(w/scale)/abs(scale), ...
        C^2./(2*a+1i*w),F(w).^2}];
    for k=1:numel(q)
        box.Value=q{k}; button.ButtonPushedFcn(button,[]);
        if ~any(endsWith(string({findall(fig,'Type','uilabel').Text}),'· Résultat'))
            disp({findall(fig,'Type','uilabel').Text}'); error('Interface : %s',q{k});
        end
        [~,X,~,~,~,spectrumLatex]=fourierProprietes(q{k},known{k});
        assert(strcmp(spectrumLatex,latexCalcul(simplify(X))),q{k});
        values=double(subs(X,omega,w));
        assert(max(abs(values-references{k}))<1e-9,q{k});
        if variant || k>5
            assert(numel(findall(fig,'Type','line'))>=4,q{k});
        end
    end
end
[~,X,~,~,~,spectrumLatex]=fourierProprietes('diff(x(t),t,2); X(omega)=0',{});
assert(isequal(X,sym(0)) && strcmp(spectrumLatex,'0'));
toggle=findall(fig,'Text','Replier la saisie');
tabs=findall(fig,'Type','uitabgroup');
resultPanel=tabs.Parent.Parent;
assert(resultPanel.Layout.Column==2);
toggle.ButtonPushedFcn(toggle,[]);
assert(isequal(resultPanel.Layout.Column,[1 2]));
toggle.ButtonPushedFcn(toggle,[]);
assert(resultPanel.Layout.Column==2);
disp('12 questions et 12 variantes vérifiées dans MATLAB.');
end

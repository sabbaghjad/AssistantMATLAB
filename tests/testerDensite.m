function testerDensite
fig=AssistantMATLAB; cleanup=onCleanup(@() delete(fig));
op=findall(fig,'Type','uidropdown','Value','Directe');
op.Value='Énergie'; op.ValueChangedFcn(op,[]);
method=findall(fig,'Type','uidropdown','Tag','zInterpretation');
method.Value='densite';
box=findall(fig,'Tag','equationSignal'); run=findall(fig,'Tag','resoudre');
assert(strcmp(box.Value,'A*exp(-a*t)*(u(t)-u(t-1))'));
answerTab=findall(fig,'Type','uitab','Title','Réponse');
prefix='P_D(\omega)=X(\omega)X(-\omega)=';
expectedAnswer=containers.Map( ...
    {'A*(u(t)-u(t-1))','A*exp(-a*t)*(u(t)-u(t-1))'}, ...
    {[prefix '\frac{A^2\left(1-e^{j\omega}\right)\left(1-e^{-j\omega}\right)}{\omega^2}'], ...
     [prefix '\frac{A^2\left(1-e^{-a+j\omega}\right)\left(1-e^{-a-j\omega}\right)}{a^2+\omega^2}']});
for q={'A*(u(t)-u(t-1))','A*exp(-a*t)*(u(t)-u(t-1))','3*[u(t+1)-u(t-2)]','3*exp(-2*t)*(u(t+1)-u(t-2))'}
    box.Value=q{1}; run.ButtonPushedFcn(run,[]);
    assert(~isempty(findall(fig,'Text','Étape 3 · Densité spectrale d’énergie')),q{1});
    if isKey(expectedAnswer,q{1})
        answer=findall(answerTab,'Tag','resultatMathematique');
        assert(strcmp(answer.Interpreter,'latex') && strcmp(answer.Text,['$' expectedAnswer(q{1}) '$']),q{1});
    end
    [~,curve]=densiteSpectrale(q{1},{'A=3','a=2'});
    if contains(q{1},'t+1'), L=-1; R=2; else, L=0; R=1; end
    a=2*contains(q{1},'exp');
    for k=[645 801 954]
        expected=abs(integral(@(t) 3*exp(-(a+1i*curve(1,k))*t),L,R))^2;
        assert(abs(curve(2,k)-expected)<1e-8);
    end
end
disp('Densité spectrale : quatre cas validés.');
end

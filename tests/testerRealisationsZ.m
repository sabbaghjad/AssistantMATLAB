function testerRealisationsZ
names={'Directe I','Directe II','Cascade','Parallèle'};
q=sym('q'); z=sym('z');
inputs={'1/(1-0.49*z^-2)', '(1+z^-3)/(1-0.512*z^-3)', ...
    '(0.5-2*z^-1+0.8*z^-2)/(1-1.3*z^-1+0.4*z^-2)', '(0.25+z^-4)/(1+0.25*z^-4)'};
expected=[1/(1-49*q^2/100), (1+q^3)/(1-64*q^3/125), ...
    (sym(1)/2-2*q+4*q^2/5)/(1-13*q/10+2*q^2/5), ...
    (sym(1)/4+q^4)/(1+q^4/4)];
fig=AssistantMATLAB;
cleanup=onCleanup(@()delete(fig));
mode=findall(fig,'Type','uidropdown','Value','Fourier');
op=findall(fig,'Type','uidropdown','Value','Directe');
mode.Value='Z'; mode.ValueChangedFcn(mode,[]);
op.Value='Réalisation de filtre'; op.ValueChangedFcn(op,[]);
entry=findall(fig,'Tag','equationSignal');
assert(strcmp(entry.Value,'H(z)=1/(1-0.49*z^-2)'));
run=findall(fig,'Tag','resoudre');
for k=1:numel(inputs)
    entry.Value=['H(z)=' inputs{k}];
    for j=1:numel(names)
        box=findall(fig,'Type','uicheckbox','Text',names{j});
        assert(strcmp(box.Parent.Visible,'on'));
        box.Value=true;
    end
    run.ButtonPushedFcn(run,[]);
    blocks=findall(fig,'Type','uitab','Title','Schémas en blocs');
    assert(isscalar(blocks));
    [H,forms,formula]=realisationFiltreZ(entry.Value,names);
    assert(contains(formula,'z^{-') && isempty(regexp(formula,'\<q\>','once')));
    assert(isAlways(simplify(subs(H,z,1/q)-expected(k))==0));
    [b,a]=numden(expected(k));
    x=[1 zeros(1,39)];
    y=filter(fliplr(sym2poly(b)),fliplr(sym2poly(a)),x);
    for j=1:numel(forms)
        form=forms(j);
        displayed=[{form.formule} form.detail];
        assert(all(cellfun(@(s) isempty(regexp(s,'\<q\>','once')),displayed)));
        tab=findall(blocks,'Type','uitab','Title',form.nom);
        assert(isscalar(tab));
        ax=findall(tab,'Type','axes');
        assert(isscalar(ax) && isequal(ax.DataAspectRatio,[1 1 1]));
        assert(numel(findall(ax,'Type','text','String','$z^{-1}$'))== ...
            sum(arrayfun(@(s) max(numel(s.a),numel(s.b))-1,form.sections)) + ...
            strcmp(form.nom,'Directe I')*min(numel(form.sections(1).a)-1,numel(form.sections(1).b)-1));
        assert(~isempty(findall(ax,'Type','patch')));
        sectionTf=arrayfun(@(s)s.B/s.A,form.sections);
        if strcmp(form.nom,'Parallèle')
            rebuilt=sum(sectionTf); signal=zeros(size(x));
        else
            rebuilt=prod(sectionTf); signal=x;
        end
        assert(isAlways(simplifyFraction(rebuilt-expected(k))==0),form.nom);
        for section=form.sections
            assert(isAlways(section.a(1)==1));
            if strcmp(form.nom,'Parallèle')
                signal=signal+filter(double(section.b),double(section.a),x);
            else
                signal=filter(double(section.b),double(section.a),signal);
            end
        end
        assert(max(abs(signal-y))<1e-10,form.nom);
    end
    fprintf('5.15 %c : quatre réalisations équivalentes, schémas générés.\n','a'+k-1);
end
for j=[1 3 4]
    box=findall(fig,'Type','uicheckbox','Text',names{j}); box.Value=false;
end
run.ButtonPushedFcn(run,[]);
blocks=findall(fig,'Type','uitab','Title','Schémas en blocs');
tabs=findall(findall(blocks,'Type','uitabgroup'),'Type','uitab');
assert(isscalar(tabs) && strcmp(tabs.Title,'Directe II'));
drawnow;
end

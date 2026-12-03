function verifierRenduPhase3(reference,candidate,destination)
original=pwd;
cleanup=onCleanup(@() cd(original));
A=capturer(reference);
B=capturer(candidate);
nom=fieldnames(A);
same=cellfun(@(key) isequaln(A.(key),B.(key)),nom);
writetable(table(nom,same,'VariableNames',{'Cas','Identique'}),destination);
disp(table(nom,same))
for index=find(~same).'
    key=nom{index};
    parts={'réponse','interprétation','démarche','données graphiques'};
    diff=~cellfun(@isequaln,A.(key),B.(key));
    fprintf('%s : %s\n',key,strjoin(parts(diff),', '));
end
assert(all(same), 'Une capture diffère de la référence.');
end

function result=capturer(root)
cd(root);
addpath(fullfile(root,'src'),fullfile(root,'tests'));
cleanup=onCleanup(@() rmpath(fullfile(root,'src'),fullfile(root,'tests')));
clear AssistantMATLAB Version2
fig=AssistantMATLAB;
figureCleanup=onCleanup(@() delete(fig));
mode=findall(fig,'Type','uidropdown','Value','Fourier');
op=findall(fig,'Type','uidropdown','Value','Directe');
input=findall(fig,'Tag','equationSignal');
solve=findall(fig,'Tag','resoudre');
if isempty(solve), solve=findall(fig,'Text','RESOUDRE'); end
draw=findall(fig,'Tag','tracerGraphiques');
if isempty(draw), draw=findall(fig,'Type','uicheckbox','Text','Tracer un graphique quand c''est possible'); end
cases={
    'fenetres','Fourier','Directe','-rect(t+3.5,3)+trian(t-1,4)',true
    'fenetres_trace','Fourier','Directe','T*trian(t,2*T)',true
    'inverse_fourier','Fourier','Inverse','0.5/(sqrt(2)+1i*w)+3/(2+1i*w)^2',true
    'inverse_fourier_sans_trace','Fourier','Inverse','0.5/(sqrt(2)+1i*w)+3/(2+1i*w)^2',false
    'proprietes','Fourier','Directe','sqrt(2)*exp(-t)*u(t)',true
    'echantillonnage','Fourier','Échantillonnage','4*cos(20*t)+2*sin(40*t); omegae=100',true
    'comparaison','Fourier','Comparer les spectres','X(w)=sin(w); Y(w)=cos(w); Z(w)=exp(-w^2)',true
    'inverse_laplace','Laplace','Inverse','3*s/(s^2-s-2)',true
    'reponse_laplace','Laplace','Réponse à une entrée','H(s)=(s+2)/(s^2+2*s-3); x(t)=delta(t)+exp(-2*t)*u(t); stable',true
    'inverse_z','Z','Inverse','1/((1-q/2)*(1-2*q))',true
};
for k=1:size(cases,1)
    [key,domain,opName,value,trace]=deal(cases{k,:});
    if ~strcmp(domain,mode.Value), mode.Value=domain; mode.ValueChangedFcn(mode,[]); end
    op.Value=opName; op.ValueChangedFcn(op,[]);
    input.Value=value; draw.Value=trace;
    solve.ButtonPushedFcn(solve,[]);
    rows=findall(findall(fig,'Type','uitab','Title','Démarche'),'Type','uilabel');
    [~,order]=sort(arrayfun(@(label) label.Layout.Row,rows));
    assert(~any(contains(string({rows.Text}),'Resolution impossible')),key);
    rows=arrayfun(@(label) {label.Text,label.Interpreter},rows(order),'UniformOutput',false);
    answer=findall(fig,'Tag','resultatMathematique');
    if isempty(answer)
        answer=findall(findall(fig,'Type','uitab','Title','Réponse'),'Type','uilabel');
    end
    charts=findall(fig,'Type','axes');
    plotted=cell(0,5);
    for ax=charts.'
        traces={findall(ax,'Type','line'), findall(ax,'Type','stem'), findall(ax,'Type','patch')};
        if all(cellfun(@isempty,traces)), continue; end
        tab=ancestor(ax,'uitab');
        values=cellfun(@(grp) arrayfun(@(h) {h.Type,h.XData,h.YData},grp,'UniformOutput',false),traces,'UniformOutput',false);
        keyAxis=[tab.Title '_' num2str(ax.Layout.Row) '_' num2str(ax.Layout.Column)];
        plotted(end+1,:)={keyAxis,ax.Title.String,ax.XLabel.String,ax.YLabel.String,values}; %#ok<AGROW>
    end
    result.(key)={answer.Text,answer.Interpreter,rows,sortrows(plotted,1)};
end
end

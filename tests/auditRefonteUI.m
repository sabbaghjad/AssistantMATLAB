function auditRefonteUI(destination,captures)
% Lancer dans une session MATLAB neuve à la racine de chaque version.
if nargin<2, captures=true; end
if ~isfolder(destination), mkdir(destination); end
t=tic; fig=AssistantMATLAB; drawnow; cold=toc(t);
delete(fig); drawnow;
warm=zeros(5,1);
for k=1:numel(warm)
    t=tic; fig=AssistantMATLAB; drawnow; warm(k)=toc(t);
    if k<numel(warm), delete(fig); drawnow; end
end
cleanup=onCleanup(@() delete(fig));
fig.Position=[40 40 1180 720];
tabs=findall(fig,'Type','uitabgroup');
mode=findall(fig,'Type','uidropdown','Value','Fourier');
op=findall(fig,'Type','uidropdown','Value','Directe');
input=findall(fig,'Tag','equationSignal');
solve=findall(fig,'Tag','resoudre');
if isempty(solve), solve=findall(fig,'Text','RESOUDRE'); end
draw=findall(fig,'Tag','tracerGraphiques');
if isempty(draw), draw=findall(fig,'Type','uicheckbox','Text','Tracer un graphique quand c''est possible'); end
selected=@(title) findall(tabs,'Type','uitab','Title',title);
snap('accueil');
names={'Ouverture froide','Ouverture chaude'};
values={cold,warm};
cases={
    'Fourier directe','Fourier','Directe','exp(-2*t)*u(t)',false
    'Fourier avec tracé','Fourier','Directe','-rect(t+3.5,3)+trian(t-1,4)',true
    'Laplace inverse','Laplace','Inverse','3*s/(s^2-s-2)',true
    'Z inverse','Z','Inverse','1/((1-q/2)*(1-2*q))',true
    };
for k=1:size(cases,1)
    [name,domain,operation,expression,trace]=deal(cases{k,:});
    mode.Value=domain; mode.ValueChangedFcn(mode,[]);
    op.Value=operation; op.ValueChangedFcn(op,[]);
    input.Value=expression; draw.Value=trace;
    solve.ButtonPushedFcn(solve,[]); drawnow;
    stepTab=selected('Démarche');
    assert(isempty(findall(stepTab,'Text','Resolution impossible avec les donnees actuelles')),name);
    elapsed=zeros(7,1);
    for j=1:numel(elapsed)
        t=tic; solve.ButtonPushedFcn(solve,[]); drawnow; elapsed(j)=toc(t);
    end
    names{end+1}=name; values{end+1}=elapsed; %#ok<AGROW>
    if captures && k==2
        tabs.SelectedTab=selected('Réponse'); snap('fourier-reponse');
        tabs.SelectedTab=selected('Spectre de Fourier'); snap('fourier-spectre');
    elseif captures && k==3
        tabs.SelectedTab=stepTab; snap('laplace-demarche');
    elseif captures && k==4
        tabs.SelectedTab=selected('Pôles-zéros et ROC'); snap('z-carte');
    end
end
% Navigation seule : aucune résolution, mêmes transitions dans les deux versions.
nav=zeros(7,1);
for j=1:numel(nav)
    t=tic;
    mode.Value='Fourier'; mode.ValueChangedFcn(mode,[]);
    op.Value='Directe'; op.ValueChangedFcn(op,[]); drawnow;
    mode.Value='Z'; mode.ValueChangedFcn(mode,[]);
    op.Value='Inverse'; op.ValueChangedFcn(op,[]); drawnow;
    nav(j)=toc(t)/2;
end
names{end+1}='Navigation moyenne par transition'; values{end+1}=nav;
T=table(string(names(:)),cellfun(@median,values(:)), ...
    cellfun(@(v) string(mat2str(v.',7)),values(:)), ...
    'VariableNames',{'Scenario','Secondes','Echantillons'});
disp(T(:,1:2));
writetable(T,fullfile(destination,'mesures.csv'));
if ~captures, return; end
fig.Position=[40 40 900 590];
tabs.SelectedTab=selected('Réponse'); snap('compact-reponse');
toggle=findall(fig,'Tag','toggleSaisie');
if isempty(toggle), toggle=findall(fig,'Text','Replier la saisie'); end
toggle.ButtonPushedFcn(toggle,[]);
snap('compact-replie');
toggle.ButtonPushedFcn(toggle,[]);
input.Value='invalide(';
solve.ButtonPushedFcn(solve,[]);
assert(~isempty(findall(selected('Démarche'),'Text','Resolution impossible avec les donnees actuelles')));
snap('erreur');

    function snap(name)
        if captures
            drawnow; pause(0.2); drawnow; % Laisser l’interface terminer le dessin de capture.
            exportapp(fig,fullfile(destination,[name '.png']));
        end
    end
end

function auditPerformances(destination,ouvrirProfiler)
% Exécuter dans une session R2026a neuve pour chaque version.
% addpath('tests'); auditPerformances('output/avant',true)
if nargin<2, ouvrirProfiler=false; end
if ~isfolder(destination), mkdir(destination); end
fprintf('%s | %s | %s\n',version,computer,getenv('PROCESSOR_IDENTIFIER'));
measurements=cell(0,4);
t=tic; fig=AssistantMATLAB; drawnow;
record('ouverture_froide','tic/toc',toc(t));
delete(fig);
samples=zeros(1,5);
for k=1:numel(samples)
    t=tic; fig=AssistantMATLAB; drawnow; samples(k)=toc(t); delete(fig);
end
record('ouverture_chaude','tic/toc',samples);
profile clear
profile on
fig=AssistantMATLAB; drawnow;
profile off
cleanup=onCleanup(@() delete(fig));
exportProfile('ouverture');
mode=findall(fig,'Type','uidropdown','Value','Fourier');
op=findall(fig,'Type','uidropdown','Value','Directe');
input=findall(fig,'Tag','equationSignal');
button=findall(fig,'Text','RESOUDRE');
draw=findall(fig,'Type','uicheckbox','Text','Tracer un graphique quand c''est possible');
cases={
    'fourier_fenetres','Fourier','Directe','-rect(t+3.5,3)+trian(t-1,4)',true
    'fourier_inverse','Fourier','Inverse','0.5/(sqrt(2)+1i*w)+3/(2+1i*w)^2',true
    'fourier_inverse_sans_trace','Fourier','Inverse','0.5/(sqrt(2)+1i*w)+3/(2+1i*w)^2',false
    'fourier_proprietes','Fourier','Directe','sqrt(2)*exp(-t)*u(t)',true
    'fourier_comparaison','Fourier','Comparer les spectres','X(w)=sin(w); Y(w)=cos(w); Z(w)=exp(-w^2)',true
    'fourier_echantillonnage','Fourier','Échantillonnage','4*cos(20*t)+2*sin(40*t); omegae=100',true
    'laplace_directe','Laplace','Directe','(exp(-t)*u(t))@(exp(-2*t)*u(t))',true
    'laplace_inverse','Laplace','Inverse','3*s/(s^2-s-2)',true
    'laplace_entree','Laplace','Réponse à une entrée','H(s)=(s+2)/(s^2+2*s-3); x(t)=delta(t)+exp(-2*t)*u(t); stable',true
    'laplace_equation','Laplace','Équation différentielle',"y''(t)+3*y'(t)+2*y(t)=1; y(0)=1; y'(0)=1",true
    'z_directe','Z','Directe','3*2^n; support=n<=-1',true
    'z_inverse','Z','Inverse','1/((1-q/2)*(1-2*q))',true
    'z_equation','Z','Équation aux différences','y[n]+6*y[n-1]+8*y[n-2]=8*delta[n]; y[-1]=5; y[-2]=2',true
    'z_filtre','Z','Réalisation de filtre','H(z)=1/(1-0.49*q^2)',true
    };
for k=1:size(cases,1)
    [name,domain,operation,expression,trace]=deal(cases{k,:});
    if ~strcmp(mode.Value,domain)
        mode.Value=domain; mode.ValueChangedFcn(mode,[]);
    end
    op.Value=operation; op.ValueChangedFcn(op,[]);
    input.Value=char(expression); draw.Value=trace;
    t=tic; solveAndRender(); first=toc(t);
    if k==1, record('premier_calcul_fourier','tic/toc',first); end
    labels=findall(fig,'Type','uilabel');
    assert(~any(arrayfun(@(l) any(contains(string(l.Text),'Resolution impossible')),labels)), ...
        'Échec du scénario %s.',name);
    for rep=1:numel(samples)
        t=tic; solveAndRender(); samples(rep)=toc(t);
    end
    record(name,'tic/toc',samples);
    profile clear
    profile on
    solveAndRender();
    profile off
    exportProfile(name);
end
profile clear
profile on
changeMode();
profile off
exportProfile('changement_mode');
for k=1:numel(samples)
    t=tic; changeMode(); samples(k)=toc(t);
end
record('aller_retour_fourier_z','tic/toc',samples);

record('fourierFenetres','timeit',timeit(@() fourierFenetres(cases{1,4})));
record('fourierInverse_sans_trace','timeit',timeit(@() fourierInverse(cases{2,4},{})));
record('fourierInverse_avec_trace','timeit',timeit(@() fourierInverse(cases{2,4},{},true),3));
record('transformeeLaplace_inverse','timeit',timeit(@() transformeeLaplace(cases{8,4},'Inverse')));
record('transformeeZ_inverse','timeit',timeit(@() transformeeZ(cases{12,4},'Inverse')));

measurements=cell2table(measurements,'VariableNames',{'Scenario','Methode','Secondes','Echantillons'});
writetable(measurements,fullfile(destination,'mesures.csv'));
if ouvrirProfiler
    try
        profile viewer
        drawnow;
        disp('Profile Viewer ouvert.');
    catch err
        fprintf('Profile Viewer : %s\n',err.message);
    end
end
    function record(label,method,times)
        fprintf('%s [%s] %.6f s | %s\n',label,method,median(times),mat2str(times,5));
        measurements(end+1,:)={label,method,median(times),mat2str(times,9)};
    end
    function solveAndRender()
        button.ButtonPushedFcn(button,[]);
        drawnow;
    end
    function changeMode()
        mode.Value='Z'; mode.ValueChangedFcn(mode,[]); drawnow;
        mode.Value='Fourier'; mode.ValueChangedFcn(mode,[]); drawnow;
    end
    function exportProfile(label)
        p=profile('info');
        save(fullfile(destination,[label '.mat']),'p');
        F=p.FunctionTable;
        [~,order]=sort([F.TotalTime],'descend');
        fid=fopen(fullfile(destination,[label '.tsv']),'w','n','UTF-8');
        fileCleanup=onCleanup(@() fclose(fid));
        for index=order
            fprintf(fid,'%.6f\t%d\t%s\n',F(index).TotalTime,F(index).NumCalls,F(index).FunctionName);
        end
    end
end

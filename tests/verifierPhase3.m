function verifierPhase3(reference,candidat,destination)
% Comparaison différentielle des sorties Z de deux répertoires autonomes.
if ~isfolder(destination), mkdir(destination); end
cas={
    'simples','1/((1-q/2)*(1-2*q))'
    'multiple','1/(1-q/2)^3'
    'complexes','1/(1+q^2/4)'
    'annulation','(1-q/2)/((1-q/2)*(1-2*q))'
    'proches','1/((1-999999*q/1000000)*(1-1000001*q/1000000))'
    'frontiere_double','1/((1-(1-2^(-30))*q)*(1-(1+2^(-30))*q))'
    'unite','1/(1-q)'
    'parametre','1/(1-a*q); condition=a>0'
    'irrationnel','sqrt(2)/(1-q/2)'
    'avance','z+2+1/(1-q/2)'
    };
[A,avant]=capturer(reference,cas);
[B,apres]=capturer(candidat,cas);
erreur=zeros(size(cas,1),1);
for k=1:size(cas,1)
    assert(isequaln(A(k).texte,B(k).texte),'Présentation ou RdC différente : %s',cas{k,1});
    for j=1:numel(A(k).valeurs)
        a=A(k).valeurs{j}; b=B(k).valeurs{j};
        assert(isequal(size(a),size(b)) && all(isfinite([a b])),'Échantillons invalides');
        delta=abs(a-b)./max(1,abs(a));
        erreur(k)=max([erreur(k),delta]);
        assert(all(delta<=2e-13),'Erreur de tracé : %s',cas{k,1});
    end
end
T=table(string(cas(:,1)),erreur,'VariableNames',{'Cas','ErreurMaxNormalisee'});
disp(T); writetable(T,fullfile(destination,'equivalence-z.csv'));
T=table(avant,apres,'VariableNames',{'TraceAvantSecondes','TraceApresSecondes'});
disp(T); writetable(T,fullfile(destination,'trace-z.csv'));
end

function [result,temps]=capturer(root,cas)
old=path; cleanup=onCleanup(@() path(old));
addpath(fullfile(root,'src'),'-begin');
clear transformeeZ inverseZ latexCalcul
assert(strcmpi(which('inverseZ'),fullfile(root,'src','inverseZ.m')));
for k=1:size(cas,1)
    S=transformeeZ(cas{k,2},'Inverse');
    if strcmp(cas{k,1},'frontiere_double')
        delta=sym(2)^(-30);
        assert(numel(S.branches)==3 && isequal(S.branches(2).limits,[1-delta 1+delta]));
        assert(nnz(contains(string(S.answers),'\mathrm{Stable}'))==1);
    end
    result(k).texte={S.X,S.answers,S.rows,S.copies,S.poles,S.zeros,rmfield(S.branches,'sample')}; %#ok<AGROW>
    result(k).valeurs={};
    if strcmp(cas{k,1},'parametre'), continue; end
    for j=1:numel(S.branches)
        result(k).valeurs{j}=S.branches(j).sample(-55:55);
    end
    if k==1
        f=S.branches(end).sample;
        temps=timeit(@() f(-20:35),1);
    end
end
end

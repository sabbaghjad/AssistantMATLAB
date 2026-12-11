function testerSchemasBlocs
% Cas ciblés dérivés des schémas des TP5 et TP6.
syms s z k G1 G2 G3 G4 H1 H2 D E F G C J
S=cas('laplace',{'input','sum','transfer','integrator','transfer','output'}, ...
    {'X','Σ','1/(s+1)','1/s','1/(s+2)','Y'}, ...
    [1 2;5 2;2 3;3 4;4 5;4 6]);
R=resoudreSchemaBlocs(S,{'transfert','unitaire'});
verifier(R,(s+2)/(s*(s+1)*(s+2)-1));
assert(strcmp(R.plots.sign,'-') && strcmp(R.plots.outside,latexCalcul(s+2)));
assert(~isempty(R.trace.steps) && ~isempty(R.trace.unit));
assert(numel(R.trace.steps)==1 && contains(R.trace.steps(1).title,'règle 3'));
R0=resoudreSchemaBlocs(S,{'unitaire'},'',false);
verifier(R0,R.H);
assert(isempty(R0.trace));
verifierCurseur(S,R.trace);

S=cas('laplace',{'input','sum','transfer','junction','gain','output'}, ...
    {'X','Σ','1/(s+1)','','-2','Y'},[1 2;5 2;2 3;3 4;4 5;4 6]);
R=resoudreSchemaBlocs(S,{'reduction'});
verifier(R,1/(s+3));
assert(numel(R.trace.steps)==1 && contains(R.trace.steps(1).rule,'1+GH'));
verifierCurseur(S,R.trace);
S=cas('laplace',{'input','gain','transfer','output'}, ...
    {'X','2','1/(s+1)','Y'},[1 2;2 3;3 4]);
R=resoudreSchemaBlocs(S,{'reduction'});
verifier(R,2/(s+1));
assert(numel(R.trace.steps)==1 && contains(R.trace.steps(1).title,'règle 1'));

S=cas('laplace',{'input','sum','gain','sum','gain','gain','gain','output'}, ...
    {'X','Σ','D','Σ','E','F','G','Y'},[1 2;7 2;2 3;3 4;6 4;4 5;5 6;5 7;5 8]);
verifier(resoudreSchemaBlocs(S,{'reduction'}),D*E/(1-E*(F+D*G)));

S=cas('laplace',{'input','sum','sum','gain','gain','gain','gain','sum','gain','gain','output'}, ...
    {'X','Σ','Σ','G1','G4','G2','G3','Σ','H1','-H2','Y'}, ...
    [1 2;10 2;2 3;9 3;3 4;4 5;5 6;5 7;6 8;7 8;5 9;8 10;8 11]);
forward=G1*G4*(G2+G3)/(1-G1*G4*H1);
verifier(resoudreSchemaBlocs(S,{'reduction'}),forward/(1+forward*H2));

S=cas('laplace',{'input','sum','gain','sum','gain','gain','gain','gain','gain','output'}, ...
    {'X','Σ','C','Σ','D','E','F','G','J','Y'}, ...
    [1 2;8 2;9 2;2 3;3 4;7 4;4 5;5 6;6 7;6 8;6 9;6 10]);
forward=C*D*E/(1-D*E*F);
verifier(resoudreSchemaBlocs(S,{'reduction'}),forward/(1-forward*(G+J)));

S=cas('laplace',{'input','sum','transfer','gain','sum','transfer','gain','sum','output'}, ...
    {'X','Σ','2/s','-4','Σ','1/s','-2','Σ','Y'},[1 2;4 2;2 3;3 4;1 5;7 5;5 6;6 7;3 8;6 8;8 9]);
R=resoudreSchemaBlocs(S,{'equation','reduction'});
verifier(R,(3*s+12)/(s^2+10*s+16));
assert(numel(R.answers)==2 && all(cellfun(@(term)contains(R.answers{2},term),{'=','10','16','12'})));
details=cellfun(@(row)string(row{2}),R.rows);
assert(nnz(contains(details,'Fermer la boucle'))==2 && any(contains(details,'en parallèle')));
assert(numel(R.trace.steps)==3 && contains(R.trace.steps(3).title,'règle 2'));
assert(any(contains(details,'\frac{Y(s)}{X(s)}')));

S=cas('laplace',{'input','sum','gain','sum','transfer','transfer','gain','transfer','output'}, ...
    {'X','Σ','k','Σ','1/(s+3)','1/(s+2)','k','-2*(s+2)/k','Y'}, ...
    [1 2;8 2;2 3;3 4;7 4;4 5;5 6;5 7;6 8;6 9]);
R=resoudreSchemaBlocs(S,{'stabilite'},'k');
verifier(R,k/((s+2)*(s+5-k)));
assert(any(arrayfun(@(c)isequal(c,k),R.conditions)));
texts=cellfun(@(row)string(row{2}),R.rows);
assert(~any(contains(texts,["Équations des signaux","\boxed","\varnothing","\mathbb"])));
assert(strcmp(R.rows{1}{1},'title'));
q=find(texts=="Causal stable",1);
assert(~isempty(q),strjoin(texts,newline));
assert(contains(texts(q+1),',0)') && contains(texts(q+1),'(0,5)'),texts(q+1));
r=find(texts=="Causal instable",1);
causal=texts(q+2:r-1);
assert(any(contains(causal,'\mathrm{Re}(s)>-2')));
assert(any(contains(causal,'\mathrm{Re}(s)>k-5')));
q=find(texts=="Bilatéral stable",1);
assert(contains(erase(texts(q+1)," "),'(5,\infty)'),texts(q+1));
examples=R.stability.examples;
assert(~any(strcmp({examples.label},'Anticausal stable')));
causal=examples(strcmp({examples.label},'Causal stable'));
assert(double(causal.bounds(1))<0 && isinf(double(causal.bounds(2))));
bilateral=examples(strcmp({examples.label},'Bilatéral stable'));
assert(all(sign(double(bilateral.bounds))==[-1 1]));

S=cas('z',{'input','sum','delay','delay','gain','gain','sum','output'}, ...
    {'X','Σ','z^(-1)','z^(-1)','0.5','0.25','Σ','Y'}, ...
    [1 2;7 2;2 3;3 4;3 5;4 6;5 7;6 7;2 8]);
R=resoudreSchemaBlocs(S,{'transfert','reduction'});
verifier(R,1/(1-z^(-1)/2-z^(-2)/4));
assert(contains(R.answers{1},'z^{-2}') && contains(R.copy,'z^(-1)'));
verifierCurseur(S,R.trace);

S=cas('laplace',{'input','sum','output'},{'X','Σ','Y'},[1 2;2 2;2 3]);
try
    resoudreSchemaBlocs(S,{'transfert'});
    error('Le solveur a accepté une boucle singulière.');
catch err
    assert(contains(err.message,'système est singulier'),err.message);
end
fprintf('Schémas TP5 et TP6 : 9 cas, boutons du curseur et boucle singulière vérifiés.\n');
end

function verifierCurseur(schema,trace)
f=uifigure('Visible','off');
cleanup=onCleanup(@() delete(f));
tabs=uitabgroup(f);
panel=uitab(tabs);
parcourirReductionSchema(panel,schema,trace);
slider=findall(f,'Tag','curseurReductionSchema');
heading=findall(f,'Tag','etapeReductionTitre');
prev=findall(f,'Tag','reductionPrecedent');
next=findall(f,'Tag','reductionSuivant');
assert(contains(heading.Text,'Schéma d’origine'));
feval(next.ButtonPushedFcn,next,[]);
assert(slider.Value==2 && contains(heading.Text,'Avant'));
feval(prev.ButtonPushedFcn,prev,[]);
assert(slider.Value==1 && contains(heading.Text,'Schéma d’origine'));
for j=2:slider.Limits(2)
    slider.Value=j;
    feval(slider.ValueChangedFcn,slider,[]);
    if j==2
        assert(contains(heading.Text,'Avant'));
        paths=findall(f,'Type','line');
        assert(any(arrayfun(@(line)line.Color(1)>.6 && line.Color(2)<.2,paths)));
    end
end
if ~isempty(trace.unit)
    assert(contains(heading.Text,'Retour unitaire'));
    slider.Value=slider.Limits(2)-1;
    feval(slider.ValueChangedFcn,slider,[]);
end
assert(contains(heading.Text,'Schéma réduit'));
feval(prev.ButtonPushedFcn,prev,[]);
assert(contains(heading.Text,'Après'));
feval(next.ButtonPushedFcn,next,[]);
assert(contains(heading.Text,'Schéma réduit'));
end

function verifier(R,expected)
assert(isAlways(simplifyFraction(R.H-expected)==0),char(R.H));
end

function out=cas(domain,types,values,pairs)
ports=struct('id',{},'direction',{},'index',{},'sign',{});
nodes=repmat(struct('id','','type','','expression','','ports',ports),1,numel(types));
links=repmat(struct('source','','target','','sourcePort','','targetPort',''),1,size(pairs,1));
for i=1:numel(types)
    nodes(i).id=num2str(i); nodes(i).type=types{i}; nodes(i).expression=values{i};
    targets=find(pairs(:,2)==i);
    for j=1:numel(targets)
        id=sprintf('%d-in-%d',i,j);
        nodes(i).ports(end+1)=struct('id',id,'direction','in','index',j-1,'sign',1);
        links(targets(j)).target=nodes(i).id;
        links(targets(j)).targetPort=id;
    end
    if ~strcmp(types{i},'output')
        id=sprintf('%d-out',i);
        nodes(i).ports(end+1)=struct('id',id,'direction','out','index',0,'sign',0);
        for j=find(pairs(:,1)==i).'
            links(j).source=nodes(i).id;
            links(j).sourcePort=id;
        end
    end
end
out=struct('domain',domain,'nodes',nodes,'links',links);
end

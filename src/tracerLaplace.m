function tracerLaplace(timeAxes,mapAxes,S,index,component,updateMap)
if nargin<6, updateMap=true; end
B=S.branches(index);
if ~isfield(S,'timeRequested') || S.timeRequested
    cla(timeAxes,'reset');
    styleAxes(timeAxes);
    tracerSignal(timeAxes,B.expression,S.range,S.timeName,component);
end
if isfield(S,'mapRequested'), updateMap=updateMap && S.mapRequested; end
if ~updateMap, return; end
cla(mapAxes,'reset'); styleAxes(mapAxes);
tracerCarteLaplace(mapAxes,S.roots,B.bounds);
end

function tracerSignal(ax,x,range,name,component)
if isempty(x)
    title(ax,'Analyse à partir du plan s');
    return
end
t=sym('t');
params=symvar(x);
if any(~ismember(params,t))
    title(ax,'Préciser les paramètres de tracé avec ; trace=nom=valeur.');
    return
end
nodes=findSymType(x,'dirac');
regular=x;
if ~isempty(nodes), regular=subs(x,nodes,sym(zeros(size(nodes)))); end
sample=matlabFunction(regular,'Vars',t);
time=linspace(range(1),range(2),1000);
values=sample(time);
if isscalar(values), values=repmat(values,size(time)); end
plot(ax,time,composante(values,component),'LineWidth',1.5);
hold(ax,'on');
skipped=false;
terms=sym([]);
if ~isempty(nodes), terms=decomposer(expand(x)); end
for term=terms
    node=findSymType(term,'dirac');
    if isempty(node), continue; end
    arg=children(node);
    if numel(arg)~=1, skipped=true; continue; end
    slope=diff(arg{1},t);
    center=-subs(arg{1},t,0)/slope;
    amplitude=double(subs(term/node,t,center)/abs(slope));
    stem(ax,double(center),composante(amplitude,component),'filled','Color',[0.72 0.16 0.20]);
end
hold(ax,'off');
xlim(ax,range); grid(ax,'on'); xlabel(ax,'t (s)'); ylabel(ax,name);
if skipped
    title(ax,[component ' · dérivées de Dirac indiquées dans Réponse']);
else
    title(ax,component);
end
end

function result=composante(value,component)
switch component
    case 'Partie imaginaire', result=imag(value);
    case 'Module', result=abs(value);
    case 'Phase (rad)', result=angle(value);
    otherwise, result=real(value);
end
end

function terms=decomposer(expr)
terms=expr;
if isSymType(expr,'plus')
    parts=children(expr);
    terms=[parts{:}];
end
end

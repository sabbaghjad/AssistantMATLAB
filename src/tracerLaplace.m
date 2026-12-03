function tracerLaplace(timeAxes,mapAxes,S,index,component,updateMap)
if nargin<6, updateMap=true; end
B=S.branches(index);
cla(timeAxes,'reset');
styleAxes(timeAxes);
if updateMap, cla(mapAxes,'reset'); styleAxes(mapAxes); end
tracerSignal(timeAxes,B.expression,S.range,S.timeName,component);
if ~updateMap, return; end
R=S.roots;
try
    bounds=double(B.bounds);
    poles=double(R.poles); zerosS=double(R.zeros);
    if ~isempty(R.family)
        family=double(R.family);
        zerosS=[zerosS family(1)+(-5:5)*family(2)];
        for point=double(R.excluded)
            zerosS=zerosS(abs(zerosS-point)>8*eps(max(1,abs(point))));
        end
    end
catch
    title(mapAxes,'Carte numérique : préciser les paramètres avec ; trace=nom=valeur.');
    return
end
horizontal=1.25*max([1 abs(real([poles zerosS])) abs(bounds(isfinite(bounds)))]);
vertical=1.25*max([1 abs(imag([poles zerosS]))]);
if ~R.polesKnown || ~R.zerosKnown
    title(mapAxes,'Carte et RdC · racines partiellement déterminées');
elseif ~isempty(R.family)
    title(mapAxes,'Carte et RdC · extrait de la famille de zéros');
else
    title(mapAxes,'Pôles, zéros et région de convergence');
end
lo=max(bounds(1),-horizontal); hi=min(bounds(2),horizontal);
hold(mapAxes,'on');
patch(mapAxes,[lo hi hi lo],[-vertical -vertical vertical vertical], ...
    [0.70 0.87 1],'FaceAlpha',0.55,'EdgeColor','none','DisplayName','RdC');
for edge=bounds(isfinite(bounds))
    xline(mapAxes,edge,'--','Color',[0.24 0.43 0.65],'HandleVisibility','off');
end
xline(mapAxes,0,'Color',[0.2 0.2 0.2],'LineWidth',1.25,'HandleVisibility','off');
yline(mapAxes,0,'Color',[0.45 0.45 0.45],'HandleVisibility','off');
if ~isempty(poles)
    plot(mapAxes,real(poles),imag(poles),'x','Color',[0.72 0.16 0.20], ...
        'MarkerSize',10,'LineWidth',1.8,'DisplayName','Pôles');
end
if ~isempty(zerosS)
    plot(mapAxes,real(zerosS),imag(zerosS),'o','Color',[0.12 0.30 0.53], ...
        'MarkerSize',8,'LineWidth',1.6,'DisplayName','Zéros');
end
for k=find(R.multiplicity>1)
    text(mapAxes,real(poles(k)),imag(poles(k)), ...
        ['  ×' num2str(R.multiplicity(k))],'VerticalAlignment','bottom');
end
xlabel(mapAxes,'Re(s)'); ylabel(mapAxes,'Im(s)');
grid(mapAxes,'on'); xlim(mapAxes,[-horizontal horizontal]); ylim(mapAxes,[-vertical vertical]);
legend(mapAxes,'Location','best'); hold(mapAxes,'off');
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

function tracerRealisationZ(parent,forme)
% Circuits dans le plan du signal : entrée à gauche, retards sous le trajet direct.
grid=uigridlayout(parent,[1 1],'Scrollable','on');
grid.Padding=[12 12 12 12];
ax=uiaxes(grid);
hold(ax,'on'); axis(ax,'off'); ax.Color='white';
disableDefaultInteractivity(ax);
ax.Toolbar.Visible='off';
sections=forme.sections;
switch forme.nom
    case 'Directe I'
        [width,depth]=directOne(ax,sections);
    case 'Parallèle'
        [width,depth]=parallel(ax,sections);
    otherwise
        sectionWidth=5.8;
        width=sectionWidth*numel(sections);
        depth=max(arrayfun(@(s) directTwoOrder(s),sections))*spacing();
        for k=1:numel(sections)
            offset=sectionWidth*(k-1);
            directTwo(ax,sections(k),offset,0);
            if numel(sections)>1
                text(ax,offset+sectionWidth/2,.82,sprintf('$H_{%d}$',k), ...
                    'Interpreter','latex','HorizontalAlignment','center');
            end
        end
end
text(ax,-.47,.26,'x[n]','HorizontalAlignment','center');
text(ax,width+.44,.26,'y[n]','HorizontalAlignment','center');
wire(ax,[-.90 0],[0 0]);
wire(ax,[width width+.88],[0 0],true);
xlim(ax,[-1.1 width+1.1]); ylim(ax,[-depth-.75 1.22]);
daspect(ax,[1 1 1]);
grid.RowHeight={min(900,max(245,ceil(720*(depth+1.97)/(width+2.2))))};
end

function [width,depth]=parallel(ax,sections)
width=8.1; branchWidth=5.8;
left=1.05; right=left+branchWidth; y=0;
levels=zeros(1,numel(sections));
for k=1:numel(sections)
    s=sections(k);
    levels(k)=y;
    order=directTwoOrder(s);
    if order==0
        gainWire(ax,left,right,y,s.b(1));
    else
        directTwo(ax,s,left,y);
    end
    if numel(sections)>1
        text(ax,right+.34,y+.26,sprintf('$H_{%d}$',k),'Interpreter','latex', ...
            'HorizontalAlignment','center');
    end
    y=y-order*spacing()-1.05;
end
depth=-y-1.05;
wire(ax,[0 left],[0 0],true);
wire(ax,[left left],[0 levels(end)]);
for k=1:numel(levels)
    if k<numel(levels), junction(ax,left,levels(k)); end
end
collect(ax,right,0,levels(2:end),true);
wire(ax,[right+radius()*(numel(levels)>1) width],[0 0]);
end

function directTwo(ax,s,offset,y)
left=offset+.60; state=offset+2.90; right=offset+5.20;
order=directTwoOrder(s);
feedback=find(active(s.a(2:end)));
forward=find(active(s.b(2:end)));
hasFeedback=~isempty(feedback); hasForward=~isempty(forward);
wire(ax,[offset left-radius()*hasFeedback],[y y],true);
wire(ax,[left+radius()*hasFeedback state],[y y]);
gainWire(ax,state,right-radius()*hasForward,y,s.b(1));
wire(ax,[right+radius()*hasForward offset+5.8],[y y]);
if order>0
    junction(ax,state,y);
    if hasFeedback, text(ax,state-.19,y+.24,'w[n]','HorizontalAlignment','right'); end
    delayChain(ax,state,y,order);
end
for k=feedback(:).'
    level=y-spacing()*k;
    gainWire(ax,state,left+radius()*(k~=feedback(end)),level,-s.a(k+1));
end
for k=forward(:).'
    level=y-spacing()*k;
    gainWire(ax,state,right-radius()*(k~=forward(end)),level,s.b(k+1));
end
tapped=union(feedback,forward);
for k=tapped(:).'
    if k<order || (ismember(k,feedback) && ismember(k,forward))
        junction(ax,state,y-spacing()*k);
    end
end
collect(ax,left,y,y-feedback*spacing(),hasFeedback);
collect(ax,right,y,y-forward*spacing(),hasForward);
end

function [width,depth]=directOne(ax,s)
width=7.4; left=1.1; sumX=3.7; right=6.3;
forward=find(active(s.b(2:end)));
feedback=find(active(s.a(2:end)));
levels=union(forward,feedback);
depth=max([numel(s.a)-1 numel(s.b)-1])*spacing();
wire(ax,[0 left],[0 0]);
gainWire(ax,left,sumX-radius(),0,s.b(1));
wire(ax,[sumX+radius() width],[0 0]);
summer(ax,sumX,0);
if ~isempty(forward), junction(ax,left,0); delayChain(ax,left,0,numel(s.b)-1); end
if ~isempty(feedback), junction(ax,right,0); delayChain(ax,right,0,numel(s.a)-1); end
for k=levels(:).'
    y=-spacing()*k;
    sumHere=(k~=levels(end)) || (ismember(k,forward) && ismember(k,feedback));
    if ismember(k,forward)
        gainWire(ax,left,sumX-radius()*sumHere,y,s.b(k+1));
        if k<numel(s.b)-1, junction(ax,left,y); end
    end
    if ismember(k,feedback)
        gainWire(ax,right,sumX+radius()*sumHere,y,-s.a(k+1));
        if k<numel(s.a)-1, junction(ax,right,y); end
    end
end
collect(ax,sumX,0,-levels*spacing(),false);
if ~isempty(levels) && ismember(levels(end),forward) && ismember(levels(end),feedback)
    summer(ax,sumX,-levels(end)*spacing());
end
end

function collect(ax,x,top,levels,drawTop)
% Les prises d’un même côté sont additionnées en remontant vers la sortie.
if isempty(levels), return; end
if drawTop, summer(ax,x,top); end
for i=1:numel(levels)
    y=levels(i);
    if i<numel(levels), summer(ax,x,y); end
    if i==1, next=top; else, next=levels(i-1); end
    wire(ax,[x x],[y+radius()*(i<numel(levels)) next-radius()],true);
end
end

function delayChain(ax,x,top,n)
square=.49;
for k=1:n
    y=top-spacing()*(k-.5);
    rectangle(ax,'Position',[x-square/2 y-square/2 square square],'EdgeColor',ink(),'LineWidth',1.0);
    text(ax,x,y,'$z^{-1}$','Interpreter','latex','HorizontalAlignment','center','FontSize',13);
    wire(ax,[x x],[top-spacing()*(k-1) y+square/2],true);
    wire(ax,[x x],[y-square/2 top-spacing()*k]);
end
end

function gainWire(ax,x1,x2,y,gain)
if ~active(gain), return; end
wire(ax,[x1 x2],[y y]);
if isequal(gain,sym(1)), arrow(ax,x2,y,sign(x2-x1),0,.13,.10); return; end
middle=(x1+x2)/2;
direction=sign(x2-x1);
arrow(ax,middle+direction*.13,y,direction,0,.27,.19);
label=char(gain);
if numel(label)>10 && isempty(symvar(gain))
    value=double(gain);
    label=['≈' sprintf('%.4g',value)];
    if ~isreal(value), label=['≈' char(vpa(gain,3))]; end
end
text(ax,middle,y+.19,label,'HorizontalAlignment','center','Interpreter','none','FontSize',11);
end

function summer(ax,x,y)
r=radius();
rectangle(ax,'Position',[x-r y-r 2*r 2*r],'Curvature',[1 1], ...
    'FaceColor','white','EdgeColor',ink(),'LineWidth',1.05);
plot(ax,[x-.068 x+.068],[y y],'Color',ink(),'LineWidth',1.05);
plot(ax,[x x],[y-.068 y+.068],'Color',ink(),'LineWidth',1.05);
end

function junction(ax,x,y)
plot(ax,x,y,'.','Color',ink(),'MarkerSize',11);
end

function wire(ax,x,y,withArrow)
plot(ax,x,y,'Color',ink(),'LineWidth',1);
if nargin<4 || ~withArrow, return; end
delta=[x(end)-x(end-1) y(end)-y(end-1)];
distance=norm(delta);
if distance>0
    arrow(ax,x(end),y(end),delta(1)/distance,delta(2)/distance,min(.14,distance),.095);
end
end

function arrow(ax,x,y,dx,dy,length,width)
patch(ax,[x x-length*dx-width/2*dy x-length*dx+width/2*dy], ...
    [y y-length*dy+width/2*dx y-length*dy-width/2*dx],ink(),'EdgeColor','none');
end

function tf=active(values)
tf=~isAlways(values==0,'Unknown','false');
end

function n=directTwoOrder(s)
n=max(numel(s.a),numel(s.b))-1;
end

function value=radius()
value=.155;
end

function value=spacing()
value=1.05;
end

function value=ink()
value=[.12 .15 .20];
end

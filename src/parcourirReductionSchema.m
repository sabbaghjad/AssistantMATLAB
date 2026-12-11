function parcourirReductionSchema(parent,schema,trace)
% Charger un seul dessin à la fois. Le curseur ne relance aucun calcul.
palette=paletteAssistant;
layout=uigridlayout(parent,[4 1],'RowHeight',{32,'1x',42,55}, ...
    'Padding',[12 8 12 8],'BackgroundColor',palette.paper);
heading=uilabel(layout,'FontWeight','bold','FontSize',15,'WordWrap','on', ...
    'FontColor',palette.ink,'Tag','etapeReductionTitre');
ax=uiaxes(layout,'Visible','off','Tag','schemaReductionAxes');
expl=uipanel(layout,'BorderType','none','BackgroundColor',palette.soft);
lines=uigridlayout(expl,[1 1],'Scrollable','on','Padding',[8 4 8 4], ...
    'BackgroundColor',palette.soft,'RowSpacing',2);
bar=uigridlayout(layout,[1 3],'ColumnWidth',{94,'1x',94}, ...
    'Padding',[0 0 0 0],'BackgroundColor',palette.paper);
prev=uibutton(bar,'Text','‹ Précédent','Tag','reductionPrecedent');
last=2+2*numel(trace.steps)+~isempty(trace.unit);
slider=uislider(bar,'Limits',[1 last],'Value',1,'MinorTicks',[], ...
    'MajorTicks',unique(round(linspace(1,last,min(6,last)))), ...
    'Tag','curseurReductionSchema','ValueChangedFcn',@(s,~) show(s.Value));
next=uibutton(bar,'Text','Suivant ›','Tag','reductionSuivant');
prev.ButtonPushedFcn=@(~,~) naviguer(-1);
next.ButtonPushedFcn=@(~,~) naviguer(1);
labels=gobjects(1,0);
original=geometrie(schema);
cache=cell(1,last);
labelsCalcul=containers.Map('KeyType','char','ValueType','char');
if strcmp(schema.domain,'laplace'), v=sym('s'); else, v=sym('z'); end
show(1);

    function naviguer(direction)
        show(slider.Value+direction);
    end

    function show(value)
        position=min(last,max(1,round(value)));
        slider.Value=position;
        prev.Enable=position>1; next.Enable=position<last;
        finalPosition=2+2*numel(trace.steps);
        if position==1
            title='Schéma d’origine';
            info={{'text','Ton dessin tel qu’il a été transmis. Les éléments concernés seront surlignés en rouge.'}};
            tracerGraphe(ax,original);
        elseif position>=finalPosition
            equivalent=trace.final;
            if position>finalPosition, equivalent=trace.unit; end
            title=equivalent.label;
            if isempty(equivalent.sign)
                info={{'eq',['H(' char(v) ')=' equivalent.forward]}};
            else
                info={{'text','Le retour prélève le signal avant le bloc de sortie.'}, ...
                    {'eq',['G_{\mathrm{boucle}}=' equivalent.forward ',\quad G_{\mathrm{sortie}}=' equivalent.outside]}};
            end
            tracerSchemaEquivalent(ax,equivalent);
        else
            index=floor(position/2);
            step=trace.steps(index);
            before=mod(position,2)==0;
            if before
                title=['Avant · ' step.title];
                info={{'text','En rouge, les blocs et liaisons concernés par cette transformation.'}};
            else
                title=['Après · ' step.title];
                info={{'text','En rouge, les nouvelles contributions ou les gains modifiés.'}};
            end
            if ~isempty(step.rule), info{end+1}={'eq',step.rule}; end
            for ii=1:numel(step.details), info{end+1}={'eq',step.details{ii}}; end
            if isempty(cache{position})
                if before && index==1
                    drawing=original;
                    for j=1:numel(drawing.edges)
                        e=drawing.edges(j);
                        drawing.edges(j).red=toucheAvant(e.from,e.to,step.focus) || ...
                            ismember([e.to e.from],step.changed,'rows');
                    end
                    drawing.red=step.focus;
                else
                    if before, weights=step.before; active=step.active;
                    else, weights=step.after; active=step.remaining; end
                    drawing=grapheIntermediaire(weights,active,original,trace.names,step,before,@coefficientAffiche);
                end
                cache{position}=drawing;
            end
            tracerGraphe(ax,cache{position});
        end
        heading.Text=sprintf('%d / %d   %s',position,last,title);
        setFormules(info);
    end

    function f=coefficientAffiche(value)
        key=char(value);
        if isKey(labelsCalcul,key), f=labelsCalcul(key); return; end
        if strcmp(schema.domain,'z')
            f=fractionZParPuissances(subs(value,v,1/v),v,true);
        else
            f=latexCalcul(value);
        end
        labelsCalcul(key)=f;
    end

    function setFormules(info)
        n=numel(info);
        if numel(labels)>n
            delete(labels(n+1:end)); labels(n+1:end)=[];
        end
        heights=repmat({22},1,n);
        for j=1:n
            if numel(labels)<j
                labels(j)=uilabel(lines,'FontColor',palette.ink,'WordWrap','on', ...
                    'FontSize',13,'Tag','formuleReductionSchema');
                labels(j).Layout.Row=j;
            end
            if strcmp(info{j}{1},'eq')
                labels(j).Interpreter='latex';
                labels(j).Text=['$' notationCours(info{j}{2}) '$'];
                fractions=numel(strfind(info{j}{2},'\frac'));
                heights{j}=28+18*min(3,fractions);
            else
                labels(j).Interpreter='none';
                labels(j).Text=info{j}{2};
            end
        end
        lines.RowHeight=heights;
        layout.RowHeight{3}=max(42,min(156,sum([heights{:}])+10));
    end
end

function drawing=geometrie(schema)
nodes=schema.nodes; links=schema.links;
n=numel(nodes); ids=string({nodes.id});
boxes=zeros(n,4); labels={nodes.expression}; shapes={nodes.type}; ports=cell(1,n);
for i=1:n
    node=nodes(i);
    sizeBlock=[120 48];
    if strcmp(node.type,'sum'), sizeBlock=[52 56]; end
    if strcmp(node.type,'junction'), sizeBlock=[34 28]; end
    if isfield(node,'width'), sizeBlock=[node.width node.height]; end
    x=100+150*(i-1); y=120;
    if isfield(node,'x'), x=node.x; y=node.y; end
    boxes(i,:)=[x y sizeBlock];
    ports{i}=node.ports;
end
edges=struct('from',{},'to',{},'points',{},'weight',{},'red',{});
for k=1:numel(links)
    link=links(k); from=find(ids==string(link.source),1); to=find(ids==string(link.target),1);
    if isempty(from) || isempty(to), continue; end
    if isfield(link,'drawing') && size(link.drawing,1)>=2
        points=link.drawing;
    else
        a=portPosition(nodes(from),link.sourcePort,boxes(from,:),true);
        b=portPosition(nodes(to),link.targetPort,boxes(to,:),false);
        if isfield(link,'points') && ~isempty(link.points)
            points=[a;link.points;b];
        else
            points=cheminOrthogonal(a,b,boxes,setdiff(1:n,[from to]));
        end
    end
    edges(end+1)=struct('from',from,'to',to,'points',points,'weight','','red',false); %#ok<AGROW>
end
drawing=struct('boxes',boxes,'labels',{labels},'shapes',{shapes}, ...
    'active',1:n,'edges',edges,'red',[],'signals',{{}},'ports',{ports});
end

function p=portPosition(node,id,box,out)
port=node.ports(strcmp({node.ports.id},id));
position=[double(out) .5];
if isscalar(port)
    if isfield(port,'x')
        position=[port.x port.y];
    elseif isfield(port,'side')
        switch port.side
            case 'west', position=[0 .5];
            case 'east', position=[1 .5];
            case 'north', position=[.5 0];
            case 'south', position=[.5 1];
        end
    end
end
p=box(1:2)+position.*box(3:4);
end

function drawing=grapheIntermediaire(W,active,drawing,names,step,before,coefficient)
zero=sym(0); one=sym(1);
present=~arrayfun(@(entry)isequal(entry,zero),W(active,active));
centres=drawing.boxes(:,1:2)+drawing.boxes(:,3:4)/2;
drawing.active=active;
drawing.labels(:)={''};
drawing.signals=names;
drawing.ports={};
drawing.red=unique(step.changed(:,1)).';
if before, drawing.red=unique([drawing.red step.focus]); end
absorbed=zeros(size(W,1),1);
for j=1:numel(active)
    dst=active(j);
    sources=active(present(j,:));
    kind=drawing.shapes{dst};
    sizeBox=[100 46];
    if ismember(kind,{'input','output'})
        drawing.labels{dst}=names{dst};
    elseif numel(sources)>1
        drawing.shapes{dst}='sum'; drawing.labels{dst}='Σ';
        sizeBox=[42 42];
    elseif numel(sources)==1 && ~isequal(W(dst,sources),one) && sources~=dst
        drawing.shapes{dst}='gain'; drawing.labels{dst}=coefficient(W(dst,sources));
        absorbed(dst)=sources;
    else
        drawing.shapes{dst}='junction'; sizeBox=[12 12];
    end
    drawing.boxes(dst,:)=[centres(dst,:)-sizeBox/2 sizeBox];
end
edges=drawing.edges([]);
[destinations,sources]=find(present);
for k=1:numel(destinations)
    to=active(destinations(k)); from=active(sources(k));
    a=drawing.boxes(from,:); b=drawing.boxes(to,:);
    if to==from
        p=[a(1)+a(3) a(2)+a(4)/2];
        q=[a(1)+a(3)/2 a(2)];
        points=[p;p+[38 0];p+[38 -a(4)/2-28];q+[0 -28];q];
    else
        right=centres(to,1)>=centres(from,1);
        p=[a(1)+right*a(3) centres(from,2)];
        q=[b(1)+(~right)*b(3) centres(to,2)];
        incoming=active(present(destinations(k),:));
        incoming(incoming==to)=[];
        if numel(incoming)>1 && b(4)>12
            [~,order]=sort(centres(incoming,2));
            rank=find(incoming(order)==from,1);
            q(2)=q(2)+b(4)*0.65*(rank/(numel(incoming)+1)-0.5);
        end
        points=cheminOrthogonal(p,q,drawing.boxes,setdiff(active,[from to]));
    end
    weight='';
    if absorbed(to)~=from && ~isequal(W(to,from),one), weight=coefficient(W(to,from)); end
    red=ismember([to from],step.changed,'rows') || (before && toucheAvant(from,to,step.focus));
    edges(end+1)=struct('from',from,'to',to,'points',points,'weight',weight,'red',red); %#ok<AGROW>
end
drawing.edges=edges;
end

function touche=toucheAvant(from,to,focus)
matches=ismember([from to],focus);
if isscalar(focus), touche=any(matches); else, touche=all(matches); end
end

function points=cheminOrthogonal(a,b,boxes,obstacles)
if isempty(obstacles), box=zeros(0,4); else, box=boxes(obstacles,:); end
mid=(a+b)/2;
options={ [a;mid(1) a(2);mid(1) b(2);b], ...
    [a;b(1) a(2);b], [a;a(1) b(2);b] };
tracks=[mid(2);box(:,2)-20;box(:,2)+box(:,4)+20];
if a(1)~=b(1)
    side=sign(b(1)-a(1));
    for y=tracks.'
        u=a(1)+16*side; w=b(1)-16*side;
        options{end+1}=[a;u a(2);u y;w y;w b(2);b]; %#ok<AGROW>
    end
end
best=Inf; points=options{1};
for k=1:numel(options)
    p=options{k}; total=sum(abs(diff(p)), 'all')+4*size(p,1);
    for j=1:size(p,1)-1
        u=p(j,:); w=p(j+1,:);
        a0=min(u,w); b0=max(u,w);
        if u(1)==w(1)
            hit=u(1)>box(:,1)-5 & u(1)<box(:,1)+box(:,3)+5 & ...
                a0(2)<box(:,2)+box(:,4)+5 & b0(2)>box(:,2)-5;
        else
            hit=u(2)>box(:,2)-5 & u(2)<box(:,2)+box(:,4)+5 & ...
                a0(1)<box(:,1)+box(:,3)+5 & b0(1)>box(:,1)-5;
        end
        total=total+1000*nnz(hit);
    end
    if total<best, best=total; points=p; end
end
end

function tracerGraphe(ax,drawing)
palette=paletteAssistant;
red=[.71 .13 .16]; ink=palette.ink;
cla(ax); hold(ax,'on'); ax.YDir='reverse'; ax.Visible='off';
axis(ax,'equal');
boxes=drawing.boxes;
extent=[boxes(drawing.active,1:2); boxes(drawing.active,1:2)+boxes(drawing.active,3:4)];
for e=drawing.edges
    p=e.points; extent=[extent;p]; %#ok<AGROW>
    color=ink; if e.red, color=red; end
    plot(ax,p(:,1),p(:,2),'-','Color',color,'LineWidth',1+0.8*e.red);
    delta=diff(p); last=find(any(delta~=0,2),1,'last');
    if isempty(last), continue; end
    direction=delta(last,:)/norm(delta(last,:)); cross=[-direction(2) direction(1)];
    tip=p(last+1,:); start=tip-9*direction;
    triangle=[tip;start+4*cross;start-4*cross];
    patch(ax,triangle(:,1),triangle(:,2),color,'EdgeColor','none');
    if ~isempty(e.weight)
        [~,j]=max(sum(abs(delta),2));
        mid=(p(j,:)+p(j+1,:))/2;
        text(ax,mid(1),mid(2),['$' notationCours(e.weight) '$'],'Interpreter','latex', ...
            'BackgroundColor',palette.paper,'EdgeColor',color,'Margin',2, ...
            'Color',color,'HorizontalAlignment','center','FontSize',13);
    end
end
for i=drawing.active
    b=boxes(i,:); mid=b(1:2)+b(3:4)/2;
    color=palette.accent; fill=palette.soft;
    if ismember(i,drawing.red), color=red; fill=[1 .92 .92]; end
    kind=drawing.shapes{i};
    rounding=[.16 .16];
    if ismember(kind,{'junction','sum'}), rounding=[1 1]; end
    if strcmp(kind,'junction') && b(3)<=12, fill=color; end
    rectangle(ax,'Position',b,'Curvature',rounding,'EdgeColor',color,'FaceColor',fill,'LineWidth',1.1);
    name=drawing.labels{i};
    if ~isempty(name)
        interpreter='latex';
        if strcmp(name,'Σ'), interpreter='none';
        else
            if isempty(drawing.signals)
                if strcmp(kind,'delay'), name='z^{-1}';
                else, name=latexSaisieZ(name,'H'); end
            end
            name=['$' notationCours(name) '$'];
        end
        text(ax,mid(1),mid(2),name,'Color',color,'Interpreter',interpreter, ...
            'HorizontalAlignment','center','FontSize',13);
    end
    if ~isempty(drawing.signals) && ~ismember(kind,{'input','output'})
        text(ax,mid(1),b(2)+b(4)+9,['$' drawing.signals{i} '$'], ...
            'Interpreter','latex','HorizontalAlignment','center','Color',palette.muted,'FontSize',10);
    end
    if ~isempty(drawing.ports)
        ports=drawing.ports{i};
        for j=1:numel(ports)
            port=ports(j);
            out=strcmp(port.direction,'out');
            p=portPosition(struct('ports',ports),port.id,b,out);
            face=palette.paper;
            if out, face=color; end
            rectangle(ax,'Position',[p-6 12 12],'Curvature',[1 1],'EdgeColor',color,'FaceColor',face);
            if port.sign~=0
                signText='+';
                if port.sign<0, signText='−'; end
                text(ax,p(1),p(2),signText,'Color',color,'HorizontalAlignment','center','FontSize',9);
            end
        end
    end
end
if ~isempty(extent)
    ax.XLim=[min(extent(:,1))-28 max(extent(:,1))+28];
    ax.YLim=[min(extent(:,2))-27 max(extent(:,2))+28];
end
hold(ax,'off');
end

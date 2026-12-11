function motif=reductionLocaleSchema(arcs,active,retained)
% Reconnaître les règles 3, 2 et 1 à partir des seules connexions actives.
motif=[];
inputs=cell(1,size(arcs,1)); outputs=inputs;
for i=active
    inputs{i}=find(arcs(i,:)); outputs{i}=find(arcs(:,i)).';
end
internal=setdiff(active,retained,'stable');
for summer=internal
    if numel(inputs{summer})<2 || ~isscalar(outputs{summer}), continue; end
    forward=summer;
    cursor=outputs{summer};
    while ~ismember(cursor,forward) && isscalar(inputs{cursor})
        forward(end+1)=cursor; %#ok<AGROW>
        if numel(outputs{cursor})>1
            for start=outputs{cursor}
                back=cursor;
                node=start;
                while ~ismember(node,[forward back retained]) && ...
                        isscalar(inputs{node}) && isscalar(outputs{node})
                    back(end+1)=node; %#ok<AGROW>
                    node=outputs{node};
                end
                if node==summer
                    if nnz(arcs(summer,unique([forward back])))~=1, continue; end
                    motif=struct('rule',3,'paths',{{forward,[back summer]}});
                    return
                end
            end
            break
        end
        if ~isscalar(outputs{cursor}) || ismember(cursor,retained), break; end
        cursor=outputs{cursor};
    end
end
for merge=active
    if numel(inputs{merge})<2, continue; end
    branches=cell(size(inputs{merge})); roots=zeros(size(branches));
    for j=1:numel(branches)
        path=[inputs{merge}(j) merge];
        first=path(1);
        while ~ismember(first,retained) && isscalar(inputs{first}) && isscalar(outputs{first})
            candidate=inputs{first};
            if ismember(candidate,path), break; end
            path=[candidate path]; %#ok<AGROW>
            first=candidate;
        end
        branches{j}=path; roots(j)=first;
    end
    for root=unique(roots)
        group=branches(roots==root);
        if numel(group)>1 && root~=merge
            motif=struct('rule',2,'paths',{group});
            return
        end
    end
end
for source=active
    for next=outputs{source}
        path=[source next];
        cyclic=false;
        while ~ismember(next,retained) && isscalar(inputs{next}) && isscalar(outputs{next})
            candidate=outputs{next};
            if ismember(candidate,path), cyclic=true; break; end
            path(end+1)=candidate; %#ok<AGROW>
            next=candidate;
        end
        if numel(path)>2 && ~cyclic && ~arcs(path(end),source)
            motif=struct('rule',1,'paths',{{path}});
            return
        end
    end
end
end

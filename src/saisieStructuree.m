function [raw,values]=saisieStructuree(action,expression,F,values)
% Conversion pure : aucune opération mathématique ni symbolique.
% L'import est atomique : une option inconnue reste dans la saisie historique.
if nargin<4, values=repmat({''},1,numel(F)); end
keys={F.key};
if strcmp(action,'import')
    parts=strtrim(strsplit(char(expression),';'));
    raw=parts{1};
    if ismember('f0',keys), raw=''; else, parts=parts(2:end); end
    for k=1:numel(parts)
        token=parts{k};
        [key,value]=identifier(token);
        i=find(strcmp(keys,key),1);
        assert(~isempty(i),'Option non répartissable ici : %s. La saisie originale est conservée.',token);
        if strcmp(F(i).kind,'support')
            value=regexprep(lower(value),'\s+','');
            if ismember(value,{'n>=0','t>=0','causale'}), value='causal';
            elseif ismember(value,{'n<0','n<=-1','t<=0','anticausale'}), value='anticausal';
            elseif ismember(value,{'bilatéral','bilatérale','bilaterale'}), value='bilateral'; end
            assert(ismember(value,{'causal','anticausal','bilateral'}),'Support inconnu : %s.',value);
        end
        if strcmp(F(i).kind,'mirror'), assert(ismember(value,{'oui','non'}),'Miroir : utiliser oui ou non.'); end
        if isempty(values{i}), values{i}=value;
        elseif strcmp(F(i).kind,'multi')
            values{i}=[values{i} newline value];
        else
            error('Option en double : %s.',F(i).label);
        end
    end
    return
end
expression=strtrim(char(expression));
% Le gain par défaut ne doit pas bloquer les anciennes saisies coupe-bande.
idx=find(strcmp(keys,'G'),1);
if ~isempty(idx) && ~isempty(expression) && strcmp(values{idx},'1'), values{idx}=''; end
if all(cellfun(@isempty,values))
    % Vérifier les options reconnues même en mode historique, sans
    % réordonner ni supprimer les jetons inconnus des anciens moteurs.
    parts=strtrim(strsplit(expression,';'));
    if ~ismember('f0',keys), parts=parts(2:end); end
    seen={};
    for k=1:numel(parts)
        [key,value]=identifier(parts{k});
        i=find(strcmp(keys,key),1);
        if isempty(i), continue; end
        if strcmp(F(i).kind,'multi')
            if ismember(key,{'param','trace','affectations','initiales','passeX','passeY'})
                name=regexp(value,'^\s*([^=]+)=','tokens','once');
                if isempty(name), continue; end
                key=[key ':' regexprep(name{1},'\s+','')];
            else, continue; end
        end
        assert(~ismember(key,seen),'Option en double ou contradictoire : %s.',parts{k});
        seen{end+1}=key;
    end
    raw=expression; return
end
% Une saisie historique complète reste utilisable, mais pas avec des champs
% graphiques concurrents : demander un import explicite plutôt que les ignorer.
assert(~contains(expression,';') && ~(ismember('f0',keys) && ~isempty(expression)), ...
    'Répartir d’abord la saisie historique avec le bouton prévu, ou vider les champs graphiques.');
parts={expression};
if ismember('entree',keys) && ~ismember('support',keys) && ~ismember('passeX',keys) && ~any(strcmp({F.kind},'entreeFourier')) && ~contains(expression,'=')
    parts={['Y(z)=' expression]};
end
if ismember('f0',keys), parts={}; end
for i=1:numel(F)
    value=strtrim(char(values{i}));
    if isempty(value), continue; end
    key=F(i).key;
    switch key
        case {'reference','entree','sortie'}
            assert(~contains(value,';'),'Une expression par champ : %s.',F(i).label);
            if strcmp(F(i).kind,'transforme')
                % Le moteur de transfert déduit les étiquettes manquantes.
                parts{end+1}=value;
                continue
            end
            if strcmp(key,'reference') && ~contains(value,'='), value=['X(omega)=' value]; end
            if strcmp(key,'sortie') && ~startsWith(value,'y[n]='), value=['y[n]=' value]; end
            if strcmp(key,'entree') && ~contains(value,'=')
                if strcmp(F(i).kind,'entreeFourier'), value=['x(t)=' value];
                elseif ismember('passeX',keys), value=['x[n]=' value];
                elseif ismember('supportX',keys), value=['x(t)=' value];
                elseif ismember('support',keys), value=['x(t)=' value];
                else
                    if startsWith(strtrim(expression),'X(z)='), value=['Y(z)=' value];
                    else, value=['X(z)=' value]; end
                end
            end
            parts{end+1}=value;
        case 'affine'
            pair=strsplit(value,',');
            assert(numel(pair)==3 && all(~cellfun(@isempty,pair)),'Renseigner a, b et c ensemble.');
            parts{end+1}=['a=' pair{1} ',b=' pair{2} ',c=' pair{3}];
        case {'stabilite','repos','formelle'}
            parts{end+1}=value;
        otherwise
            if strcmp(F(i).kind,'multi')
                lines=strtrim(regexp(value,'[\r\n;]+','split'));
                lines=lines(~cellfun(@isempty,lines));
            else
                assert(~contains(value,';'),'Une seule valeur pour %s.',F(i).label);
                lines={value};
            end
            for j=1:numel(lines)
                item=lines{j};
                if ismember(key,{'initiales','passeX','passeY','spectres','affectations'})
                    parts{end+1}=item;
                else
                    parts{end+1}=[key '=' item];
                end
            end
    end
end
raw=strjoin(parts,'; ');
if all(ismember({'nb','n'},keys))
    nb=values{strcmp(keys,'nb')}; indices=values{strcmp(keys,'n')};
    if ~isempty(nb) && ~isempty(indices)
        assert(str2double(nb)==numel(strsplit(indices,',')), ...
            'Le nombre de périodes doit correspondre au nombre d’indices indiqués.');
    end
end
if all(ismember({'param','trace'},keys))
    calc=regexp(values{strcmp(keys,'param')},'(?m)^\s*([A-Za-z]\w*)\s*=','tokens');
    trace=regexp(values{strcmp(keys,'trace')},'(?m)^\s*([A-Za-z]\w*)\s*=','tokens');
    calc=cellfun(@(x)x{1},calc,'UniformOutput',false);
    trace=cellfun(@(x)x{1},trace,'UniformOutput',false);
    assert(isempty(intersect(calc,trace)), ...
        'Un paramètre fixé pour le calcul ne peut pas être fixé une seconde fois pour le tracé.');
end
% Empêcher les affectations répétées dans un même champ.
for key={'param','trace','affectations','initiales','passeX','passeY'}
    i=find(strcmp(keys,key{1}),1);
    if isempty(i), continue; end
    entries=regexp(values{i},'[\r\n;]+','split');
    names=regexp(entries,'^\s*([^=]+)=','tokens','once');
    names=names(~cellfun(@isempty,names));
    names=cellfun(@(x) regexprep(x{1},'\s+',''),names,'UniformOutput',false);
    assert(numel(unique(names))==numel(names),'Valeur répétée dans %s.',F(i).label);
end
if ismember('repos',keys) && ~isempty(values{strcmp(keys,'repos')})
    for key={'passeX','passeY'}
        i=find(strcmp(keys,key{1}),1);
        assert(isempty(i) || isempty(values{i}),'Choisir repos initial ou renseigner les valeurs passées, pas les deux.');
    end
end
    function [key,value]=identifier(token)
        key=''; value=token;
        if isempty(token), return; end
        compact=regexprep(token,'\s+','');
        if ismember(compact,{'stable','instable'}), key='stabilite'; return; end
        if ismember(compact,{'repos','formelle'}), key=compact; return; end
        a=regexp(compact,'^a=([^,]+),b=([^,]+),c=([^,]+)$','tokens','once');
        if ~isempty(a), key='affine'; value=strjoin(a,','); return; end
        if ~isempty(regexp(compact,'^y\[-\d+\]=','once')), key='passeY'; return; end
        if ~isempty(regexp(compact,'^x\[-\d+\]=','once')), key='passeX'; return; end
        if ~isempty(regexp(compact,"^y'*\(0\^?\+?\)=",'once')), key='initiales'; return; end
        if startsWith(compact,'y[n]='), key='sortie'; return; end
        pair=regexp(token,'^\s*([A-Za-z]\w*)\s*=\s*(.+)$','tokens','once');
        if ~isempty(pair)
            if ismember(pair{1},keys), key=pair{1}; value=pair{2}; return; end
            reserved={'support','rocMin','rocMax','supportX','rocMinX','rocMaxX','intervalle','trace','param','condition','Fe','f0','points','bandes','miroir','facteur','T','nb','n','we','omegae'};
            if ismember(pair{1},reserved), key=pair{1}; return; end
            if ismember('affectations',keys), key='affectations'; return; end
            if ismember('param',keys), key='param'; return; end
        end
        if ismember('spectres',keys), key='spectres'; return; end
        if ~isempty(regexp(compact,'^[Xx]\((?:w|omega|t)\)=','once')) && ismember('reference',keys), key='reference'; return; end
        if ismember('reference',keys), key='reference'; return; end
        if ismember('entree',keys), key='entree'; return; end
    end
end

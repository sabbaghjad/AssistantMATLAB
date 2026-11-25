function [a,b,c,T,extra,affine,nb,delays]=parametresSignal(parts)
% Identifier les paramètres de temps indépendamment des données du spectre.
a=1; b=1; c=0; T=[]; extra=strings(0,1); affine=false;
nb=[]; delays=[];
for part=reshape(string(parts),1,[])
    option=regexprep(char(part),'\s+','');
    values=regexp(option,'^a=([^,]+),b=([^,]+),c=([^,]+)$','tokens','once');
    period=regexp(option,'^T=(.+)$','tokens','once');
    if ~isempty(values)
        if affine, error('Indiquer une seule transformation a,b,c.'); end
        v=str2double(values);
        if any(~isfinite(v)) || ~isreal(v) || v(2)==0
            error('Saisir des paramètres réels a,b,c avec b non nul.');
        end
        a=v(1); b=v(2); c=v(3); affine=true;
    elseif ~isempty(period)
        if ~isempty(T), error('Indiquer une seule période.'); end
        T=str2double(period{1});
        if ~isfinite(T) || ~isreal(T) || T<=0, error('Saisir une période T strictement positive.'); end
    elseif startsWith(option,'nb=')
        if ~isempty(nb), error('Indiquer nb une seule fois.'); end
        nb=str2double(option(4:end));
        if ~isfinite(nb) || ~isreal(nb) || nb~=fix(nb) || nb<1, error('nb doit être un entier positif.'); end
    elseif startsWith(option,'n=')
        if ~isempty(delays), error('Indiquer n une seule fois.'); end
        delays=str2double(split(string(option(3:end)),','))';
        if any(~isfinite(delays) | delays~=fix(delays)) || ~isreal(delays), error('n doit contenir des indices entiers.'); end
    else
        extra(end+1,1)=strtrim(part); %#ok<AGROW>
    end
end
if isempty(T) && (~isempty(nb)||~isempty(delays)), error('Indiquer la période T avec nb ou n.'); end
if isempty(nb), nb=3; end
end

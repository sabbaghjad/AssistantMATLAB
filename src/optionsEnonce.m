function [raw,info]=optionsEnonce(input)
parts=strtrim(split(string(input),';'));
info=struct('support','','low','','high','','plotRange','','parameters',{{}},'plotValues',{{}},'conditions',{{}});
keep=true(size(parts));
for idx=2:numel(parts)
    m=regexp(char(parts(idx)),'^(support|rocMin|rocMax|intervalle|trace|param|condition)\s*=\s*(.+)$','tokens','once');
    if isempty(m)
        if isempty(regexp(char(parts(idx)),'^(?!T=|n=|nb=|r\s*=|we=|omegae\s*=)[A-Za-z]\w*=[^,=]+$','once')), continue; end
        m={'param',char(parts(idx))};
    end
    keep(idx)=false;
    switch m{1}
        case 'support', info.support=m{2};
        case 'rocMin', info.low=m{2};
        case 'rocMax', info.high=m{2};
        case 'intervalle', info.plotRange=m{2};
        case 'trace', info.plotValues{end+1}=m{2};
        case 'param', info.parameters{end+1}=m{2};
        case 'condition', info.conditions{end+1}=m{2};
    end
end
raw=char(strjoin(parts(keep),';'));
end

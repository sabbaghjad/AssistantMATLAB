function [rows,formula]=fourierConvolution(raw,parameters)
% Produit des spectres des opérandes, y compris les signaux nommés de l’énoncé.
raw=regexprep(char(raw),'^\s*[xy]\(t\)\s*=\s*','');
operands=strtrim(strsplit(raw,'@','CollapseDelimiters',false));
rows={}; factors=cell(size(operands));
for k=1:numel(operands)
    input=operands{k};
    if isempty(input), error('Indiquer un signal de chaque côté de @.'); end
    while startsWith(input,'(') && endsWith(input,')')
        depth=cumsum(double(input=='(')-double(input==')'));
        if any(depth(1:end-1)<=0), break; end
        input=strtrim(input(2:end-1));
    end
    named=regexp(input,'^([a-zA-Z])\(t\)$','tokens','once');
    if ~isempty(named)
        factors{k}=[upper(named{1}) '(\omega)'];
    elseif ~isempty(regexpi(input,'rect|trian|sinc','once'))
        names=regexp(input,'[A-Za-z]\w*','match');
        relevant=cellfun(@(p) ismember(strtrim(extractBefore(string(p),'=')),string(names)),parameters);
        sol=fourierFenetres(input,parameters(relevant),false);
        pieces=arrayfun(@(term) latexFenetre(struct('terms',term)),sol.terms,'UniformOutput',false);
        name=sprintf('X_{%d}',k);
        rows=[rows demarcheFormes(sol.terms,pieces,name)];
        factors{k}=['\left[' latexFenetre(sol) '\right]'];
    else
        [~,F,steps,conditions]=fourierProprietes(input,parameters);
        rows=[rows steps];
        for c=conditions, rows{end+1}={'eq',c{1}}; end
        factors{k}=['\left[' latexCalcul(F) '\right]'];
    end
end
formula=['Y(\omega)=' strjoin(factors,' ')];
rows=[rows etapeCalcul('Convolution',{paireFourier('Convolution')},{},{formula})];
end

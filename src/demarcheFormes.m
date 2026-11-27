function [rows,base]=demarcheFormes(terms,pieces,name)
% Les termes viennent du dessin ou du parseur de fenêtres.
symbols=struct('rect','\Pi','trian','\Lambda','delta','\delta','u','u','pente','r','sinc','\mathrm{sinc}');
kinds={terms.shape}; labels=cell(size(kinds));
for k=1:numel(terms)
    sub=symbols.(kinds{k});
    if nnz(strcmp(kinds,kinds{k}))>1, sub=[sub ',' num2str(k)]; end
    labels{k}=['X_{' sub '}(\omega)'];
end
rows={};
if numel(terms)>1
    rows=etapeCalcul('Linéarité',{paireFourier('Linéarité')},{},{[name '(\omega)=' strjoin(labels,'+')]});
end
shift=paireFourier('Décalage');
for k=1:numel(terms)
    tr=terms(k); width=sym(tr.width); center=sym(tr.center);
    A=['A=' latexCalcul(sym(tr.amp))]; d=latexCalcul(width); m=latexCalcul(center);
    params={A}; rules={};
    switch tr.shape
        case {'rect','trian'}
            if strcmp(tr.shape,'rect')
                title='Rectangle'; pair=paireFourier(title);
            else
                title='Triangle'; pair=paireFourier(title);
            end
            rules={pair};
            if ~isequal(center,sym(0)), rules{end+1}=shift; title=[title ' · Décalage']; end
            params={[A ',\quad\tau=' d ',\quad t_0=\frac{' latexCalcul(center-width/2) '+(' latexCalcul(center+width/2) ')}{2}=' m]};
        case 'sinc'
            title='Sinc';
            rules={paireFourier('Sinc')};
            params={[A ',\quad B=' d ',\quad\omega_b=2B=' latexCalcul(2*width)]};
        case {'delta','u'}
            if strcmp(tr.shape,'delta')
                title='Dirac'; pair=paireFourier(title);
            else
                title='Échelon'; pair=paireFourier(title);
            end
            rules={pair};
            if center~=0
                if strcmp(tr.shape,'delta'), title='Dirac décalé'; rules={paireFourier(title)};
                else, title='Échelon · Décalage'; rules{end+1}=shift; end
            end
            params={[A ',\quad t_0=' m]};
        case 'pente'
            title='Pente et intégration par parties';
            rules={'X(\omega)=\int_L^R\frac{A(t-L)}{\tau}e^{-j\omega t}\,dt','\int u\,dv=uv-\int v\,du'};
            params={[A ',\quad L=' latexCalcul(center-width/2) ',\quad R=' latexCalcul(center+width/2) ',\quad\tau=R-L=' d]};
    end
    label=labels{k};
    if numel(terms)==1, label=[name '(\omega)']; end
    if ~isempty(tr.mod)
        unmod=tr; unmod.mod='';
        rows=[rows etapeCalcul(title,rules,params,{['P(\omega)=' latexFenetre(struct('terms',unmod))]})];
        title='Modulation'; params={['\omega_0=' latexCalcul(tr.freq)]};
        low='P(\omega-\omega_0)'; high='P(\omega+\omega_0)';
        if strcmp(tr.mod,'sin'), rhs=['\frac{' low '-' high '}{2j}'];
        else, rhs=['\frac{' low '+' high '}{2}']; end
        if strcmp(tr.mod,'cosplus'), rhs=['P(\omega)+' rhs]; end
        rules={paireFourier('Modulation'),[label '=' rhs]};
    end
    rows=[rows etapeCalcul(title,rules,params,{[label '=' pieces{k}]})]; %#ok<AGROW>
end
base=[name '(\omega)=' strrep(strjoin(pieces,'+'),'+-','-')];
if numel(terms)>1, rows=[rows etapeCalcul('Somme',{},{},{base})]; end
end

function formula=latexFenetre(sol,temporal)
% Rendu avec un sinc non normalisé. Éviter la simplification sin(v)/v.
if nargin<2, temporal=false; end
terms={};
for tr=sol.terms
    if temporal
        if strcmp(tr.shape,'sinc')
            display=['\operatorname{sinc}(' latex(tr.width) 't)'];
        else
            symbol='\Pi'; if strcmp(tr.shape,'trian'), symbol='\Lambda'; end
            display=[symbol '_{' latex(tr.width) '}(t-(' latex(tr.center) '))'];
        end
        if ~isempty(tr.mod)
            arg=[latex(tr.freq) 't'];
            switch tr.mod
                case 'sin', gain=['\sin(' arg ')'];
                case 'cos', gain=['\cos(' arg ')'];
                otherwise, gain=['(1+\cos(' arg '))'];
            end
            display=[gain '\,' display];
        end
        terms{end+1}=[latex(tr.amp) '\,' display];
        continue
    end
    if strcmp(tr.shape,'sinc')
        terms{end+1}=[latex(tr.amp*sym(pi)/tr.width) '\Pi_{' latex(2*tr.width) '}(\omega)'];
        continue
    end
    count=2; power='';
    if strcmp(tr.shape,'trian'), count=4; power='^2'; end
    factor=latex(tr.amp*tr.width*2/count);
    scale=latex(tr.width/count);
    if isequal(tr.width/count,sym(1)), scale=''; end
    k=@(v) [factor '\,\mathrm{sinc}' power '\left(' scale v '\right)'];
    if ~isequal(tr.center,sym(0))
        old=k; coefficient=latex(-tr.center);
        if isequal(-tr.center,sym(1)), coefficient=''; elseif isequal(tr.center,sym(1)), coefficient='-'; end
        k=@(v) [old(v) 'e^{' coefficient 'j' v '}'];
    end
    main=k('\omega');
    if ~isempty(tr.mod)
        hi=k(['(\omega+' latex(tr.freq) ')']); lo=k(['(\omega-' latex(tr.freq) ')']);
        if strcmp(tr.mod,'sin'), main=['\frac{' lo '-' hi '}{2j}'];
        elseif strcmp(tr.mod,'cos'), main=['\frac{' lo '+' hi '}{2}'];
        else, main=[main '+\frac{' lo '+' hi '}{2}']; end
    end
    terms{end+1}=main;
end
formula=strjoin(terms,'+');
end

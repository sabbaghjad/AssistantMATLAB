function [rows,answers,data]=fourierSignalDessine(raw)
% Somme de formes paramétrées. Le champ conserve le motif et sa transformation.
src=regexprep(char(raw),'\s+','');
src=regexprep(src,'^[xy]\(t\)=','');
parts=split(string(src),';');
if numel(parts)>2, error('Un seul groupe de paramètres a, b, c est attendu.'); end
a=1;b=1;c=0;
if numel(parts)==2
    m=regexp(char(parts(2)),'^a=([^,]+),b=([^,]+),c=([^,]+)$','tokens','once');
    if isempty(m), error('Ajouter les paramètres sous la forme a=-2,b=-1,c=5.'); end
    vals=str2double(m); a=vals(1); b=vals(2); c=vals(3);
    if any(~isfinite(vals)) || b==0, error('Les paramètres doivent être finis et b non nul.'); end
end
terms=strsplit(regexprep(char(parts(1)),'\)([+-])',')|$1'),'|');
shapes=struct('type',{},'A',{},'L',{},'R',{});
number='[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?';
for k=1:numel(terms)
    m=regexp(terms{k},['^(?<sign>[+-]?)(?<amp>(?:' number '\*)?)(?<shape>rect|trian|u|delta|pente)\(t(?<offset>(?:[+-](?:' number '))?)(?<args>(?:,' number ')*)\)$'],'names','once');
    if isempty(m), error('Le dessin accepte les formes paramétrées. Ouvrir un dessin vide ou effacer l’expression actuelle.'); end
    A=1; center=0;
    if ~isempty(m.amp), A=str2double(m.amp(1:end-1)); end
    if strcmp(m.sign,'-'), A=-A; end
    if ~isempty(m.offset), center=-str2double(m.offset); end
    args=sscanf(m.args,',%f');
    L=center; R=center;
    if strcmp(m.shape,'pente') && numel(args)==2
        L=args(1)+center; R=args(2)+center;
    elseif ismember(m.shape,{'rect','trian'}) && numel(args)==1
        L=center-args(1)/2; R=center+args(1)/2;
    elseif ~ismember(m.shape,{'u','delta'}) || ~isempty(args)
        error('Vérifier les paramètres de chaque forme.');
    end
    if any(~isfinite([A L R])) || (ismember(m.shape,{'rect','trian','pente'}) && R<=L)
        error('Vérifier les bornes et l’amplitude.');
    end
    shapes(end+1)=struct('type',m.shape,'A',A,'L',L,'R',R); %#ok<AGROW>
end
locations=([shapes.L shapes.R]-c)/b;
span=[min(locations)-2 max(locations)+2];
t=sort(unique([linspace(span(1),span(2),2401) locations]));
v=b*t+c;
w=linspace(-20,20,2401);
z=w/b; jz=1i*z; zero=z==0; nz=~zero;
signal=zeros(size(t)); spec=complex(zeros(size(w))); impulses=zeros(0,2);
terms=struct('shape',{},'amp',{},'center',{},'width',{},'mod',{},'freq',{});
pieces=cell(1,numel(shapes));
substituted=pieces; developed=pieces; inputPieces=pieces;
la=@(value) strtrim(latexCalcul(sym(value)));
frequency=['\frac{\omega}{' la(b) '}'];
if b==-1, frequency='-\omega'; elseif b==1, frequency='\omega'; end
spectralImpulses=false;
for k=1:numel(shapes)
    f=shapes(k);
    A=f.A; L=f.L; R=f.R; T=R-L; center=(L+R)/2;
    h=la(A); l=la(L); d=la(T);
    reg=zeros(size(w));
    switch f.type
        case 'rect'
            signal=signal+A*(abs(v-center)<T/2);
            reg=A*T*sincLocal(z*T/2).*exp(-jz*center);

            [substituted{k},developed{k},inputPieces{k}]=windowPair(A*T,T/2,center,1,a,b,c);

        case 'trian'
            signal=signal+A*max(1-2*abs(v-center)/T,0);
            reg=A*T/2*sincLocal(z*T/4).^2.*exp(-jz*center);

            [substituted{k},developed{k},inputPieces{k}]=windowPair(A*T/2,T/4,center,2,a,b,c);

        case 'u'
            signal=signal+A*(v>=L);
            reg(nz)=A*exp(-jz(nz)*L)./jz(nz); reg(zero)=NaN;
            pieces{k}=[h 'e^{-j\omega(' l ')}\left[\pi\delta(\omega)+\frac{1}{j\omega}\right]'];
            spectralImpulses=true;

        case 'delta'
            impulses(end+1,:)=[(L-c)/b a*A/abs(b)]; %#ok<AGROW>
            reg=A*exp(-jz*L);
            pieces{k}=[h 'e^{-j\omega(' l ')}'];
            inputPieces{k}=sprintf('(%0.15g)*exp(1i*w*(%0.15g))',A,L/-1);

        case 'pente'
            I=(v>=L & v<=R);
            signal(I)=signal(I)+A*(v(I)-L)/T;
            reg(nz)=A/T*exp(-jz(nz)*L).*((1+jz(nz)*T).*exp(-jz(nz)*T)-1)./z(nz).^2;
            reg(zero)=A*T/2;
            pieces{k}=['\frac{' h '}{' d '}e^{-j\omega(' l ')}\frac{(1+j\omega(' d '))e^{-j\omega(' d ')}-1}{\omega^2}'];
            inputPieces{k}=sprintf('(%0.15g)*exp(1i*w*(%0.15g))*((1+1i*w*(%0.15g))*exp(-1i*w*(%0.15g))-1)/w^2',A/T,-L,T,T);

    end
    if isempty(substituted{k})
        substituted{k}=strrep(pieces{k},'\omega',['(' frequency ')']);
        developed{k}=[la(a/abs(b)) phaseFactor(c/b) '\left[' substituted{k} '\right]'];
        if ~isempty(inputPieces{k})
            inputPieces{k}=sprintf('(%0.15g)*exp(1i*w*(%0.15g))*(%s)', ...
                a/abs(b),c/b,regexprep(inputPieces{k},'\<w\>',sprintf('(w/(%0.15g))',b)));
        end
    end
    spec=spec+reg;
    terms(k)=struct('shape',f.type,'amp',sym(A),'center',sym(center),'width',sym(T),'mod','','freq',sym(0));
    if ismember(f.type,{'rect','trian'})
        pieces{k}=latexFenetre(struct('terms',terms(k)));
    end
end
[rows,base]=demarcheFormes(terms,pieces,'X_1');
answers={base};
if numel(parts)==2
    prefactor=[la(a/abs(b)) phaseFactor(c/b)];
    formula=['X_2(\omega)=' prefactor 'X_1\left(' frequency '\right)'];
    substitution=strrep(strjoin(substituted,'+'),'+-','-');
    final=['X_2(\omega)=' strrep(strjoin(developed,'+'),'+-','-')];
    rows=[rows etapeCalcul('Changement d’échelle · Décalage', ...
        {paireFourier('Changement d’échelle'),paireFourier('Décalage')}, ...
        {['a=' la(a) ',\quad b=' la(b) ',\quad t_0=-\frac{c}{b}=' la(-c/b)], ...
         ['x_2(t)=' la(a) 'x_1\left(' la(b) '(t-(' la(-c/b) '))\right)']}, ...
        {formula,['X_1\left(' frequency '\right)=' substitution], ...
         ['X_2(\omega)=' prefactor '\left[' substitution '\right]'],final})];
    answers={final};
end
if spectralImpulses
    rows{end+1}={'text','Le tracé fréquentiel montre la partie régulière. La raie de l’échelon en zéro figure dans la formule.'};
end
data=struct('time',[t;a*signal],'impulses',impulses,'w',w,'X',a/abs(b)*exp(1i*w*c/b).*spec);
data.copyText='';
if ~spectralImpulses
    name='X'; if numel(parts)==2, name='X2'; end
    data.copyText=[name '(w)=' strjoin(inputPieces,'+')];
end
end

function [substituted,developed,copy]=windowPair(gain,width,center,power,a,b,c)
la=@(value) strtrim(latexCalcul(sym(value)));
scale=width/abs(b);
argument='\omega';
if scale~=1, argument=[la(scale) '\omega']; end
exponent=''; if power==2, exponent='^2'; end
cardinal=['\,\mathrm{sinc}' exponent '\left(' argument '\right)'];
substituted=[la(gain) cardinal phaseFactor(-center/b)];
developed=[la(a*gain/abs(b)) cardinal phaseFactor((c-center)/b)];
z=sprintf('(%0.15g*w)',scale);
copy=sprintf('(%0.15g)*(sin(%s)/%s)^%d*exp(1i*w*(%0.15g))',a*gain/abs(b),z,z,power,(c-center)/b);
end

function factor=phaseFactor(delay)
factor='';
if delay==0, return; end
sign=''; if delay<0, sign='-'; end
coefficient=''; if abs(delay)~=1, coefficient=strtrim(latexCalcul(sym(abs(delay)))); end
factor=['e^{' sign 'j' coefficient '\omega}'];
end

function y=sincLocal(x)
y=ones(size(x)); nz=x~=0; y(nz)=sin(x(nz))./x(nz);
end

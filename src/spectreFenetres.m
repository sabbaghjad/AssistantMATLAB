function X=spectreFenetres(sol)
% Expression symbolique réutilisable par la saisie d'un spectre.
w=sym('omega','real');
j=sym(1i);
X=sym(0);
for tr=sol.terms
    if strcmp(tr.shape,'sinc')
        X=X+tr.amp*sym(pi)/tr.width*(heaviside(w+tr.width)-heaviside(w-tr.width));
        continue
    end
    power=1+strcmp(tr.shape,'trian');
    argument=tr.width/(2*power);
    kernel=@(v) tr.amp*tr.width/power*(sin(argument*v)/(argument*v))^power*exp(-j*tr.center*v);
    switch tr.mod
        case 'sin'
            term=(kernel(w-tr.freq)-kernel(w+tr.freq))/(2*j);
        case 'cos'
            term=(kernel(w-tr.freq)+kernel(w+tr.freq))/2;
        case 'cosplus'
            term=kernel(w)+(kernel(w-tr.freq)+kernel(w+tr.freq))/2;
        otherwise
            term=kernel(w);
    end
    X=X+term;
end
end

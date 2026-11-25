function eq=paireFourier(nom)
% Transcription des deux tables de 1-TableTF.pdf.
switch nom
    case 'Linéarité'
        eq='ax_1(t)+bx_2(t)\longleftrightarrow aX_1(\omega)+bX_2(\omega)';
    case 'Décalage'
        eq='x(t-t_0)\longleftrightarrow e^{-j\omega t_0}X(\omega)';
    case 'Modulation'
        eq='e^{j\omega_0 t}x(t)\longleftrightarrow X(\omega-\omega_0)';
    case 'Changement d’échelle'
        eq='x(at)\longleftrightarrow \frac{1}{|a|}X\left(\frac{\omega}{a}\right)';
    case 'Inversion'
        eq='x(-t)\longleftrightarrow X(-\omega)';
    case 'Dualité'
        eq='X(t)\longleftrightarrow 2\pi x(-\omega)';
    case 'Amortissement'
        eq='e^{-at}x(t)\longleftrightarrow X(a+j\omega)';
    case 'Dérivée'
        eq='\frac{dx(t)}{dt}\longleftrightarrow (j\omega)X(\omega)';
    case 'Dérivée fréquentielle'
        eq='-jt x(t)\longleftrightarrow \frac{dX(\omega)}{d\omega}';
    case 'Convolution'
        eq='h(t)\circledast x(t)\longleftrightarrow H(\omega)X(\omega)';
    case 'Multiplication'
        eq='x(t)\cdot p(t)\longleftrightarrow \frac{1}{2\pi}X(\omega)\circledast P(\omega)';
    case 'Relation de Parseval'
        eq='\int_{-\infty}^{\infty}|x(t)|^2dt\longleftrightarrow \frac{1}{2\pi}\int_{-\infty}^{\infty}|X(\omega)|^2d\omega';
    case 'Rectangle'
        eq='\Pi_\tau(t)=\left\{\begin{array}{ll}1&|t|<\frac{\tau}{2}\\0&|t|>\frac{\tau}{2}\end{array}\right.\longleftrightarrow \tau\,\mathrm{sinc}\left(\frac{\omega\tau}{2}\right)';
    case 'Triangle'
        eq='\Lambda_\tau(t)=\left\{\begin{array}{ll}-\frac{2}{\tau}t+1&0<t<\frac{\tau}{2}\\\frac{2}{\tau}t+1&-\frac{\tau}{2}<t<0\end{array}\right.\longleftrightarrow \frac{\tau}{2}\mathrm{sinc}^2\left(\frac{\omega\tau}{4}\right)';
    case 'Sinc'
        eq='\frac{\omega_b}{2\pi}\mathrm{sinc}\left(\frac{\omega_b t}{2}\right)\longleftrightarrow \Pi_{\omega_b}(\omega)=\left\{\begin{array}{ll}1&|\omega|<\frac{\omega_b}{2}\\0&|\omega|>\frac{\omega_b}{2}\end{array}\right.';
    case 'Dirac'
        eq='\delta(t)\longleftrightarrow 1,\quad\forall\omega';
    case 'Dirac décalé'
        eq='\delta(t-t_0)\longleftrightarrow e^{-j\omega t_0}';
    case 'Échelon'
        eq='u(t)\longleftrightarrow \frac{1}{j\omega}+\pi\delta(\omega)';
    case 'Exponentielles causales'
        eq='e^{-at}u(t),\quad a>0\longleftrightarrow \frac{1}{a+j\omega}';
    case 'Exponentielle causale pondérée par t'
        eq='te^{-at}u(t),\quad a>0\longleftrightarrow \frac{1}{(a+j\omega)^2}';
    case 'Signal périodique'
        eq='\sum_{n=-\infty}^{\infty}F_n e^{jn\omega_0t}\longleftrightarrow 2\pi\sum_{n=-\infty}^{\infty}F_n\delta(\omega-n\omega_0),\quad F_n=\frac{1}{T}X(n\omega_0)';
    case 'Train d’impulsion'
        eq='\sum_{n=-\infty}^{\infty}\delta(t-nT)\longleftrightarrow \omega_0\sum_{n=-\infty}^{\infty}\delta(\omega-n\omega_0)';
    case 'Sinus'
        eq='\sin(\omega_0t)\longleftrightarrow \frac{\pi}{j}[\delta(\omega-\omega_0)-\delta(\omega+\omega_0)]';
    case 'Exponentielle complexe'
        eq='e^{j\omega_0t}\longleftrightarrow 2\pi\delta(\omega-\omega_0)';
    case 'Cosinus'
        eq='\cos(\omega_0t)\longleftrightarrow \pi[\delta(\omega-\omega_0)+\delta(\omega+\omega_0)]';
    otherwise
        error('Paire de Fourier inconnue : %s',nom);
end
end

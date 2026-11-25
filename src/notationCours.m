function eq=notationCours(eq)
% Conserver la syntaxe de saisie dans le presse-papiers et composer les formules à l’écran.
eq=strrep(eq,'\operatorname{','\mathrm{');
eq=strrep(eq,'\mathrm{heaviside}','u');
eq=strrep(eq,'\mathrm{dirac}','\delta');
% Le moteur LaTeX de l'interface lit le caractère mais pas la commande.
eq=strrep(eq,'\circledast','\;⊛\;');
eq=strrep(eq,'1{}\mathrm{i}','j');
eq=strrep(eq,'+-','-');
end

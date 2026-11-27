function eq=notationCours(eq)
% Conserver la syntaxe de saisie dans le presse-papiers et composer les formules à l’écran.
eq=strrep(eq,'\operatorname{','\mathrm{');
eq=strrep(eq,'\mathrm{heaviside}','u');
eq=strrep(eq,'\mathrm{dirac}','\delta');
% Le moteur LaTeX de l'interface lit le caractère mais pas la commande.
eq=strrep(eq,'\circledast','\;⊛\;');
eq=strrep(eq,'1{}\mathrm{i}','j');
eq=strrep(eq,'{}\mathrm{i}','j');
eq=strrep(eq,'\mathrm{i}','j');
eq=strrep(eq,'+-','-');
if ~contains(eq,'\appDecimal'), return; end
% Les chaînes d’égalités deviennent approximatives au voisinage d’une valeur arrondie.
[first,last]=regexp(eq,'\\(?:quad|qquad|longmapsto|longleftrightarrow)\>');
starts=[1 last+1]; stops=[first-1 numel(eq)];
for k=numel(starts):-1:1
    part=eq(starts(k):stops(k));
    depth=cumsum((part=='{')-(part=='}'));
    equal=find(part=='=' & depth==0);
    boundaries=[0 equal numel(part)+1];
    for j=numel(equal):-1:1
        sides=part(boundaries(j)+1:boundaries(j+2)-1);
        if contains(sides,'\appDecimal')
            part=[part(1:equal(j)-1) '\approx ' part(equal(j)+1:end)]; %#ok<AGROW>
        end
    end
    eq=[eq(1:starts(k)-1) part eq(stops(k)+1:end)];
end
eq=regexprep(eq,'\\appDecimal\{((?:[^{}]|\{[^{}]*\})*)\}','$1');
end

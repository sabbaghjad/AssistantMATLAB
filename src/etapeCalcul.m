function rows=etapeCalcul(titre,proprietes,parametres,applications)
% Un bloc par propriété. Le rendu numérote les blocs après assemblage.
rows={{'title',titre}};
for equation=[proprietes parametres applications]
    rows{end+1}={'eq',equation{1}}; %#ok<AGROW>
end
end

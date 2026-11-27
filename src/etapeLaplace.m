function rows=etapeLaplace(id,parameters,applications)
persistent C
if isempty(C), C=catalogueLaplace; end
entry=C(strcmp({C.id},id));
pair=[entry.temps '\longleftrightarrow ' entry.transformee ',\quad ' entry.rdc];
rows=etapeCalcul(entry.titre,{pair},parameters,applications);
end

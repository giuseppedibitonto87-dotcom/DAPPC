clear; close all; clc;

%% === Parametri ===
step = 'b';
path = 'C:\Users\sebas\Documents\MATLAB\DAPPC\dataset_weaning.xlsx';
sheetName = sprintf('DATASET_Step3%s', step);
gridSize = 15;
initNeighbor = 2;

%% === Cartelle Output ===
cartella_clusters = 'clusters'; if ~exist(cartella_clusters, 'dir'), mkdir(cartella_clusters); end
cartella_somNets = 'somNets'; if ~exist(cartella_somNets, 'dir'), mkdir(cartella_somNets); end
cartella_dendro = sprintf('dendrograms_Step3%s', step); if ~exist(cartella_dendro, 'dir'), mkdir(cartella_dendro); end
cartella_somInit = sprintf('somNet_Step3%s', step);     if ~exist(cartella_somInit, 'dir'), mkdir(cartella_somInit); end
cartella_somFinal = sprintf('SOM_clusters_Step3%s', step); if ~exist(cartella_somFinal, 'dir'), mkdir(cartella_somFinal); end
cartella_TagliMult = sprintf('Dendrogram_TM_Step3%s', step); if ~exist(cartella_TagliMult, 'dir'), mkdir(cartella_TagliMult); end

%% === Caricamento e normalizzazione ===
dataset = readtable(path, 'Sheet', sheetName);
fprintf('Dataset: %d righe, %d colonne. Missing: %d\n', ...
    size(dataset,1), size(dataset,2), sum(ismissing(dataset),"all"));

featureNames = dataset.Properties.VariableNames;
featureNames(ismember(featureNames, {'class', 'subject_id', 'stay_id', 'ICU'})) = [];
features = dataset{:, featureNames};
normFeatures = normalize(features);

%% === Train SOM ===
somNet = selforgmap([gridSize gridSize], 'initNeighbor', initNeighbor);
somNet = train(somNet, normFeatures');
weights = somNet.IW{1,1};
Z = linkage(weights, 'complete', 'cityblock');

figure;
[H,~,~] = dendrogram(Z, 0);
title(sprintf('Dendrogramma SOM - n = %d, InitNeighbor = %d', gridSize, initNeighbor));
xlabel('Neuroni'); ylabel('Distanza');

disp('Clicca sull\altezza del dendrogramma per definire la soglia di taglio...');
[~, y_cut] = ginput(1);
y_cut = round(y_cut, 2);

% Dendrogramma con cluster colorati
figure;
[Hc, T, outperm] = dendrogram(Z, 0, 'ColorThreshold', y_cut);
hold on;
line([0, size(weights, 1)], [y_cut y_cut], 'Color', 'r', 'LineStyle', '--');
title(sprintf('Dendrogramma con Cluster - n = %d, InitNeighbor = %d', gridSize, initNeighbor));
xlabel('Neuroni'); ylabel('Distanza');
saveas(gcf, fullfile(cartella_dendro, sprintf('Dendrogram_Clusters_n%d_Init%d.png', gridSize, initNeighbor)));

clusters = cluster(Z, 'cutoff', y_cut, 'criterion', 'distance');
numClusters = length(unique(clusters));

%% === SOM - Sample hits ===
figure;
plotsomhits(somNet, normFeatures');
title(sprintf('SOM Iniziale - n = %d, InitNeighbor = %d', gridSize, initNeighbor));
% Salva SOM iniziale (Sample hits)
saveas(gcf, fullfile(cartella_somInit, sprintf('SOM_Iniziale_n%d_Init%d.png', gridSize, initNeighbor)));


%% === SOM - Cluster Colorati + Numero vittorie ===
% Calcolo numero di vittorie
winners = vec2ind(somNet(normFeatures'));
counts = histcounts(winners, 1:(gridSize^2 + 1));

% Plotta SOM colorata per cluster
figure;
plot_som_clusters(clusters, gridSize, numClusters);

% Aggiunge numero vittorie al centro degli esagoni
hold on;
for i = 1:length(clusters)
    row = ceil(i / gridSize);
    col = mod(i-1, gridSize) + 1;

    x_center = (col - 1) + 0.5 * mod(row, 2);
    y_center = (row - 1) * sqrt(3) / 2;

    if mod(row,2) == 1
        x_center = x_center - 0.5;
    else
        x_center = x_center + 0.5;
    end

    text(x_center, y_center, num2str(counts(i)), ...
        'FontSize', 10, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
end

title(sprintf('SOM Finale - Cluster (%d) con numero vittorie', numClusters));
axis equal off;

%% === Assegnazione cluster ai pazienti ===
patientClusters = clusters(winners);

%% === Stampa dettagli cluster ===
for i = 1:numClusters
    idx = find(clusters == i);
    fprintf('Cluster %d: neuroni = %s\n', i, mat2str(idx'));
    fprintf('            vittorie = %s\n\n', mat2str(counts(idx)));
end

%% === Fase opzionale: Suddivisione cluster non contigui ===
finalClusters = clusters; % Inizialmente sono gli stessi

t = 1 ;

while true
    answer = input('Vuoi dividere manualmente un cluster non contiguo? (s/n): ', 's');
    if lower(answer) ~= 's'
        break;
    end

    clusterToSplit = input('Inserisci il numero del cluster da suddividere: ');
    neuronsToSplit = find(finalClusters == clusterToSplit);

    if isempty(neuronsToSplit)
        disp('Cluster non valido.');
        continue;
    end

    % Clustering locale solo sui neuroni selezionati
    weightsSub = weights(neuronsToSplit, :);
    Z_sub = linkage(weightsSub, 'complete', 'cityblock');

    figure;
    dendrogram(Z_sub, 0);
    title(sprintf('Dendrogramma del cluster %d', clusterToSplit));
    disp('Clicca sull\altezza desiderata per il taglio del cluster.');
    [~, y_cut_sub] = ginput(1);
    y_cut_sub = round(y_cut_sub, 2);

    % === Nuova suddivisione ===
    subClusters = cluster(Z_sub, 'cutoff', y_cut_sub, 'criterion', 'distance');
    numSubClusters = max(subClusters);

    saveas(gcf, fullfile(cartella_TagliMult, sprintf('Dendrogram_TM_n%d_Init%d_Nt%d.png', gridSize, initNeighbor, t)));
    
    % Rimuove il cluster da dividere
    mask = finalClusters > clusterToSplit;
    finalClusters(finalClusters == clusterToSplit) = -1; % temporaneamente -1
    finalClusters(mask) = finalClusters(mask) - 1;
    
    % Aggiorna counts (rimuove il cluster originale)
    counts = [counts(1:clusterToSplit-1), counts(clusterToSplit+1:end)];
    
    % Ricodifica i nuovi cluster in posizioni corrette
    newClusterStart = max(finalClusters) + 1;
    for iSub = 1:numSubClusters
        idx = neuronsToSplit(subClusters == iSub);
        finalClusters(idx) = newClusterStart;
        % Calcola vittorie dei nuovi neuroni
        counts = [counts, sum(ismember(winners, idx))];
        newClusterStart = newClusterStart + 1;
    end


    % === Visualizzazione aggiornata ===
    figure;
    plot_som_clusters(finalClusters, gridSize, max(finalClusters));

    hold on;
    for i = 1:length(finalClusters)
        row = ceil(i / gridSize);
        col = mod(i-1, gridSize) + 1;

        x_center = (col - 1) + 0.5 * mod(row, 2);
        y_center = (row - 1) * sqrt(3) / 2;

        if mod(row,2) == 1
            x_center = x_center - 0.5;
        else
            x_center = x_center + 0.5;
        end

        text(x_center, y_center, num2str(counts(i)), ...
            'FontSize', 8, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
    end
    title('SOM aggiornata dopo suddivisione cluster');
    axis equal off;

    % Stampa aggiornamento
    fprintf('STATO AGGIORNATO DEI CLUSTER:\n');
    for i = 1:max(finalClusters)
        idx = find(finalClusters == i);
        fprintf('Cluster %d: neuroni = %s\n', i, mat2str(idx'));
        fprintf('            vittorie = %s\n\n', mat2str(counts(idx)));
    end

    t = t+1;
end

pause

% Salva i cluster e la SOM finale colorata con i cluster
saveas(gcf, fullfile(cartella_somFinal, sprintf('SOM_Finale_Clusters_n%d_Init%d.png', gridSize, initNeighbor)));

% Salva la rete SOM finale in un file MAT
save(fullfile(cartella_somNets, sprintf('somNet_Step3%s_n%d_Init%d.mat', step, gridSize, initNeighbor)), 'somNet');

% Salva il vettore con gli indici dei cluster dei pazienti in un file MAT
patientClusters = finalClusters(winners);
save(fullfile(cartella_clusters, sprintf('Clusters_Step3%s_n%d_Init%d.mat', step, gridSize, initNeighbor)), 'patientClusters');
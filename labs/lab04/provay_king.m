clear; close all; clc;

% Carica il dataset
path = "C:\Users\eduar\Desktop\Nuova cartella (2)\dataset_weaning_final.xlsx";
dataset = readtable(path, 'Sheet', 'DATASET_Step3d');

IDs = dataset(:,1:3);
class = dataset(:,end);
inputFeatures = dataset(:,4:end-1);

% Normalizza tutte le feature in anticipo
[inputFeaturesArray, muAll, sigmaAll] = normalize(table2array(inputFeatures));
normalizedInputFeatures = array2table(inputFeaturesArray, 'VariableNames', inputFeatures.Properties.VariableNames);

% Salva i parametri globali (opzionale)
save("global_norm_params.mat", 'muAll', 'sigmaAll');

% Carica i cluster
path = "C:\Users\eduar\Desktop\Nuova cartella (2)\Clusters_Step3d_n10_Init1.mat";
patientClustIDs = load(path).patientClusters;

% Cluster da analizzare
clustNum =  [10  9   6   5   11];
iter =      [19  8   9   13  15];

% Per ogni cluster
for i = 1:5
    % Carica le feature selezionate
    path = sprintf("C:\\Users\\eduar\\Desktop\\Nuova cartella\\0%d - cluster%d\\selected_features_iter%d.mat", ...
                   i, clustNum(i), iter(i));
    varIdxVect = load(path).Sf;

    selectedFeatures = normalizedInputFeatures(:, varIdxVect);  % <-- Usa versioni normalizzate

    % Estrai i dati del cluster corrente
    patienIDs = find(patientClustIDs == clustNum(i));
    clusterFeatures = selectedFeatures(patienIDs, :);
    clusterClasses = class(patienIDs, :);

    % Salva i parametri di normalizzazione specifici per questo sottoinsieme
    mu = muAll(varIdxVect);
    sigma = sigmaAll(varIdxVect);
    save(sprintf("norm_params_cluster%d.mat", clustNum(i)), 'mu', 'sigma');

    % Indici per ciascuna classe
    idxClass0 = find(clusterClasses.class == 0);
    idxClass1 = find(clusterClasses.class == 1);

    % Salta il cluster se ha solo una classe
    if isempty(idxClass0) || isempty(idxClass1)
        fprintf("Cluster %d: SALTATO (contiene solo una classe)\n", clustNum(i));
        continue;
    end

    % Crea dendrogramma per CLASSE 0
    featClass0 = table2array(clusterFeatures(idxClass0, :));
    if size(featClass0, 1) >= 5
        Z0 = linkage(pdist(featClass0, 'cityblock'), 'complete');
        fig0 = figure('Name', sprintf("Dendrogramma Cluster %d - Classe 0", clustNum(i)));
        dendrogram(Z0, 0);
        xlabel('Neuroni'); ylabel('Distanza');
        title(sprintf("Cluster %d - Classe 0", clustNum(i)));

        disp('Clicca la soglia per Classe 0...');
        [~, y_cut0] = ginput(1); y_cut0 = round(y_cut0, 2);
        hold on; xLimits = xlim;
        line(xLimits, [y_cut0 y_cut0], 'Color', 'r', 'LineStyle', '--', 'LineWidth', 2);
        hold off;

        exportgraphics(fig0, sprintf("dendrogramma_cluster%d_classe0.png", clustNum(i)));

        clusters0 = cluster(Z0, 'cutoff', y_cut0, 'criterion', 'distance');
        clusterCentroids0 = {};
        validClusterIDs0 = [];
        u0 = unique(clusters0);
        for k = 1:length(u0)
            idx = find(clusters0 == u0(k));
            if numel(idx) > 1
                clusterCentroids0{end+1} = mean(featClass0(idx, :), 1);
                validClusterIDs0(end+1) = u0(k);
            end
        end
        save(sprintf("centroidi_cluster%d_classe0.mat", clustNum(i)), 'clusterCentroids0', 'validClusterIDs0');
    end

    % Crea dendrogramma per CLASSE 1
    featClass1 = table2array(clusterFeatures(idxClass1, :));
    if size(featClass1, 1) >= 5
        Z1 = linkage(pdist(featClass1, 'cityblock'), 'complete');
        fig1 = figure('Name', sprintf("Dendrogramma Cluster %d - Classe 1", clustNum(i)));
        dendrogram(Z1, 0);
        xlabel('Neuroni'); ylabel('Distanza');
        title(sprintf("Cluster %d - Classe 1", clustNum(i)));

        disp('Clicca la soglia per Classe 1...');
        [~, y_cut1] = ginput(1); y_cut1 = round(y_cut1, 2);
        hold on; xLimits = xlim;
        line(xLimits, [y_cut1 y_cut1], 'Color', 'r', 'LineStyle', '--', 'LineWidth', 2);
        hold off;

        exportgraphics(fig1, sprintf("dendrogramma_cluster%d_classe1.png", clustNum(i)));

        clusters1 = cluster(Z1, 'cutoff', y_cut1, 'criterion', 'distance');
        clusterCentroids1 = {};
        validClusterIDs1 = [];
        u1 = unique(clusters1);
        for k = 1:length(u1)
            idx = find(clusters1 == u1(k));
            if numel(idx) > 1
                clusterCentroids1{end+1} = mean(featClass1(idx, :), 1);
                validClusterIDs1(end+1) = u1(k);
            end
        end
        save(sprintf("centroidi_cluster%d_classe1.mat", clustNum(i)), 'clusterCentroids1', 'validClusterIDs1');
    end
end

% Denormalizza i centroidi (se necessario)
for i = 1:5
    % Carica i parametri di normalizzazione
    load(sprintf("norm_params_cluster%d.mat", clustNum(i)), 'mu', 'sigma');
    
    % Carica i centroidi di ciascuna classe
    load(sprintf("centroidi_cluster%d_classe0.mat", clustNum(i)), 'clusterCentroids0');
    load(sprintf("centroidi_cluster%d_classe1.mat", clustNum(i)), 'clusterCentroids1');
    
    % Denormalizza i centroidi
    if exist('clusterCentroids0', 'var')
        for j = 1:length(clusterCentroids0)
            clusterCentroids0{j} = clusterCentroids0{j} .* sigma + mu;
        end
    end
    if exist('clusterCentroids1', 'var')
        for j = 1:length(clusterCentroids1)
            clusterCentroids1{j} = clusterCentroids1{j} .* sigma + mu;
        end
    end
    
    % Salva i centroidi denormalizzati
    save(sprintf("denormalized_centroidi_cluster%d_classe0.mat", clustNum(i)), 'clusterCentroids0');
    save(sprintf("denormalized_centroidi_cluster%d_classe1.mat", clustNum(i)), 'clusterCentroids1');
end

clear; close all; clc;

cartella_dendro = 'dendrograms'; if ~exist(cartella_dendro, 'dir'), mkdir(cartella_dendro); end

% accede al dataset
path = 'C:\Users\sebas\Documents\MATLAB\DAPPC\dataset_weaning_final.xlsx';
dataset = readtable(path, 'Sheet', 'DATASET_Step3d');

IDs = dataset(:,1:3);
class = dataset(:,end);
inputFeatures = dataset(:,4:end-1);
[inputFeatures, mu, sigma] = normalize(inputFeatures);

% recupera il vettore degli indici dei cluster
path = 'C:\Users\sebas\Documents\MATLAB\DAPPC\LAB2\clusters\Clusters_Step3d_n10_Init1.mat';
patientClustIDs = load(path).patientClusters;

% 
clustNum =  [10  9   6   5   11];
iter =      [19  8   9   13  15];

for i = 1:5
    path = sprintf(['C:\\Users\\sebas\\Documents\\MATLAB\\DAPPC\\LAB3\\' ...
        '0%d - cluster%d\\selected_features_iter%d.mat'], i, clustNum(i), iter(i));
    varIdxVect = load(path).Sf; % Sf è il vettore delle feat. selezionate

    selectedFeatures = inputFeatures(:,varIdxVect); % prende le sole feat. selezionate dal ACO

    % prende solo i pazienti del cluster in oggetto
    patienIDs = find(patientClustIDs == clustNum(i));
    clusterFeatures = selectedFeatures(patienIDs,:);
    clusterIDs = IDs(patienIDs,:);
    clusterClasses = class(patienIDs,:);

    class0_idx = find(clusterClasses.class == 0);
    class1_idx = find(clusterClasses.class == 1);

    featClass0 = clusterFeatures(class0_idx,:);
    featClass1 = clusterFeatures(class1_idx,:);
    features = {featClass0, featClass1};

    %% create dendrograms
    for classN = 0:1
        distance = pdist(table2array(features{classN+1}), 'cityblock');
        Z = linkage(distance, 'complete');
        
        figure(1);
        [H,~,~] = dendrogram(Z, 0);
        xlabel('Neuroni'); ylabel('Distanza');
    
        disp("Clicca sull'altezza del dendrogramma per definire la soglia di taglio...");
        [~, y_cut] = ginput(1);
        y_cut = round(y_cut, 2);
    
        dend = figure(2);
        dendrogram(Z, 0, 'ColorThreshold', y_cut);
        hold on;
        line(xlim, [y_cut y_cut], 'Color', 'r', 'LineStyle', '--');
        xlabel('Neuroni'); ylabel('Distanza');
        saveas(dend, fullfile(cartella_dendro, sprintf('Dendrogram_Cluster%d_Class%d.png', clustNum(i), classN)));

        clusters = cluster(Z, 'cutoff', y_cut, 'criterion', 'distance');
        % clusters è il vettore degli ID della divisione degli elementi della classe del cluster

        validClusters = unique(clusters);
        
        centroids = zeros(length(validClusters), size(features{classN+1}, 2)+1);
        validIdx = 0;
        
        for c = validClusters'
            validIdx = validIdx + 1;
            cluster_points = table2array(features{classN+1}(clusters == c, :));
            centroids(validIdx, 1:end-1) = mean(cluster_points, 1);
            centroids(validIdx, end) = size(table2array(features{classN+1}(clusters == c, :)), 1);
        end
        centroids(:,1:end-1) = centroids(:,1:end-1) .* sigma{1,varIdxVect} + mu{1,varIdxVect};

        labels = features{classN+1}.Properties.VariableNames;
        labels{end+1} = 'cluster_elementsN';
        centroids = array2table(centroids, 'VariableNames', labels);

        save(sprintf('centroidCluster%d_Class%d', clustNum(i), classN), "centroids");

        close all;
    end
end
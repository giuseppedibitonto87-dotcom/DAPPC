clear;
close all; 
clc;

% Lista delle cartelle Step_3x
stepFolders = {'Step_3a', 'Step_3b', 'Step_3c', 'Step_3d'};

for s = 1:length(stepFolders)
    stepPath = stepFolders{s};
    clusterFolder = fullfile(stepPath, 'clusters');

    if ~isfolder(clusterFolder)
        fprintf('Cartella non trovata: %s\n', clusterFolder);
        continue;
    end

    % Crea cartella per salvare i plot
    plotFolder = fullfile(stepPath, 'cluster_plots');
    if ~exist(plotFolder, 'dir')
        mkdir(plotFolder);
    end

    % Lista dei file .mat all'interno della cartella clusters
    clusterFiles = dir(fullfile(clusterFolder, '*.mat'));

    fprintf('\n📂 Analisi cartella: %s\n', clusterFolder);

    for i = 1:length(clusterFiles)
        filePath = fullfile(clusterFolder, clusterFiles(i).name);
        data = load(filePath);

        if isfield(data, 'patientClusters')
            patientClusters = data.patientClusters;

            % Calcolo dimensioni cluster
            clusterIDs = unique(patientClusters);
            numClusters = length(clusterIDs);
            clusterSizes = zeros(numClusters, 1);

            for k = 1:numClusters
                clusterSizes(k) = sum(patientClusters == clusterIDs(k));
            end

            % Statistiche descrittive
            minSize = min(clusterSizes);
            maxSize = max(clusterSizes);
            medSize = median(clusterSizes);

            % Output testuale
            fprintf('📄 %s\n', clusterFiles(i).name);
            fprintf('   ➤ Cluster: %d | Min: %d | Max: %d | Mediana: %.2f\n', ...
                numClusters, minSize, maxSize, medSize);

            % Plot bar chart
            figure('Visible','off');  % Non mostrare le figure a schermo
            bar(clusterSizes, 'FaceColor', [0.2 0.5 0.8]);
            title(sprintf('Distribuzione cluster\n%s', clusterFiles(i).name), 'Interpreter', 'none');
            xlabel('Indice del cluster');
            ylabel('Numero di elementi');
            grid on;

            % Salva immagine
            [~, fileBaseName, ~] = fileparts(clusterFiles(i).name);
            saveas(gcf, fullfile(plotFolder, [fileBaseName '_bar.png']));
            close; % Chiudi la figura dopo averla salvata

        else
            fprintf('⚠️  Variabile "patientClusters" mancante in %s\n', clusterFiles(i).name);
        end
    end
end


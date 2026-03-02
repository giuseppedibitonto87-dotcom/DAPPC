%-------------------------------------------------------------------%
%               DECISION AID FOR PERSONALIZED PATIENT CARE          %
%                  LAB 01 PART 2 - DATASET PREPARATION              %
%-------------------------------------------------------------------%
% Author: Alessandra Introvaia - alessandra.introvaia@polito.it     %
% Creation date: 17/03/2025                                         %
% Last modification: 20/03/2025 (AI)                                %
%-------------------------------------------------------------------%
% This script loads a dataset from an Excel sheet and performs      %
% missing data imputation.                                          %
% The script updates the Excel sheet with the completed dataset.    %
%-------------------------------------------------------------------%
% Parameter to be specified:                                        %
% - path: file path of the Excel FILE (.xlsx)                       %
%-------------------------------------------------------------------%

clear 
close all
clc

%% Dataset Loading

% Specify the path of the Excel sheet
path = "/Users/utente/Desktop/DAPPC LAB/dataset_weaning.xlsx";
% Read the Excel sheet
dataset = readtable(path, 'Sheet', "DATASET_V1");
fprintf('Original dataset: %d rows, %d columns. Total missing values: %d \n', size(dataset,1), size(dataset,2), sum(ismissing(dataset),"all"));

%% Dataset organization for imputation
% in this section the ID of the rows and the class are extracted from the
% dataset so in the dataset only the input features are mantained

IDs = dataset(:,1:3);
class = dataset(:,end);
inputFeatures = dataset(:,4:end-1);
% Identify which features contain missing values and how many
missingValues = array2table(sum(ismissing(inputFeatures),1), 'VariableNames', inputFeatures.Properties.VariableNames);
% Keep only columns with missing values greater than 0
missingValues = missingValues(:, missingValues{1,:} > 0);

%% Imputation with clustering with all patients

% Helpful functions: 
% - linkage: Compute the agglomerative hierarchical cluster tree 
% - dendrogram: Allow to visualize the cluster tree (set P = 0)
% - cluster: Construct agglomerative clusters from a cluster tree (set the
%   'MaxClust' or the 'Cutoff' parameter)
% - pdist2: Compute distances between matrices (set the 'Distance' 
%   parameter to 'cityblock' for L1, to 'chebychev' for Linf). Otherwise
%   you can use the function pdist to compute the distances between a
%   vector and a matrix

% Applica Min-Max Scaling
mins = min(inputFeatures{:, :}, [], 'omitnan'); % omitnan evita che i valori NaN vengano considerati nell'individuazione del min
maxs = max(inputFeatures{:, :}, [], 'omitnan'); % omitnan evita che i valori NaN vengano considerati nell'individuazione del max

scaledFeatures = (inputFeatures{:, :} - mins) ./ (maxs - mins);

% Sostituisci le feature normalizzate nel dataset così che ora le
% inputFeatures abbiano un range [0 - 1]
inputFeatures{:, :} = scaledFeatures;

% Identifica i pazienti con almeno un valore mancante
missingRows = any(ismissing(inputFeatures), 2); % ismissing(inputFeatures) restituisce una matrice logica (true/false) dove true indica un valore mancante
% any(..., 2) controlla lungo le righe e restituisce true se almeno una
% feature nella riga è NaN
numMissingPatients = sum(missingRows); % conta il numero di pazienti che hanno almeno un valore mancante
fprintf('Patients with missing values: %d\n', numMissingPatients);

% Conta i valori mancanti per feature
missingValuesPerFeature = sum(ismissing(inputFeatures), 1); % conta i valorimancanti per ogni colonna (feature) per capire quali variabili possono essere usate nel clustering

% Seleziona le feature senza valori mancanti
featuresWithoutMV = inputFeatures.Properties.VariableNames(missingValuesPerFeature == 0); % contiene i nomi delle feature senza valori mancanti
% Queste feature ci serovno per calcolare le distanze tra i pazienti senza
% interferenze date dai NaN
fprintf('Features without missing values: %d\n', numel(featuresWithoutMV));

% Crea il dataset ridotto (TRS) senza missing values
TRS = inputFeatures(~missingRows, :);

% Estrai i pazienti con valori mancanti
patientsWithMV = inputFeatures(missingRows, :); % contiene i pazienti da imputare

fprintf('TRS size: %d patients, %d features\n', size(TRS,1), size(TRS,2));
fprintf('Patients with missing values: %d\n', size(patientsWithMV,1));

TRS_matrix = table2array(TRS); % Converti la tabella in matrice numerica perchè pdist() e linkage() lavorano con matrici, inizialmente TRS è una tabella

% Calcola la distanza usando la metrica L1 (Cityblock) tra ogni coppia di pazienti
distance = pdist(TRS_matrix, 'cityblock'); 

% Crea il linkage usando il metodo 'complete' (distanza massima tra punti del cluster)
Z = linkage(distance, 'complete');


% Visualizza il dendrogramma per tutti i pazienti del TRS
figure;
dendrogram(Z, 0);
title('Dendrogramma - TRS (tutte le classi)');
xlabel('Indice paziente');
ylabel('Distanza (cityblock)');

% Selezione interattiva del cutoff naturale
disp('Clicca sull''altezza del dendrogramma dove vuoi tagliare (max 20 cluster consigliati)...');
[~, y_cut] = ginput(1);
y_cut = round(y_cut, 2); % arrotonda per chiarezza

% Visualizzazione del taglio scelto
figure;
[H, T] = dendrogram(Z, 0, 'ColorThreshold', y_cut);
hold on;
line([0, size(Z,1)], [y_cut, y_cut], 'Color', 'r', 'LineStyle', '--');
title(sprintf('TRS - Taglio selezionato a %.2f', y_cut));
xlabel('Indice paziente');
ylabel('Distanza');


% Forma i cluster in base al taglio selezionato
clusters_TRS = cluster(Z, 'cutoff', y_cut, 'criterion', 'distance');
numClusters = max(clusters_TRS);
fprintf('Numero di cluster identificati: %d (cutoff %.2f)\n', numClusters, y_cut);


% Posiziona testo nella figura sotto il grafico
annotation('textbox', [0.15, 0.01, 0.8, 0.05], ...
    'String', sprintf('Numero totale di cluster identificati: %d', ...
    numClusters), ...
    'EdgeColor', 'none', 'FontSize', 10, 'HorizontalAlignment', 'center');

% ora calcoliamo la media di ogni feature per ogni cluster --> otteniamo i
% centroidi

% Calcola i centroidi per ogni cluster
centroids = zeros(numClusters, width(TRS)); % creiamo una matrice vuota dove ogni riga sarà un centroide
for i = 1:numClusters
    centroids(i, :) = mean(TRS_matrix(clusters_TRS == i, :), 1);
end

saveas(gcf, 'Dendrogram_TRS.png');

% ciclo for utilizato perchè per ogni cluster calcoliamo la media delle
% feature per determinare il centroide

% passiamo ora all'imputazione dei valori mancanti

% Copia i dati per l'imputazione
patientsWithMV_imputed = patientsWithMV;

for i = 1:height(patientsWithMV)
    patient = table2array(patientsWithMV(i, :)); % Converti in array
    missingMask = isnan(patient); % Identifica le feature mancanti

    % Usa solo le feature senza MV per calcolare la distanza
    validFeatures = ismember(inputFeatures.Properties.VariableNames, featuresWithoutMV);
    patientValid = patient(validFeatures);
    centroidsValid = centroids(:, validFeatures);

    % Calcola la distanza tra il paziente e i centroidi
    distances = pdist2(patientValid, centroidsValid, 'cityblock');
    [~, clusterIdx] = min(distances);

    % Imputa ogni valore mancante con la media del cluster assegnato
    for j = find(missingMask)
        clusterData = TRS_matrix(clusters_TRS == clusterIdx, j);
        patientsWithMV_imputed{i,j} = mean(clusterData, 'omitnan');
    end
end

% ora combiniamo TRS e pazienti imputati e poi de-normalizziamo i dati

% Combina TRS e pazienti imputati
inputFeaturesComplete = [TRS; patientsWithMV_imputed];

% De-normalizzazione
for i = 1:width(inputFeaturesComplete)
    if maxs(i) ~= mins(i)
        inputFeaturesComplete{:,i} = inputFeaturesComplete{:,i} * (maxs(i) - mins(i)) + mins(i);
    end
end

%% Save the completed dataset

% Re-organize the dataset as the original one
% example: dataset_complete = [IDs, inputFeatures, class];
dataset_complete = [IDs, inputFeaturesComplete, class];

% Save the dataset obtained
fprintf('Completed dataset: %d rows, %d columns. Total missing values: %d \n', size(dataset_complete,1), size(dataset_complete,2), sum(ismissing(dataset_complete),"all"));
writetable(dataset_complete, path, 'Sheet', 'DATASET_Step3c');
disp('Saving completed.')


%% Imputation with clustering separately with patients of class 0 and class 1

% Repeat the operations implemented for STEP3(b) by dividing the patients 
% with respect to class (class 0 and class 1). For each class, 
% perform the imputation based on the hierarchical clustering approach.

% prima dobbiamo dividere i pazienti senza valori mancanti (TRS e quelli
% con MV) in due gruppi, in base alla classe (0 e 1)

% Recupera le etichette di classe dei pazienti in TRS, quindi vuol dire che
% estraiamo le classi solo per i pazienti senza MV
class_TRS = table2array(class(~missingRows, :));

% Indici per classe 1 e 0, indici logici che ci dicono quali pazienti
% appartengono alla classe 1 e alla classe 0
idx_class1 = class_TRS == 1;
idx_class0 = class_TRS == 0;

% Estrai i dati normalizzati per ogni classe
TRS_class1 = TRS(idx_class1, :);
TRS_class0 = TRS(idx_class0, :);

% Separiamo anche i pazienti con MV per classe
patientsWithMV_class1 = patientsWithMV(table2array(class(missingRows, :)) == 1, :);
patientsWithMV_class0 = patientsWithMV(table2array(class(missingRows, :)) == 0, :);

% ora tocca fare il clustering separato per le due classi

% Clustering per Classe 1
if sum(idx_class1) > 1
    TRS1_matrix = table2array(TRS_class1);
    distance1 = pdist(TRS1_matrix, 'cityblock'); % calcola la distanza tra i pazienti
    Z1 = linkage(distance1, 'complete'); % costruisce il dendrogramma
    
    % Dendrogramma per Classe 1 con interazione
    figure;
    dendrogram(Z1, 0);
    title('Dendrogramma - Classe 1');
    xlabel('Indice paziente');
    ylabel('Distanza (cityblock)');
    
    disp('Clicca sull''altezza del dendrogramma (Classe 1) per il taglio naturale...');
    [~, y_cut1] = ginput(1);
    y_cut1 = round(y_cut1, 2);
    
% Visualizzazione del taglio scelto
figure;
[H, T] = dendrogram(Z1, 0, 'ColorThreshold', y_cut1);
hold on;
line([0, size(Z1,1)], [y_cut1, y_cut1], 'Color', 'r', 'LineStyle', '--');
title(sprintf('Classe 1 - Taglio selezionato a %.2f', y_cut1));
xlabel('Indice paziente');
ylabel('Distanza');

    % Clustering basato sul taglio
    clusters_TRS1 = cluster(Z1, 'cutoff', y_cut1, 'criterion', 'distance');
    numClusters1 = max(clusters_TRS1);
    fprintf('Classe 1 - Numero di cluster: %d\n', numClusters1);

% Posiziona testo nella figura sotto il grafico
annotation('textbox', [0.15, 0.01, 0.8, 0.05], ...
    'String', sprintf('Numero totale di cluster identificati: %d', ...
    numClusters1), ...
    'EdgeColor', 'none', 'FontSize', 10, 'HorizontalAlignment', 'center');

    

    % Calcola i centroidi per ogni cluster
    centroids1 = zeros(numClusters1, width(TRS_class1));
    for i = 1:numClusters1
        centroids1(i, :) = mean(TRS1_matrix(clusters_TRS1 == i, :), 1);
    end

    saveas(gcf, 'Dendrogram_Class1.png');

end


% Clustering per Classe 0
if sum(idx_class0) > 1
    TRS0_matrix = table2array(TRS_class0);
    distance0 = pdist(TRS0_matrix, 'cityblock');
    Z0 = linkage(distance0, 'complete');

    % Dendrogramma per Classe 0 con interazione
    figure;
    dendrogram(Z0, 0);
    title('Dendrogramma - Classe 0');
    xlabel('Indice paziente');
    ylabel('Distanza (cityblock)');
    
    disp('Clicca sull''altezza del dendrogramma (Classe 0) per il taglio naturale...');
    [~, y_cut0] = ginput(1);
    y_cut0 = round(y_cut0, 2);
    
% Visualizzazione del taglio scelto
figure;
[H, T] = dendrogram(Z0, 0, 'ColorThreshold', y_cut0);
hold on;
line([0, size(Z0,1)], [y_cut0, y_cut0], 'Color', 'r', 'LineStyle', '--');
title(sprintf('Classe 0 - Taglio selezionato a %.2f', y_cut0));
xlabel('Indice paziente');
ylabel('Distanza');

    % Clustering basato sul taglio
    clusters_TRS0 = cluster(Z0, 'cutoff', y_cut0, 'criterion', 'distance');
    numClusters0 = max(clusters_TRS0);
    fprintf('Classe 0 - Numero di cluster: %d\n', numClusters0);


% Posiziona testo nella figura sotto il grafico
annotation('textbox', [0.15, 0.01, 0.8, 0.05], ...
    'String', sprintf('Numero totale di cluster identificati: %d', ...
    numClusters1), ...
    'EdgeColor', 'none', 'FontSize', 10, 'HorizontalAlignment', 'center');

    

    % Calcola i centroidi per ogni cluster
    centroids0 = zeros(numClusters0, width(TRS_class0));
    for i = 1:numClusters0
        centroids0(i, :) = mean(TRS0_matrix(clusters_TRS0 == i, :), 1);
    end

    saveas(gcf, 'Dendrogram_Class0.png');

end

% ora invece attuiamo l'imputazione dei valori mancanti per entrambe le
% classi

% Imputazione Classe 1
for i = 1:height(patientsWithMV_class1)
    patient = table2array(patientsWithMV_class1(i, :));
    missingMask = isnan(patient); % trova i valori mancanti

    % Calcola la distanza dai centroidi del cluster
    validFeatures = ~missingMask;
    distances = pdist2(patient(validFeatures), centroids1(:, validFeatures), 'cityblock'); % calcolo della distanza tra il paziente e i centroidi della stessa classe
    [~, clusterIdx] = min(distances); % assegniamo il paziente al cluster più vicino

    % Imputa i valori mancanti con la media del cluster
    for j = find(missingMask) % sostituiamo i valori mancanti con la media del cluster
        clusterData = TRS1_matrix(clusters_TRS1 == clusterIdx, j);
        patientsWithMV_class1{i,j} = mean(clusterData, 'omitnan');
    end
end

% Imputazione Classe 0
for i = 1:height(patientsWithMV_class0)
    patient = table2array(patientsWithMV_class0(i, :));
    missingMask = isnan(patient);

    % Calcola la distanza dai centroidi del cluster
    validFeatures = ~missingMask;
    distances = pdist2(patient(validFeatures), centroids0(:, validFeatures), 'cityblock');
    [~, clusterIdx] = min(distances);

    % Imputa i valori mancanti con la media del cluster
    for j = find(missingMask)
        clusterData = TRS0_matrix(clusters_TRS0 == clusterIdx, j);
        patientsWithMV_class0{i,j} = mean(clusterData, 'omitnan');
    end
end

% de-normalizziamo i dati

% Combina i dati imputati con quelli senza MV
inputFeaturesComplete_class1 = [TRS_class1; patientsWithMV_class1];
inputFeaturesComplete_class0 = [TRS_class0; patientsWithMV_class0];

% Uniamo Classe 0 e Classe 1
inputFeaturesComplete = [inputFeaturesComplete_class0; inputFeaturesComplete_class1];

% De-normalizzazione
for i = 1:width(inputFeaturesComplete)
    if maxs(i) ~= mins(i)
        inputFeaturesComplete{:,i} = inputFeaturesComplete{:,i} * (maxs(i) - mins(i)) + mins(i);
    end
end

%% Save the completed dataset

% Re-organize the dataset as the original one
% example: dataset_complete = [IDs, inputFeatures, class];
dataset_complete = [IDs, inputFeaturesComplete, class];

% Save the dataset obtained
fprintf('Completed dataset: %d rows, %d columns. Total missing values: %d \n', size(dataset_complete,1), size(dataset_complete,2), sum(ismissing(dataset_complete),"all"));
writetable(dataset_complete, path, 'Sheet', 'DATASET_Step3d');
disp('Saving completed.')

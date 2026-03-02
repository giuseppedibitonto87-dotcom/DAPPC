clear; close all; clc;


%% selected cluster 
numClust = 10; % numero del cluster
order = 1; % ordine del cluster
rep = 19; % ripetizione scelta

% accede al dataset
path = '/Users/utente/Desktop/DAPPC LAB/dataset_weaning_final.xlsx';
dataset = readtable(path, 'Sheet', 'DATASET_Step3d');

IDs = dataset(:,1:3);
class = dataset(:,end);
inputFeatures = dataset(:,4:end-1);

% recupera il vettore degli indici dei cluster
path = '/Users/utente/Desktop/DAPPC LAB/LAB2/Step_3d/clusters/Clusters_Step3d_n10_Init1.mat';
patientClustIDs = load(path).patientClusters;


path = sprintf(['//Users//utente//Desktop//DAPPC LAB//LAB3//' ...
    '0%d-cluster%d//selected_features_iter%d.mat'], order, numClust, rep);
varIdxVect = load(path).Sf; % Sf è il vettore delle feat. selezionate

selectedFeatures = inputFeatures(:,varIdxVect); % prende le sole feat. selezionate dal ACO

% prende solo i pazienti del cluster in oggetto
patienIDs = find(patientClustIDs == numClust);
clusterFeatures = selectedFeatures(patienIDs,:);
clusterIDs = IDs(patienIDs,:);
clusterClasses = class(patienIDs,:);

clusterDataset = [clusterIDs clusterFeatures clusterClasses];


% carica la fis e la valuta
fis = readfis('LAB4_cluster10_definitivo.fis');

input = clusterDataset{:,4:end-1};

output = evalfis(fis, input);

clusterDataset{:,end+1} = output;
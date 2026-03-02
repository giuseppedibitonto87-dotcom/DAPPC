clear; 
close all; 
clc;

%% STEP 1: Load and Prepare Data
path = '/Users/utente/Desktop/DAPPC LAB/dataset_weaning_final.xlsx';
data = readtable(path, 'Sheet','DATASET_Step3d');
dataSub = normalize(data(:,4:end-1));
data(:,4:end-1) = dataSub;

path = '/Users/utente/Desktop/DAPPC LAB/LAB2/Step_3d/clusters/Clusters_Step3d_n10_Init1.mat';
clustID = load(path).patientClusters;

% Identify the most numerous cluster with both classes present
clusters = unique(clustID);
best_cluster = 0; % ID of the most numerous cluster with patients of both classes
max_count = 0;
for c = clusters' % loops every cluster index
    idx = (clustID == c); % list of IDs for each cluster
    if any(data.class(idx) == 0) && any(data.class(idx) == 1) % if cluster has patients from both classes
        count = sum(idx);
        if count > max_count
            max_count = count;
            best_cluster = c; % index of current most numerous cluster
        end
    end
end
sel_idx = (clustID == best_cluster); % IDs of most numerous cluster
selectData = data(sel_idx, 4:end-1); % table with only the selected patients and the features
label = data{sel_idx, end};

%% STEP 2: Features - Class Correlation
% Compute Pearson correlation of each feature with class
corrs = zeros(1, size(selectData,2));
for i = 1:size(selectData,2)
    corrs(i) = abs(corr(selectData{:,i}, label, 'type', 'Pearson'));
end


% Identify 5 most correlated features
[~, sorted_idx] = sort(corrs, 'descend');
top5_idx = sorted_idx(1:5);

fprintf('Top 5 most correlated features: %s\n', mat2str(top5_idx));

%% STEP 3 - 4: ACO Parameters Initialization and ACO implementation
N = 5; % Number of ants (one per top feature)
max_Iter = [30, 50]; % originally 500; set to 100 beacause the curve reaches its 
% plateau at around 20 iterations
tau = 0.5; % Initial pheromone
alpha = 1; % Pheromone importance
rho = [0.1, 0.2, 0.3]; % Evaporation rate
beta = [1, 2, 3]; % Heuristic importance
eta = 1; % Base heuristic
testRatio = 0.3; % 30% test set

% Hold-out split
HO = createHoldOutIndex(label, testRatio);

% Parametri da testare
rho_values = [0.1, 0.2, 0.3];
beta_values = [1, 2, 3];
max_Iter_values = [30, 50];

% Numero di formiche costante
N = 5;
tau = 0.5;
alpha = 1;
eta = 1;
testRatio = 0.3;

% Divisione training/test
HO = createHoldOutIndex(label, testRatio);

% Ogni ant parte da una delle top 5 feature
init_ants = zeros(N, size(selectData,2));
for i = 1:N
    init_ants(i, top5_idx(i)) = 1;
end

result_id = 1;

% Loop su tutte le combinazioni
for r = 1:length(rho_values)
    for b = 1:length(beta_values)
        for m = 1:length(max_Iter_values)
            rho = rho_values(r);
            beta = beta_values(b);
            max_Iter = max_Iter_values(m);

            fprintf('\nRunning test %d: rho=%.1f, beta=%d, maxIter=%d\n', result_id, rho, beta, max_Iter);

            % Esegui ACO
            [sFeat, Nf, Sf, curve] = ACO_FS(selectData, label, N, max_Iter, tau, eta, alpha, beta, rho, HO, init_ants);

            % Salva i risultati
            filename = sprintf('ACO_Result_%02d.mat', result_id);
            save(filename, 'sFeat', 'Nf', 'Sf', 'curve', 'rho', 'beta', 'max_Iter');

            % Salva immagine della curva
            figure;
            plot(1:max_Iter, curve, 'LineWidth', 2);
            xlabel('Iteration');
            ylabel('Objective Function Value');
            title(sprintf('ACO Curve - rho=%.1f, beta=%d, iter=%d', rho, beta, max_Iter));
            grid on;
            saveas(gcf, sprintf('ACO_Curve_%02d.png', result_id));
            close;

            result_id = result_id + 1;
        end
    end
end

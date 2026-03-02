clear; close all; clc;

%% STEP 1: Load and Prepare Data
path = 'C:\Users\sebas\Documents\MATLAB\DAPPC\dataset_weaning_final.xlsx';
data = readtable(path, 'Sheet','DATASET_Step3d');
dataSub = normalize(data(:,4:end-1));
data(:,4:end-1) = dataSub;

path = 'C:\Users\sebas\Documents\MATLAB\DAPPC\LAB2\clusters\Clusters_Step3d_n10_Init1.mat';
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

%% STEP 3: ACO Parameters Initialization
N = 5; % Number of ants (one per top feature)
max_Iter = 100; % originally 500; set to 100 beacause the curve reaches its 
% plateau at around 20 iterations
tau = 0.5; % Initial pheromone
alpha = 1; % Pheromone importance
rho = 0.2; % Evaporation rate
beta = 2; % Heuristic importance
eta = 1; % Base heuristic
testRatio = 0.3; % 30% test set

% Hold-out split
HO = createHoldOutIndex(label, testRatio);

% Each ant starts from one of the top 5 features
init_ants = zeros(N, size(selectData,2));
for i = 1:N
    init_ants(i, top5_idx(i)) = 1;
end

%% STEP 4: Run ACO for Feature Selection
[sFeat, Nf, Sf, curve] = ACO_FS(selectData, label, N, max_Iter, tau, eta, alpha, beta, rho, HO, init_ants);

% Plot convergence curve
figure;
plot(1:max_Iter, curve, 'LineWidth', 2);
xlabel('Iteration');
ylabel('Objective Function Value');
title('ACO Convergence Curve');
grid on;

% Output selected features
fprintf('\nSelected feature indices: %s\n', mat2str(Sf));
fprintf('Number of selected features: %d\n', Nf);

% Save selected features
save('selected_features.mat', 'sFeat', 'Sf', 'Nf');

% Save the ACO Convergence Curve
save('ACOcurve.mat', 'curve');
saveas(gcf, 'ACO_Convergence_Curve.png');

%{
Potential Improvements:
- The convergence curve shows that after about 22 iterations, no further 
improvement occurs. In practice, you could reduce the number of iterations 
(e.g. to 100) to save computation time without affecting the result.

- You may experiment with ACO parameters (e.g., pheromone evaporation rate, 
beta, or the minimum number of features) to see if a smaller or more 
accurate feature set can be found.
%}
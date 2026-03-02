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

clusers_order = [ 10,   9,   6,   5,  11,   1,   7,   2,   3,   4,   8];
max_iter_list = [ 30,  50,  50,  50,  50,  30,  30,  30,  50,  30,  50];
rho_list =      [0.3, 0.3, 0.2, 0.3, 0.1, 0.1, 0.3, 0.2, 0.3, 0.3, 0.2];
beta_list =     [  3,   2,   1,   3,   2,   3,   2,   1,   1,   1,   3];

for num_ = 10:11
    best_cluster = clusers_order(num_);
    cartella_cluster = sprintf('cluster%d', best_cluster); if ~exist(cartella_cluster, 'dir'), mkdir(cartella_cluster); end

    fprintf('Cluster %d', best_cluster);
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
    max_Iter = max_iter_list(num_);
    % plateau at around 20 iterations
    tau = 0.5; % Initial pheromone
    alpha = 1; % Pheromone importance
    rho = rho_list(num_); % Evaporation rate
    beta = beta_list(num_); % Heuristic importance
    eta = 1; % Base heuristic
    testRatio = 0.3; % 30% test set

    for iteration = 1:20 % iterate 20 times         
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
        
        % Salvataggio delle feature selezionate
        save(fullfile(cartella_cluster, sprintf('selected_features_iter%d.mat', iteration)), 'sFeat', 'Sf', 'Nf');
        
        % Salvataggio della curva di convergenza ACO
        save(fullfile(cartella_cluster, sprintf('ACOcurve_iter%d.mat', iteration)), 'curve');
        
        % Salvataggio della figura della curva di convergenza
        saveas(gcf, fullfile(cartella_cluster, sprintf('ACO_Convergence_Curve_iter%d.png', iteration)));   
    end
    close all;
end
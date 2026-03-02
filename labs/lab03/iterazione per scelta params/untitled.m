clear;
close all;
clc;

%% STEP 1: Load and Prepare Data
path = "C:\Users\eduar\Desktop\ESB\lab03\dataset_weaning_final.xlsx";
data = readtable(path, 'Sheet','DATASET_Step3d');
dataSub = normalize(data(:,4:end-1));
data(:,4:end-1) = dataSub;

path = "C:\Users\eduar\Desktop\ESB\lab03\Clusters_Step3d_n10_Init1.mat";
clustID = load(path).patientClusters;

%% STEP 1b: Trova cluster con entrambe le classi e ordina per numerosità crescente
clusters = unique(clustID);
cluster_info = [];  % colonne: [cluster_id, numero_pazienti]

for c = clusters'
    idx = (clustID == c);
    class_vals = data.class(idx);
    if any(class_vals == 0) && any(class_vals == 1)
        count = sum(idx);
        cluster_info = [cluster_info; c, count];
    end
end

% Ordina per numero di pazienti crescente
cluster_info = sortrows(cluster_info, 2);
cluster_list = cluster_info(:,1);

%% Loop interattivo di selezione
while true
    fprintf('\nCluster validi (con entrambe le classi), ordinati per numerosità:\n');
    for i = 1:size(cluster_info,1)
        fprintf('  %2d) Cluster %d — %d pazienti\n', ...
            i, cluster_info(i,1), cluster_info(i,2));
    end
    fprintf('   0) Esci dal loop\n');

    choice = input('Seleziona il numero del cluster su cui eseguire ACO (0 per uscire): ');
    if isempty(choice) || ~ismember(choice, 0:size(cluster_list,1))
        fprintf('Scelta non valida. Riprova.\n');
        continue;
    end
    if choice == 0
        fprintf('Uscita dal loop. Fine elaborazione.\n');
        break;
    end

    best_cluster = cluster_list(choice);
    fprintf('Hai scelto il cluster %d (%d pazienti).\n', ...
        best_cluster, cluster_info(choice,2));

    % Seleziona i dati per il cluster scelto
    sel_idx    = (clustID == best_cluster);
    selectData = data(sel_idx, 4:end-1);
    label      = data{sel_idx, end};

    %% STEP 2: Features - Class Correlation
    corrs = zeros(1, size(selectData,2));
    for i = 1:size(selectData,2)
        corrs(i) = abs(corr(selectData{:,i}, label, 'type', 'Pearson'));
    end
    [~, sorted_idx] = sort(corrs, 'descend');
    top5_idx = sorted_idx(1:5);
    fprintf('Top 5 features più correlate: %s\n', mat2str(top5_idx));

    %% STEP 3–4: ACO Initialization & Run
    N = 5;              % Number of ants
    tau = 0.5;          % Initial pheromone
    alpha = 1;          % Pheromone importance
    eta = 1;            % Base heuristic
    testRatio = 0.3;    % 30% test set

    rho_values      = [0.1, 0.2, 0.3];
    beta_values     = [1, 2, 3];
    maxIter_values  = [30, 50];

    % Hold-out split
    HO = createHoldOutIndex(label, testRatio);

    % Inizializza le formiche sulle top-5 feature
    init_ants = zeros(N, size(selectData,2));
    for i = 1:N
        init_ants(i, top5_idx(i)) = 1;
    end

    result_id = 1;
    for r = 1:length(rho_values)
        for b = 1:length(beta_values)
            for m = 1:length(maxIter_values)
                rho     = rho_values(r);
                beta    = beta_values(b);
                maxIter = maxIter_values(m);

                fprintf('\n Test %d: rho=%.1f, β=%d, maxIter=%d\n', ...
                    result_id, rho, beta, maxIter);

                [sFeat, Nf, Sf, curve] = ACO_FS( ...
                    selectData, label, N, maxIter, tau, eta, alpha, ...
                    beta, rho, HO, init_ants);

                % Salva dati
                save(sprintf('ACO_Result_C%d_%02d.mat', best_cluster, result_id), ...
                     'sFeat','Nf','Sf','curve','rho','beta','maxIter');

                % Salva curva
                figure;
                plot(1:maxIter, curve, 'LineWidth', 2);
                xlabel('Iteration');
                ylabel('Objective Function Value');
                title(sprintf('Cluster %d – rho=%.1f, β=%d, iter=%d', ...
                       best_cluster, rho, beta, maxIter));
                grid on;
                saveas(gcf, sprintf('ACO_Curve_C%d_%02d.png', best_cluster, result_id));
                close;

                result_id = result_id + 1;
            end
        end
    end

    fprintf('\nElaborazione su cluster %d completata.\n\n', best_cluster);
    % Ritorna al menu per un'ulteriore scelta
end

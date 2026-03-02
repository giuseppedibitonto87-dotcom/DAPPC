clear; close all; clc;

metrics_folder = 'Cluster Metrics'; if ~exist(metrics_folder, 'dir'), mkdir(metrics_folder); end

%% === Evaluation parameters ===
steps = {'a', 'b', 'c', 'd'};
n_values = 10:15;            % Grid sizes
initNeighborhoods = 1;       % initNeighbor values

spacing_factor = 2;

% Initialize a structure array to collect evaluation results with predefined fields.
selectedResults = struct('step', {}, 'n', {}, 'initNeigh', {}, 'Min_ICD', {}, 'Max_ICV', {}, 'norm_Max_ICV', {}, 'norm_Min_ICD', {});

% Path to the dataset file
datasetPath = '/Users/utente/Desktop/DAPPC LAB/dataset_weaning_final.xlsx';

%% Loop steps
for s = 1:length(steps)
    step = steps{s};
    stepFolder    = sprintf('Step_3%s', step);         % e.g. 'Step_3a'
    clusterFolder = fullfile(stepFolder, 'clusters');

    results = struct('step', {}, 'n', {}, 'initNeigh', {}, 'Min_ICD', {}, 'Max_ICV', {}, 'norm_Max_ICV', {}, 'norm_Min_ICD', {});
    
    % Read the dataset and compute normalized features.
    sheetName = sprintf('DATASET_Step3%s', step);
    dataset = readtable(datasetPath, 'Sheet', sheetName);
    featureNames = dataset.Properties.VariableNames;
    % Remove non-feature columns
    featureNames(ismember(featureNames, {'class', 'subject_id', 'stay_id', 'ICU'})) = [];
    features = dataset{:, featureNames};
    normFeatures = normalize(features);
    
    comb_idx = 0;
    stepIndices = [];  % To record which entries in results belong to the current step.
    for n = n_values
        for initNeigh = initNeighborhoods
            comb_idx = comb_idx + 1;
            clusterFile = fullfile(clusterFolder, sprintf('Clusters_Step3%s_n%d_Init%d.mat', step, n, initNeigh));
            if ~exist(clusterFile, 'file')
                fprintf('File not found: %s\n', clusterFile);
                continue;
            end
            load(clusterFile, 'patientClusters'); 
            
            [Max_ICV, Min_ICD] = ClusterMetrics(patientClusters, normFeatures);
            
            entry.step = step;
            entry.n = n;
            entry.initNeigh = initNeigh;
            entry.Min_ICD = Min_ICD;
            entry.Max_ICV = Max_ICV;
            entry.norm_Max_ICV = [];
            entry.norm_Min_ICD = [];
            
            results(end+1) = entry;
            stepIndices(end+1) = length(results);
        end
    end
            
    % normalize the values
    allMax_ICV = [results.Max_ICV];       % Convert comma-separated list to numeric array
    norm_Max_ICV = allMax_ICV ./ min(allMax_ICV);  % Element-wise division
    [results.norm_Max_ICV] = deal(norm_Max_ICV);

    allMin_ICD = [results.Min_ICD];
    norm_Min_ICD = allMin_ICD ./ max(allMin_ICD);
    [results.norm_Min_ICD] = deal(norm_Min_ICD);
    
    % Plot the normalized values for this set
    x = 1:length(results); 
    a = figure(1);    
    yline(1, '--b', 'LineWidth',1); hold on;
    plot(x, norm_Max_ICV, 'ro-',  'MarkerSize', 10, 'MarkerFaceColor', 'r', 'LineStyle', 'none');
    plot(x, norm_Min_ICD, 'bo--',  'MarkerSize', 10, 'MarkerFaceColor', 'b', 'LineStyle', 'none');
    title(sprintf('Step %s', step));
    ylabel('Normalized Value');
    legend('', 'norm Max ICV', 'norm Min ICD','Location','best');
    grid on;
    xlim([0 length(results)+1])
    y_min = min([results.norm_Min_ICD]) - 0.2;
    y_max = max([results.norm_Max_ICV]) + 0.2;
    ylim([y_min y_max]);

    % Create custom x-axis tick labels showing n and initNeigh combinations
    xTickLabels = cell(1, length(results));
    for i = 1:length(results)
        xTickLabels{i} = sprintf('n=%d - initN=%d', results(i).n, results(i).initNeigh);
    end
    
    % Set the tick locations and labels. You can rotate the labels for better readability.
    xticks(x);
    xticklabels(string(xTickLabels));

    % Save the plot for the current step
    plotFileName = fullfile(metrics_folder, sprintf('Plot_Step3%s.png', step));
    saveas(a, plotFileName);
    
    % Display a summary table for the current step.
    fprintf('\nStep %s Evaluation Metrics (each row corresponds to one [n, initNeigh] combination):\n', step);
    fprintf('Index\t n\t\t initNeigh\t Max_ICV\t Min_ICD\n');
    counter = 0;
    for idx = stepIndices
        counter = counter + 1;
        fprintf('%d\t\t %d\t\t %d\t\t\t %.3f\t\t %.3f\n', counter, results(idx).n, results(idx).initNeigh, results(idx).Max_ICV, results(idx).Min_ICD);
    end

    % Ask the user to select the best set only if the two highest ICVs are
    % similar
    [sort_Max_ICV, sort_idx] = sort([results.Max_ICV], 'ascend');
    if sort_Max_ICV(1) - sort_Max_ICV(2) < 0.005
        % Ask the user to choose the best set for this step.
        bestIdx = input(sprintf('For step %s, enter the index (1-%d) corresponding to the best set: ', step, counter));
    else

        bestIdx = sort_idx(1);
    end

    % Map the chosen index back to the results structure.
    chosenEntry = results(stepIndices(bestIdx));
    chosenEntry.norm_Max_ICV = norm_Max_ICV(bestIdx);
    chosenEntry.norm_Min_ICD = norm_Min_ICD(bestIdx);
    selectedResults(s) = chosenEntry;
    fprintf('Selected for step %s: n = %d, initNeighbor = %d\n\n', step, chosenEntry.n, chosenEntry.initNeigh);
    
    % Save the results for the current step
    resultsFileName = fullfile(metrics_folder, sprintf('Results_Step3%s.mat', step));
    save(resultsFileName, 'results');
    
    close(a);
end

%% Plot of the normalized values for the best sets for all four steps
b = figure(2);
x_val = 1:length(selectedResults);
yline(1, '--b', 'LineWidth',1); hold on;
plot(x_val, [selectedResults.norm_Max_ICV], 'ro--', 'MarkerSize', 10, 'MarkerFaceColor', 'r', 'LineStyle', 'none');
plot(x_val, [selectedResults.norm_Min_ICD], 'bo-', 'MarkerSize', 10, 'MarkerFaceColor', 'b', 'LineStyle', 'none');
title('Best Sets for the four Steps');
ylabel('Normalized Values');
legend('','norm Max ICV','norm Min ICD','Location','best');
grid on;
xlim([0 length(selectedResults)+1]); 
y_min = min([selectedResults.norm_Min_ICD]) - 0.2;
y_max = max([selectedResults.norm_Max_ICV]) + 0.2;
ylim([y_min y_max]);

% Create custom tick labels for the best sets. Here, you might want to include additional detail.
bestTickLabels = cell(1, length(selectedResults));
for i = 1:length(selectedResults)
    bestTickLabels{i} = sprintf(['step %s: ' ...
        'n=%d - initN=%d'], selectedResults(i).step, ...
        selectedResults(i).n, selectedResults(i).initNeigh);
end
xticks(x_val);
xticklabels(string(bestTickLabels));

% Save the plot for the current step
plotFileName = fullfile(metrics_folder, sprintf('Plot_Best.png'));
saveas(b, plotFileName);

% Display a summary table with the best sets of each step
fprintf('Evaluation Metrics (each row corresponds to the the best combination [n, initNeigh] for each set):\n');
fprintf('Step\t n\t\t initNeigh\t Max_ICV\t Min_ICD\n');
idx = 0;
for step = steps
    idx = idx + 1;
    fprintf('%s\t\t %d\t\t %d\t\t\t %.3f\t\t %.3f\n', step{1}, selectedResults(idx).n, selectedResults(idx).initNeigh, selectedResults(idx).Max_ICV, selectedResults(idx).Min_ICD);
end

% Save the results for the best sets
resultsFileName = fullfile(metrics_folder, sprintf('Results_Best.mat'));
save(resultsFileName, 'selectedResults');
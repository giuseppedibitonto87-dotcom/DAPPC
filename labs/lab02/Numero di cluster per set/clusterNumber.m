clear; close all; clc;

% Number of clusters for datasets a, b, c, d 
a = [16, 17, 20, 20, 17, 23];
b = [11, 13, 17, 14, 15, 23];
c = [14, 19, 18, 11, 17, 19];
d = [11, 12, 17, 18, 15, 21];

% x-axis labels for the sets
x_labels = {'10 - 1', '11 - 1', '12 - 1', '13 - 1', '14 - 1', '15 - 1'};
steps = {'a', 'b', 'c', 'd'};
data = {a, b, c, d};

for idx = 1:length(data)
    barDiag = figure(idx);
    bar(data{idx}, 0.6);
    title(sprintf('Number of clusters for each used set from DATASET Step3%s', steps{idx}));
    set(gca, 'XTickLabel', x_labels, 'XTick', 1:numel(x_labels));
    xlabel('Set (n - initNeigh)');
    ylabel('Number of Clusters');
    saveas(barDiag, sprintf('clustNum_Step3%s.png', steps{idx}));
    close all
end

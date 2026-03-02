function [Max_ICV, Min_ICD] = ClusterMetrics(patientClusters, normFeatures)
    clusters = unique(patientClusters);
    nClusters = length(clusters);
    ICV = zeros(nClusters, 1);
    centroids = zeros(nClusters, size(normFeatures, 2));

    for i = 1:nClusters
        idx = (patientClusters == clusters(i));
        data = normFeatures(idx, :);
        centroid = mean(data, 1);
        centroids(i, :) = centroid;

        if size(data, 1) == 1
            ICV(i) = 0;
        else
            distances = sqrt(sum((data - centroid).^2, 2));
            ICV(i) = mean(distances);
        end
    end

    % Min ICD = distanza minima tra centri di cluster diversi
    pd_centroids = pdist(centroids, 'euclidean');
    Min_ICD = min(pd_centroids);
    Max_ICV = max(ICV);
end
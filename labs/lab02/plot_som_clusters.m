function plot_som_clusters(clustDend, N, nclust)
% SOM cluster plot with interactive custom legend
% Click on custom legend boxes to toggle cluster visibility

    % Colori brillanti
    if nclust <= 9
        color_map = [
            1.0, 0.0, 0.0;
            0.0, 0.7, 0.0;
            0.0, 0.5, 1.0;
            1.0, 0.5, 0.0;
            0.7, 0.0, 1.0;
            1.0, 1.0, 0.0;
            0.0, 1.0, 1.0;
            1.0, 0.0, 1.0;
            0.3, 0.3, 0.3;
        ];
        color_map = color_map(1:nclust, :);
    else
        color_map = hsv(nclust);
        color_map = color_map(randperm(nclust), :);
    end

    hold on;
    axis equal off;

    % Gestione cluster
    cluster_handles = cell(nclust, 1);

    for i = 1:length(clustDend)
        row = ceil(i / N);
        col = mod(i-1, N) + 1;

        x_center = (col - 1) + 0.5 * mod(row, 2);
        y_center = (row - 1) * sqrt(3) / 2;

        if mod(row, 2) == 1
            x_center = x_center - 0.5;
        else
            x_center = x_center + 0.5;
        end

        Scale = 1.153;
        hexagon = polyshape(x_center + Scale * cos((0:5) * 2 * pi / 6 + pi/6) / 2, ...
                            y_center + Scale * sin((0:5) * 2 * pi / 6 + pi/6) / 2);

        cluster_id = clustDend(i);
        color = color_map(cluster_id, :);

        h = plot(hexagon, 'FaceColor', color, ...
                          'EdgeColor', color, 'FaceAlpha', 0.3);

        cluster_handles{cluster_id}(end+1) = h; %#ok<AGROW>
    end

    % Offset per la "leggenda" custom
    fig = gcf;
    ax = gca;
    pos = axis;

    % Coord leggenda a destra
    legend_x = pos(2) + 1;
    legend_y_start = pos(4);
    spacing = 0.8;

    % Per gestire visibilità cluster
    is_visible = true(nclust,1);

    for k = 1:nclust
        y = legend_y_start - (k-1)*spacing;
        % Patch come "pulsante"
        h_patch = patch([0 0.5 0.5 0] + legend_x, ...
                        [0 0 0.5 0.5] + y, ...
                        color_map(k,:), 'EdgeColor', 'k');
        text(legend_x + 0.6, y + 0.1, sprintf('Cluster %d', k), 'FontSize', 10);

        % Imposta callback con funzione annidata
        set(h_patch, 'ButtonDownFcn', @(src,~) toggle_cluster(k));
    end

    % Funzione per mostra/nascondere
    function toggle_cluster(k)
        is_visible(k) = ~is_visible(k);
        new_state = 'on';
        if ~is_visible(k)
            new_state = 'off';
        end
        for h = cluster_handles{k}
            set(h, 'Visible', new_state);
        end
    end
end
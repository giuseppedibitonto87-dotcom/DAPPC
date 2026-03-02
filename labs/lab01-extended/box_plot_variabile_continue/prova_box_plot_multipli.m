% Nome del file e dei fogli
file_name = 'dataset_weaning.xlsx';
sheet_names = {'DATASET_Step3a', 'DATASET_Step3b', 'DATASET_Step3c', 'DATASET_Step3d'};

% Indici delle colonne continue
idx_continuous = [16, 17, 19, 20, 22, 23, 25, 26, 28, 29, 31, 32, 34, 35, 37, 38, 40, 41, 43, 44, 46, 47, 49, 50, 52, 53, 55, 56];

% Colonna dell'outcome
outcome_col = 58;

% Percorso della cartella di salvataggio
save_folder = '/Users/utente/Desktop/DAPPC LAB/grafici_variabili_continue(box plot)_confrontati';

% Creare la cartella se non esiste
if ~exist(save_folder, 'dir')
    mkdir(save_folder);
end

% Definizione colori personalizzati per ogni dataset (toni simili per stesso dataset)
colors = {[0.2 0.4 1], [0.2 0.6 1], ...  % Blu chiaro e medio
          [1 0.4 0.2], [1 0.6 0.2], ...  % Arancione chiaro e medio
          [0.2 1 0.4], [0.2 1 0.6], ...  % Verde chiaro e medio
          [1 0.2 0.2], [1 0.4 0.2]};     % Rosso chiaro e medio

% Loop su ogni indice per generare e salvare i box plot combinati
for idx = 1:length(idx_continuous)
    col_idx = idx_continuous(idx);
    all_data = [];  % Per contenere tutti i dati combinati
    all_labels = []; % Per contenere le etichette delle classi (1-8)
    legend_labels = {}; % Per creare la legenda
    means = [];
    stds = [];
    
    % Loop sui fogli per raccogliere i dati
    for s = 1:length(sheet_names)
        % Legge i dati
        data = readtable(file_name, 'Sheet', sheet_names{s}, 'VariableNamingRule', 'preserve');
        
        % Nome della colonna
        col_name = data.Properties.VariableNames{col_idx};
        
        % Estrai i dati della colonna e l'outcome
        column_data = data{:, col_idx};
        outcome_data = data{:, outcome_col}; 
        
        % Rimuove righe con valori NaN
        valid_idx = ~isnan(column_data) & ~isnan(outcome_data);
        column_data = column_data(valid_idx);
        outcome_data = outcome_data(valid_idx);

        % Divide i dati in classi
        class0_data = column_data(outcome_data == 0);
        class1_data = column_data(outcome_data == 1);
        
        % Aggiungi dati alla lista generale
        all_data = [all_data; class0_data; class1_data];
        
        % Crea etichette per il box plot (1-8)
        all_labels = [all_labels; repmat(2*s-1, length(class0_data), 1); repmat(2*s, length(class1_data), 1)];
        
        % Crea etichette per la legenda
        legend_labels{2*s-1} = ['Classe 0 - ' sheet_names{s}];
        legend_labels{2*s} = ['Classe 1 - ' sheet_names{s}];
        
        % Calcola media e deviazione standard
        means = [means; mean(class0_data, 'omitnan'); mean(class1_data, 'omitnan')];
        stds = [stds; std(class0_data, 'omitnan'); std(class1_data, 'omitnan')];
    end

    % Crea la figura per il box plot
    figure;
    hold on;
    
    % Disegna il box plot con colori diversi per ogni dataset
    h = boxplot(all_data, all_labels, 'Colors', 'k', 'Labels', legend_labels, 'PlotStyle', 'traditional'); 
    
    xlabel('Outcome e Dataset'); % Etichetta asse X
    ylabel('Valori');
    title(['Box plot di ', col_name, ' per tutti i dataset'], 'Interpreter', 'none'); 
    grid on;

    % Modifica lo spessore delle linee
    set(h, 'LineWidth', 1.2); % Aumenta lo spessore delle linee del box plot
    
    % Grafico della media (X) e deviazione standard
    for k = 1:length(means)
        color_idx = ceil(k/2); % Stesso colore per classi dello stesso dataset
        plot(k, means(k), 'x', 'MarkerSize', 10, 'MarkerFaceColor', colors{color_idx}, 'MarkerEdgeColor', colors{color_idx}, 'LineWidth', 1.5); % Media
        errorbar(k, means(k), stds(k), 'Color', colors{color_idx}, 'LineStyle', 'none', 'LineWidth', 1.5); % Std
    end
    
    % Adatta la scala dell'asse Y in base ai dati
    ylim([min(all_data) - 0.1*range(all_data), max(all_data) + 0.1*range(all_data)]);

    % Creazione della legenda personalizzata
    leg_handles = [];
    leg_labels = {};

    % Aggiunta di un marker per la media
    leg_handles(end+1) = plot(nan, nan, 'x', 'MarkerSize', 10, 'MarkerEdgeColor', 'k', 'LineWidth', 1.5);
    leg_labels{end+1} = 'Media';

    % Aggiunta di un marker per la deviazione standard
    leg_handles(end+1) = errorbar(nan, nan, 1, 'Color', 'k', 'LineStyle', 'none', 'LineWidth', 1.5);
    leg_labels{end+1} = 'Deviazione Standard';

    % Aggiunta della legenda sotto il grafico
    legend(leg_handles, leg_labels, 'Location', 'southoutside', 'Orientation', 'horizontal');

    % Regolazione posizione del grafico per fare spazio alla legenda
    set(gca, 'Position', [0.1, 0.3, 0.8, 0.6]);

    

    % Salvataggio del file in formato JPEG
    file_name_jpeg = fullfile(save_folder, [col_name, '_combined.jpeg']);
    saveas(gcf, file_name_jpeg); % Salva il grafico come JPEG
    
    % Chiude la figura per evitare sovraccarico di memoria
    close(gcf);
end

disp('Tutti i box plot combinati sono stati salvati con successo nella cartella specificata.');

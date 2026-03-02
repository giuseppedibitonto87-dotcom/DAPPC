% Nome del file e dei fogli
file_name = 'dataset_weaning.xlsx';
sheet_names = {'DATASET_Step3a', 'DATASET_Step3b', 'DATASET_Step3c', 'DATASET_Step3d'};

% Indici delle colonne categoriali
idx_categorical = [4,5,6,7,8,9,10,11,12,13,14,15,18,21,24,27,30,33,36,39,42,45,48,51,54,57];
outcome = 58; % Colonna di outcome (0 o 1)

% Percorso della cartella di salvataggio
save_folder = '/Users/utente/Desktop/DAPPC LAB/grafici_variabili_categoriche(bar diagram)';

% Creare la cartella se non esiste
if ~exist(save_folder, 'dir')
    mkdir(save_folder);
end

% Loop su ogni indice per generare e salvare gli istogrammi
for i = 1:length(idx_categorical)
    col_idx = idx_categorical(i);
    
    % Prepara la figura per i subplot
    figure;
    
    % Ciclo per leggere e graficare i dati da ogni sheet
    for j = 1:length(sheet_names)
        % Leggi i dati dal foglio corrente
        data = readtable(file_name, 'Sheet', sheet_names{j}, 'VariableNamingRule', 'preserve');
        
        % Verifica se l'indice della colonna è valido
        if col_idx > width(data)
            fprintf('Indice %d fuori dai limiti del dataset %s.\n', col_idx, sheet_names{j});
            continue;
        end
        
        % Nome della colonna
        col_name = data.Properties.VariableNames{col_idx};
        
        % Estrai i dati della colonna e dell'outcome
        column_data = data{:, col_idx};
        outcome_data = data{:, outcome}; 
        
        % Identifica le categorie presenti
        column_data = categorical(column_data); % Assicura che sia categorico
        unique_categories = categories(column_data); % Ora può essere usata senza errori

        % Conta le occorrenze separate per outcome 0 e 1
        counts_0 = arrayfun(@(x) sum(column_data(outcome_data == 0) == x), unique_categories);
        counts_1 = arrayfun(@(x) sum(column_data(outcome_data == 1) == x), unique_categories);
        
        % Crea il subplot per ogni dataset (disposizione 2x2)
        subplot(2, 2, j); % Griglia 2x2
        bar_data = [counts_0, counts_1];  % Matrice con due colonne (classe 0 e classe 1)
        bar(categorical(unique_categories), bar_data, 'grouped'); % Barre affiancate
        
        % Aggiungi legenda e etichette per ogni grafico
        xlabel(col_name, 'Interpreter', 'none');
        ylabel('Frequenza');
        title(['Distribuzione di ', col_name, ' - ' sheet_names{j}], 'Interpreter', 'none');
        grid on;
        
        % Aggiungi la legenda separata per ogni subplot
        legend({'Classe 0', 'Classe 1'});
    end
    
    % Regola la posizione della figura per non sovrapporre
    set(gcf, 'Position', [100, 100, 800, 600]);  % Imposta una dimensione più grande per la figura

    % Salvataggio del file in formato JPEG
    file_name_jpeg = fullfile(save_folder, [col_name, '_comparazione.jpeg']);
    saveas(gcf, file_name_jpeg); % Salva il grafico come JPEG
    
    % Chiude la figura per evitare sovraccarico di memoria
    close(gcf);
end

disp('✅ Tutti i grafici sono stati salvati con successo nella cartella specificata.');

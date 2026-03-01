
clc; clear; close all

% --- PARAMETRI INIZIALI ---
base_dir = '/Users/felipemedina/Desktop/POLITO/Soluzioni 3D/Modello/UNITIDATASET';
expresiones = {'anger' ,'disgust' ,'happiness','neutral'};
% numero di landmark utilizzati per distanze euclidee
pares = [
    12, 2; 12, 1; 5,  2; 6,  1;
    16, 14; 16, 2; 16, 1; 1, 2;
    13, 14; 9, 11; 8, 10; 17, 12;
    15, 12; 13, 7; 5, 3; 4, 6;
    13, 1; 13, 2; 15, 6; 17, 5; 18, 17; 18, 15];

% Inizializza l'array finale
matriz_dists = [];
labels = {};

% Inizializza gli istogrammi per regione
region_hist = struct('forehead', [], 'left_cheek', [], 'right_cheek', [], 'chin', []);

land_plot_idx = 1;

% Sfoglia tutti gli argomenti
sujetos = dir(fullfile(base_dir));
sujetos = sujetos([sujetos.isdir] & ~startsWith({sujetos.name}, '.'));

for s = 1:length(sujetos)
    sujeto_id = sujetos(s).name;
    path_depth = fullfile(base_dir, sujeto_id, 'Depth');
    path_color = fullfile(base_dir, sujeto_id, 'Color');
     for e = 1:length(expresiones)
        expr = expresiones{e};
        % Cerca i file ignorando maiuscole/minuscole
        pattern = fullfile(path_depth, [sujeto_id, '_', expr, '_Depth.png']);
        files_depth = dir(pattern);
        
        if isempty(files_depth)
            % Cerca ignorando maiuscole
            files_all = dir(fullfile(path_depth, [sujeto_id, '_*_Depth.png']));
            expr_lower = lower(expr);
            match_idx = find(contains(lower({files_all.name}), [lower(sujeto_id), '_', expr_lower, '_depth.png']));
            
            if isempty(match_idx)
                fprintf('saltato %s per mancanza di file (depth).\n', [sujeto_id, '_', expr]);
                continue;
            end
            file_depth = fullfile(path_depth, files_all(match_idx(1)).name);
        else
            file_depth = fullfile(path_depth, files_depth(1).name);
        end
        
        % Ripetere per landmarks
        pattern_lm = fullfile(path_depth, [sujeto_id, '_', expr, '_landmarks.mat']);
        files_land = dir(pattern_lm);
        
        if isempty(files_land)
            files_all_lm = dir(fullfile(path_depth, [sujeto_id, '_*_landmarks.mat']));
            expr_lower = lower(expr);
            match_idx = find(contains(lower({files_all_lm.name}), [lower(sujeto_id), '_', expr_lower, '_landmarks.mat']));
            
            if isempty(match_idx)
                fprintf('saltato %s per mancanza di file (landmarks).\n', [sujeto_id, '_', expr]);
                continue;
            end
            file_landmarks = fullfile(path_depth, files_all_lm(match_idx(1)).name);
        else
            file_landmarks = fullfile(path_depth, files_land(1).name);
        end
       
            %% ---Carica immagine e landmarks ---
            global imggray
            imggray = imread(file_depth);
            load(file_landmarks, 'landmarks');

            [h, w] = size(imggray);
            BWImage = imbinarize(imggray);

            BWImageFilled = imfill(BWImage, 'holes');
            
            mask = BWImageFilled - BWImage;
            
            for i=1:h
                for j=1:w
                    % se non sono sui bordi
                    if((i>1 && i<h) && (j>1 && j<w))
                        % se ho trovato un buco, lo riempio
                        if(mask(i,j) ~= 0)
                            fill_pixel_grayscale_image(i,j);            
                        end
                    end
                end
            end
            imggray = rot90(imggray);
            imggray = rot90(imggray);

            landmarks_rot = [w - landmarks(:,1), h - landmarks(:,2)];
            %landmarks_rot(:,1) = w - landmarks_rot(:,1);

            % --- 1. Bounding box per landmarks ---
            xmin = max(1, floor(min(landmarks_rot(:,1)) - 5));
            xmax = min(w, ceil(max(landmarks_rot(:,1)) + 5));
            ymin = max(1, floor(min(landmarks_rot(:,2)) - 5));
            ymax = min(h, ceil(max(landmarks_rot(:,2)) + 20));
            

            
            % --- 2. Ritaglio -----------
            Z_full = double(imggray);  % Imagine originale
            Z = Z_full(ymin:ymax, xmin:xmax);  % Taglio finale



            %% --- Filtro Z ---
            Z_valid = Z(Z > 0);
            [counts, edges] = histcounts(Z_valid, 100);
            [~, max_idx] = max(counts);
            z_center = mean(edges([max_idx, max_idx+1]));
            Z(Z < z_center - 400 | Z > z_center + 500) = NaN;


            %% --- LANDMARKS 3D ---
            landmarks_crop = landmarks_rot - [xmin, ymin];
            x_coords = round(landmarks_crop(:,1));
            y_coords = round(landmarks_crop(:,2));
            x_coords = max(1, min(size(Z,2), x_coords));
            y_coords = max(1, min(size(Z,1), y_coords));

            z_coords = arrayfun(@(i) Z(y_coords(i), x_coords(i)), 1:length(x_coords))';


            landmarks_3D = [x_coords, y_coords, z_coords];



            %% --- Distanze ---
            dists = zeros(size(pares, 1), 1);
            for k = 1:size(pares, 1)
                p1 = landmarks_3D(pares(k,1), :);
                p2 = landmarks_3D(pares(k,2), :);
                dists(k) = norm(p1 - p2);
            end

        %% --- Descrittori geometrici ---
        region_idx = struct();
        region_idx.forehead = [17 18 15 9 6 12 5 8];
        region_idx.left_cheek = [3 10 5 7 13 14 16 2 20];
        region_idx.right_cheek = [6 11 4 19 1 16 14 13 7];
        region_idx.chin = [20 19 1 16 2];

        [X, Y] = meshgrid(1:size(Z,2), 1:size(Z,1));
        Zx = media(gradient(Z));
        Zy = media(gradient(Z')');
        Zxx = media(gradient(Zx));
        Zyy = media(gradient(Zy')');
        Zxy = media(gradient(Zx')');

        E = 1 + Zx.^2;
        F = Zx .* Zy;
        G = 1 + Zy.^2;
        denom = sqrt(1 + Zx.^2 + Zy.^2);
        e = Zxx ./ denom;
        f = Zxy ./ denom;
        g = Zyy ./ denom;
        H = (e.*G - 2.*f.*F + g.*E) ./ (2*(E.*G - F.^2));
        K = (e.*g - f.^2) ./ (E.*G - F.^2);
        delta = max(H.^2 - K, 0);
        k1 = H + sqrt(delta);
        k2 = H - sqrt(delta);
        S = -2/pi*atan((k1 + k2)./(k1 - k2));
        C = sqrt((k1.^2 + k2.^2)/2);

        descriptors = struct('Sh', S, 'K', K, 'H', H, 'C', C, 'k1', k1, 'k2', k2);
        num_bins = 14;
        edges_S = [-1 -7/8 -5/8 -3/8 -1/8 1/8 3/8 5/8 7/8 1];

        region_names = fieldnames(region_idx);
        for r = 1:length(region_names)
            name = region_names{r};
            idxs = region_idx.(name);
            polyX = landmarks_3D(idxs,1);
            polyY = landmarks_3D(idxs,2);
            mask_region = poly2mask(polyX, polyY, size(Z,1), size(Z,2));

            for fn = fieldnames(descriptors)'
                descr_name = fn{1};
                val = descriptors.(descr_name);
                val_region = val(mask_region);

                if strcmp(descr_name, 'Sh')
                    hist_vals = histcounts(val_region, edges_S)';
                else
                    hist_vals = histcounts(val_region, num_bins)';
                end

                
                if ~isfield(region_hist, name)
                    region_hist.(name) = struct();
                end
                if ~isfield(region_hist.(name), descr_name)
                    region_hist.(name).(descr_name) = [];
                end
                
                region_hist.(name).(descr_name) = [region_hist.(name).(descr_name), hist_vals];
            end
        end

            matriz_dists = [matriz_dists; dists(:)'];
            labels{end+1} = expr;

    end
end

%% --- NORMALIZZAZIONE ISTOGRAMMI DESCRITTORI GEOMETRICI: sottrazione della colonna "neutral" per ciascun soggetto ---
campi_descrittori = {'Sh', 'K', 'H', 'C', 'k1', 'k2'};
regioni = fieldnames(region_hist);

for r = 1:length(regioni)
    regione = regioni{r};
    for c = 1:length(campi_descrittori)
        campo = campi_descrittori{c};
        matrice = region_hist.(regione).(campo);  % size: 9x612 o 14x612

        [num_bin, num_col] = size(matrice);
        num_soggetti = num_col / 4;

        for s = 1:num_soggetti
            idx_base = (s-1)*4;
            neutral_col = matrice(:, idx_base + 4);  % colonna neutral

            % sottrai neutral a tutte le 4 colonne
            for e = 1:4
                matrice(:, idx_base + e) = matrice(:, idx_base + e) - neutral_col;
            end
        end

        % aggiorna la struttura
        region_hist.(regione).(campo) = matrice;
    end
end

save('matriz_dists.mat', 'matriz_dists', 'labels');
save('region_hist.mat', 'region_hist');

%% Divisione Training-Test

features = {'Sh', 'K', 'H', 'C', 'k1', 'k2'};
regioni = fieldnames(region_hist);

matriz_hist = [];
feature_allnames = {};
num_expr = 4;
num_total = size(matriz_dists, 1);   % Numero totale di righe
num_subj = num_total / num_expr;     % Numero di soggetti





for r = 1:length(regioni)
    regione = regioni{r};
    for f = 1:length(features)
        feat = features{f};
        mat_feat = region_hist.(regione).(feat);
        num_bin = size(mat_feat, 1);
        bwcv = zeros(1, num_bin);

        for b = 1:num_bin
            feature = mat_feat(b, :);
            feature = reshape(feature, [num_expr, num_subj]);
            matriz_hist = [matriz_hist, feature(:)];
            feature_allnames{end+1} = sprintf('%s_%s_bin%02d', regione, feat, b);
        end
    end
end



matriz_unita = [matriz_dists matriz_hist];

% --- Conversione delle etichette (espressioni) in valori numerici ---
labels = labels';  % Trasposizione per compatibilità
% labels = labels(rows_to_keep,:);  % Filtra le etichette in base alle righe mantenute

% Trova tutte le espressioni uniche
expresiones_unicas = unique(labels);

% Assegna un numero intero ad ogni espressione
labels_num = zeros(size(labels));
for i = 1:length(expresiones_unicas)
    labels_num(strcmp(labels, expresiones_unicas{i})) = i;
end

N_sujetos = size(matriz_unita, 1) / 4;
idx_sujetos = repelem(1:N_sujetos, 4)'; 

rng(11);
cv = cvpartition(N_sujetos, 'HoldOut', 0.203);  
suj_train = find(training(cv));
suj_test  = find(test(cv));      


idx_train = ismember(idx_sujetos, suj_train);  
idx_test  = ismember(idx_sujetos, suj_test);   

X_train = matriz_unita(idx_train, :);
X_test  = matriz_unita(idx_test, :);
y_train = labels_num(idx_train);
y_test  = labels_num(idx_test);

%% BW Class Variation DISTANZE EUCLIDEE
bwcv_dists = zeros(1, size(X_train, 2));
selected_dists = [];
selected_dists_names = {};
soglia = 19;

% Aggiorna il numero di soggetti
num_subj = size(X_train, 1) / num_expr;
% Inizializza l'array corretto
matriz_corr = [];

X_traindits=X_train(:,1:22);

% Passa attraverso ogni argomento (ogni blocco di 4 righe)
for i = 1:num_expr:size(X_traindits,1)
    bloque = X_traindits(i:i+num_expr-1, :);      
    neutral = bloque(num_expr, :);               
    corregido = abs(bloque(1:num_expr-1, :) - neutral); 
    bloque_corregido = [corregido; zeros(1, size(X_traindits, 2))];  
    matriz_corr = [matriz_corr; bloque_corregido]; 
end


% Calcolo BWCV per ogni distanza
for d = 1:size(matriz_corr, 2)
    feature = matriz_corr(:, d);
    feature = reshape(feature, [num_expr, num_subj]);
    bw = bwclassvariation_expr(feature);
    bwcv_dists(d) = bw;

    fprintf('Distancia %02d → BW_CV: %.4f\n', d, bw);

    if bw > soglia
        selected_dists = [selected_dists, feature(:)];
        selected_dists_names{end+1} = sprintf('dist_%02d', d);
    end
end

function [bw_cv] = bwclassvariation_expr(feature_matrix)
    [num_expr, num_subj] = size(feature_matrix);

    m = mean(feature_matrix(:));  % Media global
    between_cv = 0;
    within_cv = 0;

    for i = 1:num_expr
        phi_i = feature_matrix(i, :);  % Valores para la expresión i
        mi = mean(phi_i);  % Media de la expresión i
        between_cv = between_cv + num_subj * (mi - m)^2;

        if num_subj > 1
            within_cv = within_cv + sum((phi_i - mi).^2);
        end
    end

    if within_cv == 0
        bw_cv = 0;
    else
        bw_cv = (between_cv / (num_expr - 1)) / (within_cv / (num_expr * (num_subj - 1)));
    end
end




%% BW Class Variation DESCRITTORI GEOMETRICI (region_hist)

% Parametri
features = {'Sh', 'K', 'H', 'C', 'k1', 'k2'};
regioni = fieldnames(region_hist);
bwcv_geom = struct();
soglia_geom = 4;


% Solo training
for r = 1:length(regioni)
    for f = 1:length(features)
        sz = size(region_hist.(regioni{r}).(features{f}));
        fprintf('Feature %s in regione %s ha dimensioni: %d x %d\n', features{f}, regioni{r}, sz(1), sz(2));
        fprintf('Lunghezza rows_to_keep: %d\n', length(idx_train));
        region_hist.(regioni{r}).(features{f}) = ...
            region_hist.(regioni{r}).(features{f})(:, idx_train);
    end
end

% Aggiorna numero soggetti
num_subj = sum(idx_train) / num_expr;



% Calcolo BWCV + selezione feature
selected_features = [];
selected_feature_names = {};

for r = 1:length(regioni)
    regione = regioni{r};
    for f = 1:length(features)
        feat = features{f};
        mat_feat = region_hist.(regione).(feat);
        num_bin = size(mat_feat, 1);
        bwcv = zeros(1, num_bin);

        for b = 1:num_bin
            feature = mat_feat(b, :);
            feature = reshape(feature, [num_expr, num_subj]);

            bw = bwclassvariation_expr(feature);
            bwcv(b) = bw;

            fprintf('%s - %s - bin %02d → BW_CV: %.4f\n', regione, feat, b, bw);

            if bw >= soglia_geom
                selected_features = [selected_features, feature(:)];
                selected_feature_names{end+1} = sprintf('%s_%s_bin%02d', regione, feat, b);
            end
        end

        bwcv_geom.(regione).(feat) = bwcv;
    end
end




%% Costruzione matrice 


% Combina le distanze selezionate con i descrittori geometrici
Xtrain_final = [selected_dists selected_features];

X_testdits=X_test(:,1:22);

matriz_corr=[];

% Passa attraverso ogni argomento (ogni blocco di 4 righe)
for i = 1:num_expr:size(X_testdits,1)
    bloque = X_testdits(i:i+num_expr-1, :);      
    neutral = bloque(num_expr, :);               
    corregido = abs(bloque(1:num_expr-1, :) - neutral); 
    bloque_corregido = [corregido; zeros(1, size(X_testdits, 2))];  
    matriz_corr = [matriz_corr; bloque_corregido]; 
end

dist_names = cell(1, 22);
for i = 1:22
    dist_names{i} = sprintf('dist_%02d', i);
end
% Ottieni gli indici delle colonne selezionate
[~, idx_dselected] = ismember(selected_dists_names, dist_names);

% Elimina quelli non trovati
idx_dselected = idx_dselected(idx_dselected > 0);

% Filtra l'array
selectedtest_dist = matriz_corr(:, idx_dselected);

X_testfeat=X_test(:,23:end);

% Ottieni gli indici delle colonne selezionate
[~, idx_selected] = ismember(selected_feature_names, feature_allnames);
% Elimina quelli non trovati
idx_selected = idx_selected(idx_selected > 0);
% Filtra l'array
selectedtest_feature = X_testfeat(:, idx_selected);


Xtest_final = [selectedtest_dist selectedtest_feature];



%%  ---MODELLO---

% Mostra il mapping espressione → numero
disp('Mappatura espressioni → numeri:');
for i = 1:length(expresiones_unicas)
    fprintf('%d → %s\n', i, expresiones_unicas{i});
end

% --- Verifica coerenza tra etichette e matrice ---
assert(size(Xtrain_final,1) == numel(y_train), 'Dimensioni incoerenti tra dati e etichette');

[Xtrain_final, mu, sigma] = zscore(Xtrain_final);
Xtest_final = (Xtest_final - mu) ./ sigma;

% --- Valori C da testare ---
box_values = logspace(-3, 0, 10);
results = zeros(length(box_values), 2); 

% --- Grid Search con convalida incrociata ---
for i = 1:length(box_values)
    C = box_values(i);
    template = templateSVM('KernelFunction', 'rbf','KernelScale','auto', ...
                           'BoxConstraint', C, ...
                           'Standardize', true);

    model_cv = fitcecoc(Xtrain_final, y_train, ...
                        'Learners', template, ...
                        'Coding', 'onevsall', ...
                        'CrossVal', 'on', ...
                        'KFold', 5);

    accuracy = 1 - kfoldLoss(model_cv); % Accuracy prom
    results(i, :) = [C, accuracy];
end

% --- Selezione del modello migliore ---
[best_acc, idx_best] = max(results(:,2));
best_C = results(idx_best, 1);
fprintf('Miglior C = %.3f Miglior C = %.3f con accuratezza di convalida incrociata = %.2f%%\n', best_C, best_acc*100);

% --- Modello finale del treno con C migliore ---
template_best = templateSVM('KernelFunction', 'linear', ...
                            'BoxConstraint', 10, ...
                            'Standardize', true);

model_final = fitcecoc(Xtrain_final, y_train, ...
                       'Learners', template_best, ...
                       'Coding', 'onevsall');

% --- Valutazione in training ---
y_pred_train = predict(model_final, Xtrain_final);
acc_train = mean(y_pred_train == y_train);
fprintf('Accuracy training: %.2f%%\n', acc_train * 100);

% --- Valutazione in  test ---
y_pred_test = predict(model_final, Xtest_final);
acc_test = mean(y_pred_test == y_test);
fprintf('Accuracy test: %.2f%%\n', acc_test * 100);

% --- matrice di confusione ---
conf_mat = confusionmat(y_test, y_pred_test);
disp('Matrice di confusione (Test Set):');
disp(conf_mat);

save('modelo_final.mat', 'model_final', 'mu', 'sigma','selected_feature_names','selected_dists_names');

%% --- Metriche ---
% Nomi delle classi
class_names = {'Anger', 'Disgust', 'Happiness', 'Neutral'};

% Inizializzazione delle metriche
n_classes = length(class_names);
accuracy_per_class = zeros(n_classes, 1);
precision_per_class = zeros(n_classes, 1);
recall_per_class = zeros(n_classes, 1);

% Calcolo di accuratezza, precisione e recall per ogni classe
for i = 1:n_classes
    TP = conf_mat(i, i);  % Veri positivi
    FP = sum(conf_mat(:, i)) - TP;  % Falsi positivi
    FN = sum(conf_mat(i, :)) - TP;  % Falsi negativi
    TN = sum(conf_mat(:)) - (TP + FP + FN);  % Veri negativi

    accuracy_per_class(i) = (TP + TN) / sum(conf_mat(:));
    precision_per_class(i) = TP / (TP + FP + eps);
    recall_per_class(i) = TP / (TP + FN + eps);
end

% Calcolo delle metriche aggregate
mean_acc = mean(accuracy_per_class);
mean_prec = mean(precision_per_class);
mean_rec = mean(recall_per_class);
global_acc = sum(diag(conf_mat)) / sum(conf_mat(:));

% Stampa della Tabella 1 - Accuratezza per classe
fprintf('\nTabella 1 – Accuratezza per classe\n');
fprintf('Emozione\tAccuratezza\n');
for i = 1:n_classes
    fprintf('%-10s\t%.3f\n', class_names{i}, accuracy_per_class(i));
end
fprintf('%-10s\t%.3f\n', 'Media', mean_acc);
fprintf('%-10s\t%.3f\n', 'Globale', global_acc);

% Stampa della Tabella 2 - Precisione per classe
fprintf('\nTabella 2 – Precisione per classe\n');
fprintf('Emozione\tPrecisione\n');
for i = 1:n_classes
    fprintf('%-10s\t%.3f\n', class_names{i}, precision_per_class(i));
end
fprintf('%-10s\t%.3f\n', 'Media', mean_prec);

% Stampa della Tabella 3 - Recall per classe
fprintf('\nTabella 3 – Richiamo per classe\n');
fprintf('Emozione\tRichiamo\n');
for i = 1:n_classes
    fprintf('%-10s\t%.3f\n', class_names{i}, recall_per_class(i));
end
fprintf('%-10s\t%.3f\n', 'Media', mean_rec);
 
%% --- Grafico della matrice di confusione ---
figure;
imagesc(conf_mat);             % Visualizzazione come immagine colorata
colormap(parula);              % Mappa colori (può essere cambiata)
colorbar;                      % Barra laterale dei colori

% --- Etichette sugli assi ---
xticks(1:4);
yticks(1:4);
xticklabels(class_names);
yticklabels(class_names);
xlabel('Predicted Class');
ylabel('True Class');
title('Confusion Matrix (Test Set)');

% --- Annotazione dei valori all'interno delle celle ---
for i = 1:4
    for j = 1:4
        text(j, i, num2str(conf_mat(i,j)), ...
            'HorizontalAlignment', 'center', ...
            'Color', 'k', ...
            'FontWeight', 'bold');
    end
end

axis square;  % Rende la figura quadrata

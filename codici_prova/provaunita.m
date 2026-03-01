
clc;
clearvars;
close all;
global imggray

disp("Inizio delle previsioni con il modello finale...");
root_dir = 'output_frames';  
folders = {'Color', 'Depth', 'Landmarked'};
old_tokens = {'prima', 'seconda', 'terza'};
new_tokens = {'1', '2', '3'};

for f = 1:length(folders)
    current_dir = fullfile(root_dir, folders{f});
    files = dir(fullfile(current_dir, '*.*'));
    
    for i = 1:length(files)
        old_name = files(i).name;
        
        if files(i).isdir
            continue;
        end
        
        new_name = old_name;
        for t = 1:length(old_tokens)
            new_name = strrep(new_name, old_tokens{t}, new_tokens{t});
        end
        
        if ~strcmp(old_name, new_name)
            movefile(fullfile(current_dir, old_name), fullfile(current_dir, new_name));
            fprintf(' Rinomato: %s → %s\n', old_name, new_name);
        end
    end
end

disp("Tutti i file sono stati rinominati.");

% --- Carica modello e riferimenti ---
load('modelo_final.mat');              


% --- Directory ---

depth_dir = fullfile('output_frames', 'Depth');
landmark_dir = fullfile('output_frames', 'Landmarked');
color_dir = fullfile('output_frames', 'Color');

% Creare poster per le classificazioni individuali
output_dir = fullfile('C:\Users\markl\OneDrive\Desktop\Soluzioni di grafica 3D\Emotion3\Assets\Resources', 'EmotionData');
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
end

% Creare un poster per salvare le immagini 3D se non esistono
output_3d_dir = fullfile('output_frames', '3D_View');
if ~exist(output_3d_dir, 'dir')
    mkdir(output_3d_dir);
end


%--- Elenca tutti i punti di riferimento disponibili ---
files = dir(fullfile(landmark_dir, '*_landmarks.mat'));

if isempty(files)
    disp("Nessun file di riferimento trovato.");
    return;
end

%--- Assicurati che "neutrale" venga prima ---
neutra_idx = find(contains({files.name}, 'neutra_landmarks.mat'));
if ~isempty(neutra_idx)
    neutra_file = files(neutra_idx);
    files(neutra_idx) = [];
    files = [neutra_file; files]; 
else
    error("File neutra_landmarks.mat non trovato. Non è possibile stabilire un riferimento.");
end

for i = 1:length(files)
        fname = files(i).name;
        label = extractBefore(fname, '_landmarks');
        landmark_path = fullfile(files(i).folder, fname);
        depth_path = fullfile(depth_dir, label + "_Depth.png");
        color_png = label + "_Color.png";
        color_path = fullfile(color_dir, color_png);

        if ~isfile(depth_path)
            fprintf("Nessuna immagine di profondità trovata per %s\n", label);
            continue;
        end

        if ~isfile(color_path)
            fprintf("Nessuna immagine COLORE trovata per %s\n", label);
            continue;
        end

        % Carica immagine y landmarks
        imggray = imread(depth_path);
        load(landmark_path, 'landmarks');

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
xmin_lm = max(1, floor(min(landmarks_rot(:,1)) - 5));
xmax_lm = min(w, ceil(max(landmarks_rot(:,1)) + 5));
ymin_lm = max(1, floor(min(landmarks_rot(:,2)) - 5));
ymax_lm = min(h, ceil(max(landmarks_rot(:,2)) + 20));


% --- 3. Intersezione di entrambi i tagli ---
xmin = xmin_lm;%max(xmin_lm, xmin_mask);
xmax = xmax_lm;%min(xmax_lm, xmax_mask);
ymin = ymin_lm;%max(ymin_lm, ymin_mask);
ymax = ymax_lm;%min(ymax_lm, ymax_mask);

% --- 4.Ritaglio e mascheramento delle immagini ---
Z_full = double(imggray);  
Z = Z_full(ymin:ymax, xmin:xmax); 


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

landmarks_3D= double(landmarks_3D);
% Creare figure e grafici di superfici 3D con punti
fig = figure('Visible', 'off');
surf(Z), shading interp, colormap(parula)
hold on
plot3(landmarks_3D(:,1), landmarks_3D(:,2), landmarks_3D(:,3), 'r*', 'MarkerSize', 6)
view([140 -70]);  

title('Punti di riferimento 3D allineati sulla faccia')


img_name = strrep(color_png, '_Color.png', '_3D.png');

exportgraphics(fig,fullfile(output_3d_dir, img_name), 'Resolution', 300);  % Alta calidad
close(fig);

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


features = {'Sh', 'K', 'H', 'C', 'k1', 'k2'};
regioni = fieldnames(region_hist);
bwcv_geom = struct();
soglia_geom = 0.015;

all_features = [];
feature_allnames = {};


for r = 1:length(regioni)
    regione = regioni{r};
    for f = 1:length(features)
        feat = features{f};
        mat_feat = region_hist.(regione).(feat);
        num_bin = size(mat_feat, 1);
        bwcv = zeros(1, num_bin);

        for b = 1:num_bin
            feature = mat_feat(b, :);
            feature = reshape(feature, [1, 1]);


            all_features = [all_features, feature(:)];
            feature_allnames{end+1} = sprintf('%s_%s_bin%02d', regione, feat, b);

        end
    end
end


matriz_dists = [matriz_dists; dists(:)'];

% --- RISPARMIA / USA NEUTRO ---
if contains(lower(label), 'neutra')
    hists_ref=all_features;
    dists_ref = matriz_dists;
    matriz_dists_corr = zeros(size(dists(:)'));% neutra = baseline
    matriz_hists_corr = zeros(size(all_features));
    fprintf("Neutro utilizzato come riferimento.\n");
else
    if ~exist('dists_ref', 'var')
        error("Nessun riferimento neutro trovato prima %s", label);
    end

    matriz_dists_corr = abs(dists(:)' - dists_ref);
    matriz_hists_corr = all_features - hists_ref;
    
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
dists_selected = matriz_dists_corr(:, idx_dselected);



% Ottieni gli indici delle colonne selezionate
[~, idx_selected] = ismember(selected_feature_names, feature_allnames);
% Elimina quelli non trovati
idx_selected = idx_selected(idx_selected > 0);
% Filtra l'array
feature_selected = matriz_hists_corr(:, idx_selected);

matriz_final = [dists_selected feature_selected];

matriz_final = (matriz_final - mu) ./ sigma; 
prediccion = predict(model_final, matriz_final);  

label_map = {'anger', 'disgust', 'happiness', 'neutral'};

clase = label_map{prediccion};


fprintf("%s → Espressione prevista: %s\n", color_png, clase);

% Scrivi su file individuali
output_file = fullfile(output_dir, replace(color_png, '.png', '.txt'));
fid_local = fopen(output_file, 'w');
if fid_local == -1
    warning("Il file non può essere aperto%s", output_file);
else
    fprintf(fid_local, '%s\n', clase);
    fclose(fid_local);
end

end


disp("Completa il processo. Risultati salvati in formato txt");
function fill_pixel_grayscale_image(i,j)
global imggray



    cnt = 0;
    val = 0;

    if(imggray(i-1,j-1) > 0 && imggray(i-1,j-1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i-1,j-1);
    end
    if(imggray(i-1,j) > 0 && imggray(i-1,j) < 65535)
        cnt = cnt+1;
        val = val+imggray(i-1,j);
    end
    if(imggray(i-1,j+1) > 0 && imggray(i-1,j+1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i-1,j+1);
    end
    if(imggray(i,j-1) > 0 && imggray(i,j-1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i,j-1);
    end
    if(imggray(i,j+1) > 0 && imggray(i,j+1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i,j+1);
    end
    if(imggray(i+1,j-1) > 0 && imggray(i+1,j-1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i+1,j-1);
    end
    if(imggray(i+1,j) > 0 && imggray(i+1,j) < 65535)
        cnt = cnt+1;
        val = val+imggray(i+1,j);
    end
    if(imggray(i+1,j+1) > 0 && imggray(i+1,j+1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i+1,j+1);
    end

    % Inserisco la media dei pixel vicini come valore del pixel
    val = val/cnt;
    imggray(i,j) = val;
      
end


function [meanQ] = media(Q)

imax = size(Q,1);
jmax = size(Q,2);

% mean in a 5 radius neighbours
meanQ = Q;
for i=5:1:(imax-4)
    for j=5:1:(jmax-4)
        if (Q(i-4,j) ~= NaN) && (Q(i+4,j) ~= NaN)
            meanQ(i,j) = (Q(i-4,j) + Q(i-3,j) + Q(i-2,j) + Q(i-1,j) + Q(i,j) + Q(i+1,j) + Q(i+2,j) + Q(i+3,j) + Q(i+4,j))/9;
        end
        end
end
end


images_dir = fullfile('C:\Users\markl\OneDrive\Desktop\Soluzioni di grafica 3D\Emotion3\Assets\Resources', 'images');
if ~exist(images_dir, 'dir')
    mkdir(images_dir);
end

% === Copia le immagini 1, 2, 3 di ogni tipo ===
tipos = {'Color', 'Landmarked', '3D_View'};
sufijos = {'_espressione_Color.png', '_espressione_Landmarked.png', '_espressione_3D.png'};
numeros = {'1', '2', '3'};

for t = 1:length(tipos)
    tipo_dir = fullfile('output_frames', tipos{t});
    for n = 1:length(numeros)
        nombre_archivo = strcat(numeros{n}, sufijos{t});
        origen = fullfile(tipo_dir, nombre_archivo);
        destino = fullfile(images_dir, nombre_archivo);
        if isfile(origen)
            copyfile(origen, destino);
            fprintf("Copiato: %s → images/\n", nombre_archivo);
        else
            fprintf(" Non trovato: %s\n", origen);
        end
    end
end

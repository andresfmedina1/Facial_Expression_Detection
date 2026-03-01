clear all;close all;clc
%%
load('face.mat')

Zx = gradient(Z);
Zy = gradient(Z')';

Zxm=media(Zx);
Zym=media(Zy);


Zxx= gradient(Zxm);
Zyy= gradient(Zym')';
Zxy=gradient(Zxm')';

%%

E= 1 + Zxm.^2;

%%

F= Zxm.*Zym;

%%

G= 1 + Zxy.^2;

%% Coeficientes de la segunda forma fundamental normalizados
e = Zxx ./ sqrt(1 + Zxm.^2 + Zym.^2);
f = Zxy ./ sqrt(1 + Zxm.^2 + Zym.^2);
g = Zyy ./ sqrt(1 + Zxm.^2 + Zym.^2);

%% Curvatura media H
H = (e .* G - 2 * F .* f + g .* E) ./ (2 * (E .* G - F.^2));

%% Curvatura de Gauss K
K = (e .* g - f.^2) ./ (E .* G - F.^2);

%% Curvaturas principales
delta = max(H.^2 - K, 0);

k1 = H + sqrt(delta);
k2 = H - sqrt(delta);

%% Curvatura de forma S
S = -(2/pi) * atan((k1 + k2) ./ (k1 - k2));

%% Curvatura combinada C
C = sqrt((k1.^2 + k2.^2) / 2);
%%
fprintf('Obtimal H bins\n');
optimal_bins(H)
fprintf('Obtimal K bins\n');
optimal_bins(K)
fprintf('Obtimal k1 bins\n');
optimal_bins(k1)
fprintf('Obtimal k2 bins\n');
optimal_bins(k2)
fprintf('Obtimal S bins\n');
optimal_bins(S)
fprintf('Obtimal C bins\n');
optimal_bins(C)

function num_bins = optimal_bins(data)
    % Assicurati che i dati siano un vettore o una matrice
    if ~ismatrix(data)
        error('Los datos deben ser una matriz o un vector.');
    end

    % Appiattisci i dati se necessario (converti in vettore)
    data = data(:);  
    
    % Rimuovi i valori NaN (se necessario)
    data = data(~isnan(data));
    
   % Calcola il numero ottimale di contenitori utilizzando le tre regole

    % 1. Regola della radice quadrata
    num_bins_sqrt = round(sqrt(length(data)));

    % 2. Regola Freedman-Diaconis
    q25 = prctile(data, 25);
    q75 = prctile(data, 75);
    iqr = q75 - q25;
    num_bins_fd = round((max(data) - min(data)) / (2 * iqr / (length(data)^(1/3))));

    % 3. Regola di Sturges
    num_bins_sturges = round(log2(length(data)) + 1);

    % Mostra risultati
    fprintf('Número de bins (Raíz cuadrada): %d\n', num_bins_sqrt);
    fprintf('Número de bins (Freedman-Diaconis): %d\n', num_bins_fd);
    fprintf('Número de bins (Sturges): %d\n', num_bins_sturges);


end





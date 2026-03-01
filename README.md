
# Progetto Finale – Riconoscimento di Espressioni Facciali da Immagini RGB-D

Questo progetto è suddiviso in tre cartelle principali:

---

1. `optimal_bin`

Questa cartella contiene il codice per determinare il **numero ottimale di bin** da utilizzare per il calcolo dei descrittori geometrici.  

---

2. `Modello`

Contiene gli script relativi all'addestramento :

'UNITIDATASET': dataset (CalD3r + MenD3s) utilizzato per l’addestramento e la validazione del classificatore; sono presenti immagini RGB, mappe di profondità e le coordinate dei landmark 2D ottenuti con MediaPipe.
'land_dataset.py': script Python per il rilevamento dei landmark 2D (MediaPipe) e relativo salvataggio.
'Modello.m': script principale che include:
  - Filtraggio delle mappe di profondità.
  - Estrazione delle features geometriche.
  - Selezione delle features più rilevanti (funzione BWCV interna allo script).
  - Addestramento del modello SVM e testing su test set.
  - Generazione del **modello finale**.

Funzioni chiave:
- 'media': calcola la media del volto per facilitare l'allineamento tra soggetti.
- 'fill_pixel': interpolazione dei pixel mancanti nelle immagini di profondità per ottenere superfici continue.

'modelo_final': modello SVM addestrato sul dataset UNITIDATASET (79,7% training set, 20,3% test set).

---

3. `codici_prova`

Questa cartella contiene gli script per **testare il modello finale su nuove acquisizioni**.

'modelo_final': modello SVM addestrato sul dataset UNITIDATASET (79,7% training set, 20,3% test set)

sono presenti 3 delle 15 acquisizioni '.bag' che abbiamo fatto in aula.

Funzionamento:
1. Eseguendo `run.py`, verrà richiesto di selezionare un file `.bag` contenente una sequenza temporale 3D del volto.
2. Vengono estratti automaticamente **4 frame** ('project.py'):
   - Il **primo frame** è l'espressione **neutra** usata come baseline.
   - I successivi tre frame vengono usati per effettuare la **predizione delle espressioni**.

3. Per ogni immagine:
   - Vengono estratti i **landmark 2D** tramite **MediaPipe**. (project.py)
   - Si applica il filtraggio alle mappe di profondità, la proiezione 3D dei landmark e la normalizzazione rispetto alla baseline. ('provaunita.m')
   - Si estraggono le feature geometriche 3D e si normalizza (Z-Score).  ('provaunita.m')
   - Viene eseguita la **predizione dell’espressione** usando il modello SVM.  ('provaunita.m')

4. Al termine, verrà creata automaticamente una nuova **cartella con le immagini etichettate**, contenenti le 4 espressioni con le rispettive predizioni.

Attenzione
- Verificare che il file .m sia inserito nella cartella corretta, qualora matlab dovesse dare problemi.

- Se non viene selezionato un file .bag, il programma non continuerà.

- Assicurarsi che il file .mat creato da project.py abbia il formato atteso da provaunita.m.

---
Requisiti

- MATLAB (per le cartelle `Modello` e `optimal_bin`)
- Python 3.8 (per la cartella `codici_prova`)
  - Librerie: `mediapipe`, `numpy`, `opencv-python`, `sklearn`, `pyrealsense2`,`scipy`



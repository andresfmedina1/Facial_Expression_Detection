import numpy as np
import cv2
import os
import matplotlib.pyplot as plt
import mediapipe as mp
import pyrealsense2 as rs
import scipy.io as sio


# Definizioni mediapipe
mp_drawing = mp.solutions.drawing_utils
mp_drawing_styles = mp.solutions.drawing_styles
mp_face_mesh = mp.solutions.face_mesh


import tkinter as tk
from tkinter import filedialog

def seleccionar_bag():
    root = tk.Tk()
    root.withdraw()  
    file_path = filedialog.askopenfilename(
        title="Seleziona il file .bag",
        filetypes=[("RealSense bag files", "*.bag")]
    )
    return file_path

bag_file_path = seleccionar_bag()
if not bag_file_path:
    raise ValueError("❌ Nessun file selezionato .bag")

# === Configura pipeline RealSense ===
pipeline = rs.pipeline()
config = rs.config()
#bag_file_path = r"D:\ProyectoFilipo\20250522_145811.bag"
config.enable_device_from_file(bag_file_path, repeat_playback=False)
config.enable_stream(rs.stream.color, 640, 480, rs.format.rgb8, 30)
config.enable_stream(rs.stream.depth, 640, 480, rs.format.z16, 30)

try:
    pipeline_profile = pipeline.start(config)
    align = rs.align(rs.stream.color)

    # Ottieni durata stimata del file in frame
    playback = pipeline_profile.get_device().as_playback()
    playback.set_real_time(False)

    total_frames = 0
    while True:
        try:
            frames = pipeline.wait_for_frames()
            total_frames += 1
        except:
            break
    print(f"Totale frame nel video: {total_frames}")
    pipeline.stop()

    # Frame da estrarre
    target_indices = {
        "neutra": int(total_frames * 0.15),
        "prima_espressione": int(total_frames * 0.40),
        "seconda_espressione": int(total_frames * 0.65),
        "terza_espressione": int(total_frames * 0.90)
    }

    # Reinizializza pipeline
    pipeline = rs.pipeline()
    config = rs.config()
    config.enable_device_from_file(bag_file_path, repeat_playback=False)
    config.enable_stream(rs.stream.color, 640, 480, rs.format.rgb8, 30)
    config.enable_stream(rs.stream.depth, 640, 480, rs.format.z16, 30)
    pipeline_profile = pipeline.start(config)
    align = rs.align(rs.stream.color)
    playback = pipeline_profile.get_device().as_playback()
    playback.set_real_time(False)

    os.makedirs("output_frames/Color", exist_ok=True)
    os.makedirs("output_frames/Depth", exist_ok=True)

    frame_number = 0
    saved_frames = {}

    while len(saved_frames) < 4:
        try:
            frames = pipeline.wait_for_frames()
            frame_number += 1

            for label, index in target_indices.items():
                if frame_number == index and label not in saved_frames:
                    aligned_frames = align.process(frames)
                    depth_frame = aligned_frames.get_depth_frame()
                    color_frame = aligned_frames.get_color_frame()

                    if not depth_frame or not color_frame:
                        raise RuntimeError(f"Frame non valido per {label}")

                    color_image = np.asanyarray(color_frame.get_data())
                    depth_image = np.asanyarray(depth_frame.get_data())

                    color_path = f"output_frames/Color/{label}_Color.png"
                    depth_path = f"output_frames/Depth/{label}_Depth.png"
                    cv2.imwrite(color_path, cv2.cvtColor(color_image, cv2.COLOR_RGB2BGR))
                    cv2.imwrite(depth_path, depth_image)
                    print(f"✅ Salvati: {color_path} & {depth_path}")
                    saved_frames[label] = True

        except Exception as e:
            print(f"Errore durante l'elaborazione del frame {frame_number}: {e}")
            break

except Exception as e:
    print(f"❌ Errore nella configurazione o durante l'estrazione: {e}")

finally:
    print("Arresto della pipeline.")
    pipeline.stop()


# Definizioni MediaPipe
mp_drawing = mp.solutions.drawing_utils
mp_face_mesh = mp.solutions.face_mesh
drawing_spec = mp_drawing.DrawingSpec(thickness=1, circle_radius=1)
selected_indices = [61, 291, 263, 33, 362, 133, 1, 386, 159, 374, 145, 8, 0, 17, 66, 199, 296, 151, 50, 280]

# Nuovi nomi file coerenti con l'estrazione frame
color_images_dir = "output_frames/Color"
image_files = [
    os.path.join(color_images_dir, "neutra_Color.png"),
    os.path.join(color_images_dir, "prima_espressione_Color.png"),
    os.path.join(color_images_dir, "seconda_espressione_Color.png"),
    os.path.join(color_images_dir, "terza_espressione_Color.png")
]

output_landmark_dir = r"output_frames/Landmarked"
os.makedirs(output_landmark_dir, exist_ok=True)

with mp_face_mesh.FaceMesh(
    static_image_mode=True,
    max_num_faces=1,
    refine_landmarks=True,
    min_detection_confidence=0.5) as face_mesh:

    for file_path in image_files:
        image = cv2.imread(file_path)
        # Lista per memorizzare le coordinate (x, y)
        selected_coords = []
        if image is None:
            print(f"❌ Impossibile leggere {file_path}")
            continue

        height, width, _ = image.shape
        results = face_mesh.process(cv2.cvtColor(image, cv2.COLOR_BGR2RGB))

        if not results.multi_face_landmarks:
            print(f"⚠ Nessun volto rilevato in {file_path}")
            continue

        annotated_image = image.copy()

        for face_landmarks in results.multi_face_landmarks:
            # Disegna landmarks selezionati
            for idx in selected_indices:
                lm = face_landmarks.landmark[idx]
                x_px = int(lm.x * width)
                y_px = int(lm.y * height)
                selected_coords.append([x_px, y_px])

                cv2.circle(annotated_image, (x_px, y_px), 2, (0, 255, 0), -1)
                cv2.putText(annotated_image, str(idx), (x_px + 2, y_px - 2),
                            cv2.FONT_HERSHEY_SIMPLEX, 0.3, (0, 0, 255), 1)

        # Converti in array NumPy
        landmark_matrix = np.array(selected_coords)  # shape (n, 2)

        # Salva immagine con landmarks
        out_name = os.path.basename(file_path).replace("Color", "Landmarked")
        out_path = os.path.join(output_landmark_dir, out_name)
        cv2.imwrite(out_path, annotated_image)
        print(f"✅ Landmark salvati: {out_path}")

        # Guarda coordenadas como .mat
        base_name = os.path.basename(file_path).replace('Color', '').replace('.png', '')
        output_path = os.path.join(output_landmark_dir, f'{base_name}landmarks.mat')

        sio.savemat(output_path, {"landmarks": landmark_matrix})


        print(f'Landmarks salvati in: {output_path}')

        # Visualizzazione opzionale
        image_rgb = cv2.cvtColor(annotated_image, cv2.COLOR_BGR2RGB)
        plt.figure(figsize=(8, 6))
        plt.imshow(image_rgb)
        plt.axis('off')
        plt.title(out_name)
        plt.close()

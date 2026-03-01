import subprocess

# Paso 1: correr script Python de preprocesamiento
print("Run extraction and landmarks...")
subprocess.run(["python", "project.py"], check=True)

# Paso 2: correr script MATLAB
print("Run classification at MATLAB...")
matlab_cmd = [
    "matlab",
    "-nojvm", "-nodesktop", "-nosplash",
    "-batch", "provaunita"
]
subprocess.run(matlab_cmd, check=True)

print("Completed successfully!")
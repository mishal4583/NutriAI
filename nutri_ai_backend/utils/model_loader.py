# utils/model_loader.py
import os
import joblib

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
MODEL_DIR = os.path.join(BASE_DIR, "..")

def load_model(filename: str):
    path = os.path.join(MODEL_DIR, filename)
    print(f"[model_loader] Loading model: {path}")
    model = joblib.load(path)
    print(f"[model_loader] Loaded OK: {type(model)}")
    return model

# Load the default model (diabetes)
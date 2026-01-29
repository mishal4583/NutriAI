# hi.py
from utils.model_loader import load_model
import sys, os

if __name__ == "__main__":
    # optionally pass path: python hi.py path/to/model.pkl
    path = sys.argv[1] if len(sys.argv) > 1 else None
    if path:
        from utils.model_loader import load_model as loader
        try:
            m = loader(path)
            print("Loaded OK:", type(m))
        except Exception as e:
            print("Load failed:", e)
    else:
        try:
            from utils.model_loader import model
            print("Imported default model:", type(model))
        except Exception as e:
            print("Default import failed:", e)

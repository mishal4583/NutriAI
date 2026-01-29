from flask import Flask, request, jsonify, send_from_directory
from flask_cors import CORS
import os, uuid, logging, re
from PIL import Image
import pytesseract
from utils.model_loader import load_model
from utils.preprocess import preprocess

# ================= CONFIG =================

pytesseract.pytesseract.tesseract_cmd = r"C:\Program Files\Tesseract-OCR\tesseract.exe"

app = Flask(__name__)
CORS(app, resources={r"/*": {"origins": "*"}})
logging.basicConfig(level=logging.INFO)

# ✅ Load Diabetes model
diabetes_model = load_model("diabetes_model.pkl")

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
UPLOAD_FOLDER = os.path.join(BASE_DIR, "uploads")
os.makedirs(UPLOAD_FOLDER, exist_ok=True)


@app.route("/")
def home():
    return {"status": "NutriAI Backend Running ✅"}


@app.route("/uploads/<filename>")
def serve_image(filename):
    return send_from_directory(UPLOAD_FOLDER, filename)


# =========================================================
# ✅ ULTRA ACCURATE OCR EXTRACTION ENGINE
# =========================================================

def safe_extract(image_path):
    try:
        img = Image.open(image_path).convert("L")
        text = pytesseract.image_to_string(img, config="--psm 6")
    except Exception as e:
        return {"raw_text": "", "error": f"OCR failed: {str(e)}"}

    # Normalize OCR text
    t = re.sub(r"\s+", " ", text.lower())

    def grab(patterns):
        for p in patterns:
            match = re.search(
                rf"{p}[^0-9]*([0-9]+(?:\s*\.\s*[0-9]+)?)",
                t,
                re.IGNORECASE
            )
            if match:
                try:
                    return float(match.group(1).replace(" ", ""))
                except:
                    return None
        return None

    extracted = {
        "fasting_glucose": grab(["fasting glucose", "fasting"]),
        "pp_glucose": grab(["post prandial", "pp glucose", "pp"]),
        "hba1c": grab(["hba1c", "hb a1c"]),
        "bmi": grab(["bmi"]),
        "insulin": grab(["insulin"]),
        "total_cholesterol": grab(["total cholesterol"]),
        "triglycerides": grab(["triglycerides"]),
        "ldl": grab(["ldl"]),
        "vldl": grab(["vldl"]),
        "systolic_bp": grab(["systolic", "sys"]),
        "diastolic_bp": grab(["diastolic", "dia"]),
        "raw_text": text
    }

    logging.info(f"🧾 EXTRACTED VALUES: {extracted}")
    return extracted


# =========================================================
# ✅ DISEASE PREDICTION ENGINE
# =========================================================

def disease_prediction(values):
    prediction = {}

    fasting = values.get("fasting_glucose")
    pp = values.get("pp_glucose")
    hba1c = values.get("hba1c")
    cholesterol = values.get("total_cholesterol")
    triglycerides = values.get("triglycerides")
    sys_bp = values.get("systolic_bp")
    dia_bp = values.get("diastolic_bp")

    # ---------------- DIABETES ----------------
    try:
        ml_data = {
            "glucose": fasting or pp or 110,
            "bmi": values.get("bmi") or 25,
            "age": 26,
            "blood_pressure": sys_bp or 120,
            "skin_thickness": 20,
            "insulin": values.get("insulin") or 80,
            "pregnancies": 0
        }

        x = preprocess(ml_data)
        ml_result = diabetes_model.predict(x)[0]

        if hba1c is not None:
            if hba1c >= 6.5:
                prediction["diabetes"] = "high"
            elif hba1c >= 5.7:
                prediction["diabetes"] = "borderline"
            else:
                prediction["diabetes"] = "normal"
        elif fasting and fasting >= 126:
            prediction["diabetes"] = "high"
        elif pp and pp >= 200:
            prediction["diabetes"] = "high"
        else:
            prediction["diabetes"] = "high" if int(ml_result) == 1 else "low"

    except Exception as e:
        prediction["diabetes"] = "unknown"
        logging.error(f"Diabetes prediction error: {e}")


    # ---------------- CHOLESTEROL ----------------
    if cholesterol:
        if cholesterol >= 240:
            prediction["cholesterol"] = "high"
        elif cholesterol >= 200:
            prediction["cholesterol"] = "borderline"
        else:
            prediction["cholesterol"] = "normal"
    else:
        prediction["cholesterol"] = "unknown"


    # ---------------- TRIGLYCERIDES ----------------
    if triglycerides:
        if triglycerides >= 200:
            prediction["triglycerides"] = "high"
        elif triglycerides >= 150:
            prediction["triglycerides"] = "borderline"
        else:
            prediction["triglycerides"] = "normal"
    else:
        prediction["triglycerides"] = "unknown"


    # ---------------- BLOOD PRESSURE ----------------
    if sys_bp and dia_bp:
        if sys_bp >= 140 or dia_bp >= 90:
            prediction["hypertension"] = "high"
        elif sys_bp >= 130 or dia_bp >= 85:
            prediction["hypertension"] = "borderline"
        else:
            prediction["hypertension"] = "normal"
    else:
        prediction["hypertension"] = "unknown"

    logging.info(f"🩺 FINAL PREDICTION: {prediction}")
    return prediction


# =========================================================
# ✅ FILE UPLOAD ROUTE
# =========================================================

@app.route("/upload_report", methods=["POST"])
def upload_report():

    if "file" not in request.files:
        return jsonify({"error": "No file sent"}), 400

    file = request.files["file"]
    filename = f"{uuid.uuid4()}.jpg"
    filepath = os.path.join(UPLOAD_FOLDER, filename)
    file.save(filepath)

    server_ip = request.host.split(":")[0]
    file_url = f"http://{server_ip}:5000/uploads/{filename}"

    extracted = safe_extract(filepath)
    prediction = disease_prediction(extracted)

    return jsonify({
        "status": "success",
        "file_url": file_url,
        "fileName": filename,
        "extracted_values": extracted,
        "prediction": prediction
    })


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)

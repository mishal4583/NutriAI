NutriAI – AI-Powered Personalized Nutrition & Disease Risk Prediction System

NutriAI is a **Flutter + Flask + Machine Learning** based health application that predicts disease risks and provides personalized nutrition insights for users, with support from doctors or nutritionists.

This project focuses on **diabetes, cholesterol, triglycerides, and hypertension prediction** using machine learning models, and avoids paid cloud storage limitations by using a **Flask backend** for report handling and AI inference.

---
🧠 Core Features
# 👤 User (Patient)

* Register & login
* Enter health metrics
* Upload medical report images (via Flask)
* Get AI-based disease risk prediction
* View nutrition recommendations
* Chat with doctors

## 👨‍⚕️ Doctor / Nutritionist

* Login with doctor role
* View patient list
* Review uploaded reports
* Approve or modify recommendations
* Communicate with patients

---

#🧪 Disease Prediction Models

NutriAI currently supports **four disease prediction modules**, combined into **one unified prediction response**.

## 1️⃣ Diabetes Prediction

**Inputs**

* Glucose
* BMI
* Age
* Blood Pressure
* Skin Thickness
* Insulin
* Pregnancies

**Output**

* Diabetic
* Prediabetic
* Not Diabetic

---

### 2️⃣ Cholesterol Prediction

**Inputs**

* HDL
* LDL
* Total Cholesterol
* Triglycerides
* BMI
* Age

**Output**

* High
* Borderline
* Normal

---

#### 3️⃣ Triglycerides Prediction

**Inputs**

* Triglycerides
* VLDL
* HDL
* LDL
* BMI

**Output**

* High
* Normal

---

#### 4️⃣ Blood Pressure Prediction

**Inputs**

* Systolic BP
* Diastolic BP
* Age
* BMI
* Activity Level

**Output**

* Normal BP
* Hypertension Stage 1
* Hypertension Stage 2

---

##### ✅ Combined Model Output (API Response)

```json
{
  "diabetes": "high",
  "cholesterol": "normal",
  "triglycerides": "borderline",
  "hypertension": "low"
}
```

---

🏗️ System Architecture

```
Flutter App (Frontend)
        |
        |  HTTP (JSON / Image Upload)
        ↓
Flask Backend (AI Server)
        |
        |  ML Inference
        ↓
Disease Prediction Models (.pkl)
```

Firebase is used **only for authentication, user profiles, chat, and metadata**, not for file uploads.

---

## 🧩 Tech Stack

### Frontend

* Flutter
* Material UI
* Firebase Authentication
* Firestore (users, chat, recommendations)

### Backend

* Python
* Flask
* Flask-CORS
* Scikit-learn
* Joblib / Pickle

### Machine Learning

* Random Forest / XGBoost models
* Trained using medical datasets
* Stored as `.pkl` files

---

## 📁 Backend Folder Structure

```
nutri_ai_backend/
│
├── app.py
├── disease_prediction_model.pkl
├── requirements.txt
│
├── uploads/
│   └── (uploaded medical report images)
│
├── utils/
│   ├── preprocess.py
│   └── model_loader.py
│
└── config/
    └── serviceAccountKey.json   (optional)
```

---

## 🔌 Flask API Endpoints

### 🔹 Health Check

```
GET /
```

### 🔹 Disease Prediction

```
POST /predict
Content-Type: application/json
```

**Request**

```json
{
  "glucose": 140,
  "bmi": 29.4,
  "age": 26
}
```

**Response**

```json
{
  "diabetes": "high",
  "cholesterol": "borderline",
  "triglycerides": "normal",
  "hypertension": "low"
}
```

---

### 🔹 Medical Report Upload

```
POST /upload_report
Content-Type: multipart/form-data
```

Uploads report images to local server (`uploads/`) and returns file path.

---

## 🚀 How to Run the Project

### Backend (Flask)

```bash
cd nutri_ai_backend
pip install -r requirements.txt
python app.py
```

Server runs at:

```
http://127.0.0.1:5000
```

---

### Frontend (Flutter)

```bash
flutter pub get
flutter run
```

Update Flask API URL in Flutter for prediction & upload.

---

## 🔐 Security Design

* Firebase Auth for login
* Role-based access (patient / doctor)
* Flask handles only prediction & upload
* No paid Firebase Storage dependency
* Firestore rules restrict unauthorized access

---

## 📈 Future Enhancements

* OCR extraction from medical reports
* AI meal plan generator
* Wearable device integration
* Doctor appointment scheduling
* Model retraining & versioning
* Cloud deployment (Render / Railway)

---

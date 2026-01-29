import numpy as np

def preprocess(values: dict):

    age = values.get("age", 30)
    gender = 1 if values.get("gender") == "male" else 0
    bmi = values.get("bmi", 24.5)
    glucose = values.get("glucose", 90)
    cholesterol = values.get("cholesterol", 180)
    triglycerides = values.get("triglycerides", 140)
    systolic = values.get("systolic", 120)
    diastolic = values.get("diastolic", 80)

    return np.array([[age, gender, bmi, glucose,
                      cholesterol, triglycerides,
                      systolic, diastolic]])

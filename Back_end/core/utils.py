import os
import joblib
import pandas as pd
from django.conf import settings


def calculate_water_goal(weight, age, gender, activity, weather):
    # Default values
    if age is None:
        age = 25
    if weight is None:
        weight = 70
    if gender is None:
        gender = "Male"

    # Base formula
    goal = weight * 35

    # Physical activity adjustment
    goal += {
        "Low": 0,
        "Moderate": 350,
        "High": 600
    }.get(activity, 0)

    # Weather adjustment
    goal += {
        "Cold": -200,
        "Normal": 0,
        "Hot": 500
    }.get(weather, 0)

    # Gender adjustment
    goal += {
        "Male": 0,
        "Female": -200
    }.get(gender, 0)

    # Age factor
    if age < 30:
        factor = 1.00
    elif age <= 55:
        factor = 0.95
    else:
        factor = 0.90

    goal = goal * factor

    # Safe limits
    goal = max(goal, 1500)
    goal = min(goal, 5000)

    return round(goal)


def calculate_daily_status(target_ml, consumed_ml):
    if consumed_ml is None:
        consumed_ml = 0

    remaining = max(target_ml - consumed_ml, 0)
    progress = round((consumed_ml / target_ml) * 100) if target_ml > 0 else 0

    if progress >= 90:
        status = "Hydrated"
    elif progress >= 60:
        status = "Warning"
    else:
        status = "Dehydrated"

    return {
        "target_ml": target_ml,
        "consumed_ml": consumed_ml,
        "remaining_ml": remaining,
        "progress_percent": progress,
        "status": status
    }


def predict_hydration(age, weight, gender, activity, weather, water_consumed_liters):
    model_path = os.path.join(
        settings.BASE_DIR,
        "core",
        "models",
        "body_hydration_model.pkl"
    )

    if not os.path.exists(model_path):
        return "Dehydrated"

    try:
        model = joblib.load(model_path)

        data = {
            "Gender": gender,
            "Physical Activity Level": activity,
            "Weather": weather,
            "Age": age,
            "Weight (kg)": weight,
            "Daily Water Intake (liters)": water_consumed_liters
        }

        df = pd.DataFrame([data])
        prediction = model.predict(df)[0]

        return "Hydrated" if str(prediction).lower() == "good" else "Dehydrated"

    except Exception as e:
        print("Body model error:", e)
        return "Dehydrated"


def predict_skin_hydration(
    electrical_capacitance,
    skin_temperature,
    skin_conductance,
    ambient_humidity,
    ambient_temperature,
    time_of_day
):
    model_path = os.path.join(
        settings.BASE_DIR,
        "core",
        "models",
        "skin_model.pkl"
    )

    if not os.path.exists(model_path):
        return "Dehydrated"

    try:
        model = joblib.load(model_path)

        data = {
            "Electrical_Capacitance": electrical_capacitance,
            "Skin_Temperature": skin_temperature,
            "Skin_Conductance": skin_conductance,
            "Ambient_Humidity": ambient_humidity,
            "Ambient_Temperature": ambient_temperature,
            "Time_of_Day": time_of_day
        }

        df = pd.DataFrame([data])
        prediction = model.predict(df)[0]

        return "Hydrated" if int(prediction) == 1 else "Dehydrated"

    except Exception as e:
        print("Skin model error:", e)
        return "Dehydrated"


def final_hydration_status(body_status, skin_status):
    if body_status == "Hydrated" and skin_status == "Hydrated":
        return "Hydrated"
    elif body_status == "Dehydrated" and skin_status == "Dehydrated":
        return "Dehydrated"
    else:
        return "Warning"


def get_advice(status):
    if status == "Hydrated":
        return "Great job! Keep your hydration routine."
    elif status == "Warning":
        return "Drink water now and monitor your condition."
    else:
        return "You may be dehydrated. Drink water immediately."
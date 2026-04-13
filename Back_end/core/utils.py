import os
import joblib
import pandas as pd
from django.conf import settings


# ====================================
# Water Goal Calculator
# ====================================

def calculate_water_goal(weight, activity, weather):

    if weight is None:
        weight = 70

    goal = weight * 35

    activity_bonus = {
        "Low": 0,
        "Moderate": 300,
        "High": 600
    }

    weather_bonus = {
        "Cold": 0,
        "Normal": 200,
        "Hot": 500
    }

    goal += activity_bonus.get(activity, 0)
    goal += weather_bonus.get(weather, 0)

    return goal


# ====================================
# BODY MODEL
# ====================================

def predict_hydration(data):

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

        df = pd.DataFrame([data])

        prediction = model.predict(df)[0]

        if str(prediction).lower() == "good":
            return "Hydrated"
        else:
            return "Dehydrated"

    except:
        return "Dehydrated"


# ====================================
# SKIN MODEL
# ====================================

def predict_skin_hydration(data):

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

        df = pd.DataFrame([data])

        prediction = model.predict(df)[0]

        if int(prediction) == 0:
            return "Hydrated"
        else:
            return "Dehydrated"

    except:
        return "Dehydrated"


# ====================================
# FINAL SMART STATUS
# ====================================

def final_hydration_status(body_status, skin_status):

    if body_status == "Hydrated" and skin_status == "Hydrated":
        return "Hydrated"

    elif body_status == "Dehydrated" and skin_status == "Dehydrated":
        return "Dehydrated"

    else:
        return "Warning"


# ====================================
# Advice Generator
# ====================================

def get_advice(status):

    if status == "Hydrated":
        return "Great job. Keep your current hydration routine."

    elif status == "Warning":
        return "Drink a glass of water now and monitor your condition."

    else:
        return "You may be dehydrated. Drink water immediately and rest."


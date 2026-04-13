import pandas as pd
import joblib
import os

from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestClassifier
from sklearn.compose import ColumnTransformer
from sklearn.preprocessing import OneHotEncoder
from sklearn.pipeline import Pipeline
from sklearn.metrics import accuracy_score, classification_report


def train_body_hydration_model():
    # current file folder
    base_dir = os.path.dirname(os.path.abspath(__file__))

    # dataset path
    csv_path = os.path.join(base_dir, "datasets", "Daily_Water_Intake.csv")

    if not os.path.exists(csv_path):
        print("Dataset not found:", csv_path)
        return

    # Load dataset
    df = pd.read_csv(csv_path)

    print("Dataset Loaded Successfully")
    print(df.head())

    # Columns
    categorical_cols = ["Gender", "Physical Activity Level", "Weather"]
    numeric_cols = ["Age", "Weight (kg)", "Daily Water Intake (liters)"]
    target_col = "Hydration Level"

    # Features / Target
    X = df[categorical_cols + numeric_cols]
    y = df[target_col]

    # Preprocessing
    preprocessor = ColumnTransformer(
        transformers=[
            ("cat", OneHotEncoder(handle_unknown="ignore"), categorical_cols)
        ],
        remainder="passthrough"
    )

    # Pipeline
    model = Pipeline(steps=[
        ("preprocessor", preprocessor),
        ("classifier", RandomForestClassifier(
            n_estimators=100,
            random_state=42
        ))
    ])

    # Split data
    X_train, X_test, y_train, y_test = train_test_split(
        X,
        y,
        test_size=0.2,
        random_state=42
    )

    # Train
    print("\nTraining model...")
    model.fit(X_train, y_train)

    # Predict
    y_pred = model.predict(X_test)

    # Metrics
    print("\nAccuracy:", round(accuracy_score(y_test, y_pred), 2))
    print("\nClassification Report:\n")
    print(classification_report(y_test, y_pred))

    # Save model
    model_path = os.path.join(base_dir, "body_hydration_model.pkl")
    joblib.dump(model, model_path)

    print("\nModel saved successfully:")
    print(model_path)


if __name__ == "__main__":
    train_body_hydration_model()


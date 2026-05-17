# DehydrAlert

**AI-Powered Smart Hydration Bracelet & Monitoring App**

DehydrAlert is a complete hardware and software solution designed to monitor your hydration levels in real-time. Using a multi-sensor smart bracelet (ESP32-C3) and an AI-driven mobile app, it predicts dehydration risks and provides personalized hydration advice.

## Key Features
- **Real-time Monitoring**: Track skin temperature, conductance (GSR), humidity, and ambient temperature.
- **AI Predictions**: Advanced machine learning models (LightGBM/XGBoost) analyze sensor data to determine hydration status.
- **BLE Connectivity**: Seamless connection between the DehydrAlert bracelet and your smartphone.
- **Personalized Advice**: Dynamic hydration goals based on your activity, weather, and physical metrics.
- **Multi-language Support**: Full support for English, French, and Arabic.

## Project Structure
- `front_end/`: Flutter mobile application.
- `smart_bracelet_esp32/`: ESP32-C3 firmware and sensor logic.
- `Back_end/`: Django REST API for data processing and model inference.

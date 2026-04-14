# Smart Hydration Bracelet 💧⌚

An intelligent wearable healthcare system designed to detect dehydration early using smart sensors, Artificial Intelligence, and real-time alerts.

The project combines **hardware + mobile development + backend APIs + machine learning** to create a complete smart hydration monitoring solution.

---

# 📌 Project Goal

The main goal of this project is to help users maintain healthy hydration levels and prevent dehydration risks through continuous monitoring.

Many people forget to drink enough water during work, study, sports, or hot weather conditions. This system provides an automatic smart solution that:

- Monitors hydration indicators in real time  
- Predicts dehydration using AI models  
- Alerts the user instantly using bracelet vibration  
- Tracks daily water intake  
- Provides hydration history and statistics  

---

# 🚀 Main Features

- Smart bracelet connected to mobile application  
- Real-time hydration monitoring  
- Daily water intake tracker  
- AI dehydration prediction  
- Vibration alert system  
- User profile management  
- Hydration statistics & history  
- Modern mobile UI  

---

# 🧠 Artificial Intelligence

The project uses **Random Forest** algorithm through two intelligent modules.

Both models generate the same output:

- **Hydrated**
- **Dehydrated**

Then a final decision is calculated using both model results to improve prediction accuracy.

---

## 1️⃣ Body Hydration Module

### Input Features

- Age  
- Gender  
- Weight  
- Daily Water Intake  
- Physical Activity  
- Weather  


### Output

- Hydrated  
- Dehydrated  

---

# 🧮 Daily Water Intake Operations

The system calculates the recommended daily water intake using personal and environmental factors.

## Formula

```text
((Weight × 35) + Activity + Weather + Gender) × Age Factor

## 2️⃣ Skin Hydration Module

### Input Features

- Electrical Capacitance  
- Skin Temperature  
- Skin Conductance  
- Ambient Humidity  
- Ambient Temperature  
- Time of Day  

### Output

- Hydrated  
- Dehydrated  

---

## 🎯 Final Fusion Result

The final hydration status is generated after combining:

- Body Hydration Model Result  
- Skin Hydration Model Result  

### Final Output

- Hydrated  
- Dehydrated  

This increases reliability and system precision.

---

# ⚙️ Hardware Materials

## 🔌 Main Controller

- **ESP32** → Microcontroller with Bluetooth / WiFi communication  

## 🌡️ Sensors

- **DHT22** → Ambient temperature & humidity sensor  
- **LM35** → Body / skin temperature sensor  
- **GSR** → Galvanic Skin Response sensor  
- **FDC1004** → Capacitance hydration sensor  

## 🔋 Power System

- **BAT 501010** → Rechargeable lithium battery  
- **TP4056** → Charging module  

## 📳 Output Components

- Vibration motor for alerts  

---

# 🏗️ System Architecture

```bash
Sensors + ESP32 Bracelet
        ↓
Bluetooth Communication
        ↓
Flutter Mobile App
        ↓
Django REST API
        ↓
Body AI Model + Skin AI Model
        ↓
Final Fusion Result
        ↓
Alert + Statistics


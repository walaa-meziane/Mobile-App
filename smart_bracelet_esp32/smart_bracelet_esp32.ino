// ═══════════════════════════════════════════════════════════
// Smart Hydration Bracelet — ESP32
// Sensors: DHT22 + MLX90614 + GSR + FDC1004 (const)
// Output: LED (Dehydration Alert)
// ═══════════════════════════════════════════════════════════

// ── LIBRARIES ──────────────────────────────────────────────
#include <Arduino.h>
#include <DHT.h>
#include <Wire.h>
#include <Adafruit_MLX90614.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>

// ── PINS ───────────────────────────────────────────────────
#define DHT_PIN    4
#define DHT_TYPE   DHT22
#define GSR_PIN    35
#define LED_PIN    5       // LED بدل Vibration
#define SDA_PIN    21
#define SCL_PIN    22

// ── BLE UUIDs ──────────────────────────────────────────────
#define SERVICE_UUID   "c46bb7f3-5714-4626-8059-f108cf205ebb"
#define CHAR_DATA_UUID "37d5c3b7-f32d-4192-bc70-5da51525710b"
#define CHAR_CMD_UUID  "f12f8996-f25b-42ed-948e-23dc1ea9dc63"

// ── OBJECTS ────────────────────────────────────────────────
DHT dht(DHT_PIN, DHT_TYPE);
Adafruit_MLX90614 mlx = Adafruit_MLX90614();

// ── VARIABLES ──────────────────────────────────────────────
float bodyTemperature = 0.0;  // MLX90614 — Skin Temp (°C)
float airTemperature  = 0.0;  // DHT22 — Air Temp (°C)
float airHumidity     = 0.0;  // DHT22 — Air Humidity (%)
float skinConductance = 0.0;  // GSR — Conductance (µS)
float capacitance     = 45.0; // FDC1004 — const (waiting sensor)
                               // Dataset range: 20.3 → 79.8 pF
                               // 45.0 = middle of range ✅

bool deviceConnected = false;

BLECharacteristic* pDataCharacteristic;
BLECharacteristic* pCmdCharacteristic;

// ═══════════════════════════════════════════════════════════
// BLE SERVER CALLBACKS
// ═══════════════════════════════════════════════════════════

class ServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer* pServer) {
    deviceConnected = true;
    Serial.println("✅ Flutter متصل عبر BLE");
  }

  void onDisconnect(BLEServer* pServer) {
    deviceConnected = false;
    Serial.println("❌ انقطع الاتصال — إعادة الإعلان...");
    BLEDevice::getAdvertising()->start();
  }
};

// ═══════════════════════════════════════════════════════════
// COMMAND CALLBACKS — Flutter → ESP32
// ═══════════════════════════════════════════════════════════

class CommandCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic* pCharacteristic) {
    String command = pCharacteristic->getValue().c_str();

    Serial.print("📥 أمر مستقبَل: ");
    Serial.println(command);

    // ── LED ALERT — عند اكتشاف الجفاف ───────────────────
    if (command == "LED_ON") {
      Serial.println("💡 جفاف مكتشف — تشغيل LED");
      digitalWrite(LED_PIN, HIGH);  // يضيء
      delay(5000);                  // يبقى 5 ثواني
      digitalWrite(LED_PIN, LOW);   // يطفأ
      Serial.println("💡 LED أُطفئ");
    }
  }
};

// ═══════════════════════════════════════════════════════════
// READ SENSORS
// ═══════════════════════════════════════════════════════════

// ── DHT22 — Air Temperature + Humidity ───────────────────
void readDHT22() {
  airTemperature = dht.readTemperature();
  airHumidity    = dht.readHumidity();

  if (isnan(airTemperature) || isnan(airHumidity)) {
    Serial.println("⚠️ خطأ DHT22 — تحقق من التوصيل");
    airTemperature = 0.0;
    airHumidity    = 0.0;
    return;
  }

  Serial.print("🌡️ Air Temp: ");
  Serial.print(airTemperature);
  Serial.print("°C  |  💧 Humidity: ");
  Serial.print(airHumidity);
  Serial.println("%");
}

// ── MLX90614 — Skin Temperature (Infrared) ───────────────
void readMLX90614() {
  bodyTemperature = mlx.readObjectTempC();

  if (isnan(bodyTemperature)) {
    Serial.println("⚠️ خطأ MLX90614 — تحقق من I2C");
    bodyTemperature = 0.0;
    return;
  }

  Serial.print("🌡️ Skin Temp: ");
  Serial.print(bodyTemperature);
  Serial.println("°C");
}

// ── GSR — Skin Conductance ────────────────────────────────
// Dataset range: 0.5 → 2.4 µS
void readGSR() {
  int rawValue  = analogRead(GSR_PIN);
  float voltage = rawValue * (3.3 / 4095.0);

  // تعديل لمطابقة نطاق Dataset (0.5 → 2.4 µS)
  skinConductance = (voltage / 3.3) * 3.0;
  skinConductance = constrain(skinConductance, 0.5, 2.4);

  Serial.print("⚡ Skin Conductance: ");
  Serial.print(skinConductance);
  Serial.println(" µS");
}

// ── FDC1004 — Electrical Capacitance ─────────────────────
// ⚠️ Sensor not available — waiting from AliExpress
// Using const value in Dataset range (20.3 → 79.8 pF)
void readFDC1004() {
  capacitance = 45.0;  // ✅ const للاختبار

  Serial.print("⚡ Capacitance (const): ");
  Serial.print(capacitance);
  Serial.println(" pF");
}

// ═══════════════════════════════════════════════════════════
// SEND DATA VIA BLE — ESP32 → Flutter
// ═══════════════════════════════════════════════════════════

void sendDataBLE() {
  if (!deviceConnected) {
    Serial.println("⚠️ لا يوجد جهاز متصل — لم يتم الإرسال");
    return;
  }

  // ── بناء CSV String ──────────────────────────────────
  String data = "";
  data += "Body Temp :"               + String(bodyTemperature, 1);
  data += ",Air Temp :"               + String(airTemperature,  1);
  data += ",Air Humidity :"           + String(airHumidity,     1);
  data += ",skin conductance :"       + String(skinConductance, 2);
  data += ",Electrical Capacitance :" + String(capacitance,     2);

  // مثال:
  // "Body Temp :36.5,Air Temp :25.0,Air Humidity :55.0,
  //  skin conductance :1.50,Electrical Capacitance :45.00"

  // ── إرسال عبر BLE Notify ─────────────────────────────
  pDataCharacteristic->setValue(data.c_str());
  pDataCharacteristic->notify();

  Serial.print("📤 BLE Data Sent: ");
  Serial.println(data);
}

// ═══════════════════════════════════════════════════════════
// SETUP
// ═══════════════════════════════════════════════════════════

void setup() {
  Serial.begin(115200);
  Serial.println("🚀 بدء تشغيل السوار الذكي...");
  Serial.println("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");

  // ── LED ───────────────────────────────────────────────
  pinMode(LED_PIN, OUTPUT);
  digitalWrite(LED_PIN, LOW);
  Serial.println("✅ LED جاهز");

  // ── DHT22 ─────────────────────────────────────────────
  dht.begin();
  Serial.println("✅ DHT22 جاهز");

  // ── MLX90614 ──────────────────────────────────────────
  Wire.begin(SDA_PIN, SCL_PIN);
  if (!mlx.begin()) {
    Serial.println("⚠️ MLX90614 غير موجود — تحقق من I2C");
  } else {
    Serial.println("✅ MLX90614 جاهز");
  }

  // ── FDC1004 ───────────────────────────────────────────
  Serial.println("⚠️ FDC1004 غير متوفر — نستخدم const = 45.0 pF");

  // ── BLE ───────────────────────────────────────────────
  BLEDevice::init("SmartBracelet");
  BLEServer* pServer = BLEDevice::createServer();
  pServer->setCallbacks(new ServerCallbacks());

  BLEService* pService = pServer->createService(SERVICE_UUID);

  // Data Characteristic — NOTIFY (ESP32 → Flutter)
  pDataCharacteristic = pService->createCharacteristic(
    CHAR_DATA_UUID,
    BLECharacteristic::PROPERTY_NOTIFY
  );
  pDataCharacteristic->addDescriptor(new BLE2902());

  // Command Characteristic — WRITE (Flutter → ESP32)
  pCmdCharacteristic = pService->createCharacteristic(
    CHAR_CMD_UUID,
    BLECharacteristic::PROPERTY_WRITE
  );
  pCmdCharacteristic->setCallbacks(new CommandCallbacks());

  pService->start();

  BLEAdvertising* pAdvertising = BLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_UUID);
  pAdvertising->start();

  Serial.println("✅ BLE يعمل — السوار جاهز للاتصال");
  Serial.println("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
}

// ═══════════════════════════════════════════════════════════
// LOOP — كل ثانية
// ═══════════════════════════════════════════════════════════

void loop() {
  Serial.println("━━━━━━━━━━━ قراءة جديدة ━━━━━━━━━━━");

  readDHT22();     // Air Temp + Humidity
  readMLX90614();  // Skin Temp (Infrared)
  readGSR();       // Skin Conductance
  readFDC1004();   // Capacitance (const 45.0 pF)
  sendDataBLE();   // إرسال CSV عبر BLE

  delay(1000);     // انتظار ثانية
}
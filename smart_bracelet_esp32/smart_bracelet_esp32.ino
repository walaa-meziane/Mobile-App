// =============================================
// DehydrAlert Smart Bracelet
// Board  : ESP32-C3 Super Mini
// MLX90614 : REAL data
// DHT22    : simulated (no resistor)
// GSR      : REAL data
// FDC1004  : simulated (not mounted)
// =============================================

#include <Arduino.h>
#include <DHT.h>
#include <Wire.h>
#include <Adafruit_MLX90614.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>

// ── Pins ──────────────────────────────────────
#define DHT_PIN        4
#define DHT_TYPE       DHT22
#define GSR_PIN        1
#define VIBRATION_PIN  5
#define SDA_PIN        8
#define SCL_PIN        9

// ── BLE UUIDs ─────────────────────────────────
#define SERVICE_UUID   "c46bb7f3-5714-4626-8059-f108cf205ebb"
#define CHAR_DATA_UUID "37d5c3b7-f32d-4192-bc70-5da51525710b"
#define CHAR_CMD_UUID  "f12f8996-f25b-42ed-948e-23dc1ea9dc63"

// ── Objects ────────────────────────────────────
DHT dht(DHT_PIN, DHT_TYPE);
Adafruit_MLX90614 mlx;

// ── Global Variables ───────────────────────────
float bodyTemperature = 0.0;
float airTemperature  = 0.0;
float airHumidity     = 0.0;
float skinConductance = 0.0;
float capacitance     = 0.0;
bool  deviceConnected = false;

BLECharacteristic *pDataCharacteristic;
BLECharacteristic *pCmdCharacteristic;

// ══════════════════════════════════════════════
// BLE CALLBACKS
// ══════════════════════════════════════════════

class ServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer* pServer) {
    deviceConnected = true;
    Serial.println("BLE connected");
  }
  void onDisconnect(BLEServer* pServer) {
    deviceConnected = false;
    Serial.println("BLE disconnected - restarting...");
    BLEDevice::getAdvertising()->start();
  }
};

class CommandCallbacks : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *pCharacteristic) {
    String command = pCharacteristic->getValue().c_str();
    Serial.print("Command: ");
    Serial.println(command);
    if (command == "VIBRATE") {
      for (int i = 0; i < 3; i++) {
        digitalWrite(VIBRATION_PIN, HIGH); delay(800);
        digitalWrite(VIBRATION_PIN, LOW);  delay(400);
      }
    }
  }
};

// ══════════════════════════════════════════════
// SENSOR FUNCTIONS
// ══════════════════════════════════════════════

// ── MLX90614 — REAL ───────────────────────────
void readMLX90614() {
  bodyTemperature = mlx.readObjectTempC();
  if (isnan(bodyTemperature) || bodyTemperature < 15.0 || bodyTemperature > 50.0) {
    Serial.println("MLX90614 read error");
    bodyTemperature = 0.0;
    return;
  }
  Serial.print("Body Temp : ");
  Serial.print(bodyTemperature, 2);
  Serial.println(" C  [REAL]");
}

// ── DHT22 — SIMULATED ─────────────────────────
// Realistic room values: 20-30°C | 40-70%
static float fakeTemp = 24.0f;
static float fakeHum  = 55.0f;

void readDHT22() {
  fakeTemp += (random(-20, 20)) / 100.0f;
  fakeHum  += (random(-30, 30)) / 100.0f;
  fakeTemp  = constrain(fakeTemp, 20.0f, 32.0f);
  fakeHum   = constrain(fakeHum,  35.0f, 75.0f);

  airTemperature = fakeTemp;
  airHumidity    = fakeHum;

  Serial.print("Air Temp  : ");
  Serial.print(airTemperature, 1);
  Serial.print(" C   Humidity : ");
  Serial.print(airHumidity, 1);
  Serial.println(" %  [SIM]");
}

// ── GSR — REAL ────────────────────────────────
void readGSR() {
  int   raw     = analogRead(GSR_PIN);
  float voltage = raw * (3.3f / 4095.0f);

  skinConductance = constrain(
    (1.0f / (voltage + 0.01f)) * 10.0f,
    0.0f, 100.0f
  );

  Serial.print("GSR       : ");
  Serial.print(skinConductance, 2);
  Serial.print(" uS  (RAW=");
  Serial.print(raw);
  Serial.println(")  [REAL]");

  if      (raw > 4000) Serial.println("   -> No finger detected");
  else if (raw > 2000) Serial.println("   -> Dry skin / dehydrated");
  else                 Serial.println("   -> Good conductance / hydrated");
}

// ── FDC1004 — SIMULATED ───────────────────────
// Dehydrated: 5-12 pF | Warning: 13-19 pF | Hydrated: 20-30 pF
static float fakeCapac = 20.0f;

void readFDC1004() {
  fakeCapac += (random(-30, 30)) / 100.0f;
  fakeCapac  = constrain(fakeCapac, 16.0f, 25.0f);
  capacitance = fakeCapac;

  Serial.print("Capac     : ");
  Serial.print(capacitance, 2);
  Serial.print(" pF  [SIM]  -> ");

  if      (capacitance < 12.0f) Serial.println("Dehydrated");
  else if (capacitance < 20.0f) Serial.println("Normal");
  else                           Serial.println("Well hydrated");
}

// ── BLE Send ──────────────────────────────────
void sendDataBLE() {
  if (!deviceConnected) {
    Serial.println("No BLE device connected");
    return;
  }

  // Format must match Flutter parsing
  String data = "";
  data += "BodyTemp:"  + String(bodyTemperature, 1);
  data += ",AirTemp:"  + String(airTemperature,  1);
  data += ",Humidity:" + String(airHumidity,     1);
  data += ",GSR:"      + String(skinConductance, 2);
  data += ",Capac:"    + String(capacitance,     2);

  pDataCharacteristic->setValue(data.c_str());
  pDataCharacteristic->notify();

  Serial.print("BLE Sent  : ");
  Serial.println(data);
}

// ══════════════════════════════════════════════
// SETUP
// ══════════════════════════════════════════════
void setup() {
  Serial.begin(115200);
  delay(1500);

  Serial.println("==============================");
  Serial.println("  DehydrAlert - ESP32-C3 Mini  ");
  Serial.println("==============================");

  // Vibration pin
  pinMode(VIBRATION_PIN, OUTPUT);
  digitalWrite(VIBRATION_PIN, LOW);

  // DHT22 - internal pull-up (no resistor needed)
  pinMode(DHT_PIN, INPUT_PULLUP);
  dht.begin();
  delay(2000);
  Serial.println("DHT22 ready (simulated mode)");

  // I2C
  Wire.begin(SDA_PIN, SCL_PIN);
  Wire.setClock(100000);
  Serial.println("I2C ready  (SDA=GPIO8 SCL=GPIO9)");

  // MLX90614
  if (!mlx.begin()) {
    Serial.println("MLX90614 NOT FOUND - check wiring!");
  } else {
    Serial.println("MLX90614 ready");
  }

  // ADC for GSR
  analogReadResolution(12);
  analogSetAttenuation(ADC_11db);
  Serial.println("GSR ready  (GPIO1)");

  // BLE
  BLEDevice::init("DehydrAlert");
  BLEServer *pServer = BLEDevice::createServer();
  pServer->setCallbacks(new ServerCallbacks());

  BLEService *pService = pServer->createService(SERVICE_UUID);

  pDataCharacteristic = pService->createCharacteristic(
    CHAR_DATA_UUID, BLECharacteristic::PROPERTY_NOTIFY);
  pDataCharacteristic->addDescriptor(new BLE2902());

  pCmdCharacteristic = pService->createCharacteristic(
    CHAR_CMD_UUID, BLECharacteristic::PROPERTY_WRITE);
  pCmdCharacteristic->setCallbacks(new CommandCallbacks());

  pService->start();
  BLEDevice::getAdvertising()->addServiceUUID(SERVICE_UUID);
  BLEDevice::getAdvertising()->setScanResponse(true);
  BLEDevice::getAdvertising()->start();

  Serial.println("BLE ready  -> 'DehydrAlert'");
  Serial.println("==============================");
  Serial.println("All systems GO!");
  Serial.println("==============================");
}

// ══════════════════════════════════════════════
// LOOP
// ══════════════════════════════════════════════
void loop() {
  Serial.println("\n--- New Reading ---");

  readMLX90614();
  readDHT22();
  readGSR();
  readFDC1004();
  sendDataBLE();

  delay(3000);
}


// BIBLIOTIQUE

#include <Arduino.h>          
#include <DHT.h>              
#include <Wire.h>             
#include <BLEDevice.h>        
#include <BLEServer.h>        
#include <BLEUtils.h>         
#include <BLE2902.h>          




#define DHT_PIN        4      
#define DHT_TYPE       DHT22  
#define LM35_PIN       34     
#define GSR_PIN        35     
#define VIBRATION_PIN  5      
#define SDA_PIN        21     
#define SCL_PIN        22    

void setup() {

  Serial.begin(115200);           
  Serial.println("🚀 بدء تشغيل السوار الذكي...");

  pinMode(VIBRATION_PIN, OUTPUT);  
  digitalWrite(VIBRATION_PIN, LOW); 

  dht.begin();                    
  Serial.println("✅ DHT22 جاهز");

  Wire.begin(SDA_PIN, SCL_PIN);    
  Serial.println("✅ I2C جاهز للـ FDC1004");

  BLEDevice::init("SmarBracelet");            
  BLEServer *pServer = BLEDevice::createServer();  
  pServer->setCallbacks(new ServerCallbacks());    /

  BLEService *pService = pServer->createService(SERVICE_UUID); 

  pDataCharacteristic = pService->createCharacteristic(
    CHAR_DATA_UUID,
    BLECharacteristic::PROPERTY_NOTIFY    
  );
  pDataCharacteristic->addDescriptor(new BLE2902());

  
  pCmdCharacteristic = pService->createCharacteristic(
    CHAR_CMD_UUID,
    BLECharacteristic::PROPERTY_WRITE    
  );
  pCmdCharacteristic->setCallbacks(new CommandCallbacks()); 

 ──
  pService->start();                           
  BLEAdvertising *pAdvertising = BLEDevice::getAdvertising(); 
  pAdvertising->addServiceUUID(SERVICE_UUID);  
  pAdvertising->start();                       

  Serial.println("✅ BLE يعمل - السوار جاهز للاتصال");
  Serial.println("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
}

#define SERVICE_UUID        "c46bb7f3-5714-4626-8059-f108cf205ebb"  
#define CHAR_DATA_UUID      "37d5c3b7-f32d-4192-bc70-5da51525710b"  
#define CHAR_CMD_UUID       "f12f8996-f25b-42ed-948e-23dc1ea9dc63" 

#define FDC1004_ADDR        0x50   

DHT dht(DHT_PIN, DHT_TYPE);   

float bodyTemperature  = 0.0;  
float airTemperature   = 0.0;  
float airHumidity      = 0.0;  
float skinConductance  = 0.0;  
float capacitance      = 0.0;  
bool deviceConnected = false; 

BLECharacteristic *pDataCharacteristic;  
BLECharacteristic *pCmdCharacteristic;   
class ServerCallbacks : public BLEServerCallbacks {

  void onConnect(BLEServer* pServer) {
    deviceConnected = true;                          
    Serial.println("✅ Device connects via Bluetooth");   
  }

  void onDisconnect(BLEServer* pServer) {
    deviceConnected = false;                            
    Serial.println("❌ Connection lost, advertising in progress"); 
    BLEDevice::getAdvertising()->start();               
  }
};
void readLM35() {
  int rawValue = analogRead(LM35_PIN);          
  float voltage = rawValue * (3.3 / 4095.0);   
  bodyTemperature = voltage * 100.0;           

  Serial.print("🌡️ حرارة الجسم: ");
  Serial.print(bodyTemperature);
  Serial.println(" °C");
}
 
void readDHT22() {
  airTemperature = dht.readTemperature();   
  airHumidity    = dht.readHumidity();      

  if (isnan(airTemperature) || isnan(airHumidity)) {
    Serial.println("⚠️ خطأ في قراءة DHT22 - تحقق من التوصيل");
    airTemperature = 0.0;   
    airHumidity    = 0.0;
    return;                  
  }

  Serial.print("🌡️ حرارة الجو: ");
  Serial.print(airTemperature);
  Serial.print(" °C  |  💧 الرطوبة: ");
  Serial.print(airHumidity);
  Serial.println(" %");
}
 
void readGSR() {
  int rawValue   = analogRead(GSR_PIN);           
  float voltage  = rawValue * (3.3 / 4095.0);    
  skinConductance = (voltage / 3.3) * 100.0;     
  Serial.print("⚡ التوصيل الكهربائي للجلد: ");
  Serial.print(skinConductance);
  Serial.println(" µS");
}
 
void readFDC1004() {

  Wire.beginTransmission(FDC1004_ADDR);  
  Wire.write(0x0C);                       
  Wire.write(0x1C);                       
  Wire.write(0x00);                       
  Wire.endTransmission();                 

  delay(20);   

  Wire.beginTransmission(FDC1004_ADDR);  
  Wire.write(0x0F);                       
  Wire.write(0x05);                       
  Wire.write(0xA0);                       
  Wire.endTransmission();                 

  delay(20);  

  Wire.beginTransmission(FDC1004_ADDR);  
  Wire.write(0x00);                       
  Wire.endTransmission();                 

  Wire.requestFrom(FDC1004_ADDR, 3);     

  if (Wire.available() == 3) {            
    byte msb    = Wire.read();           
    byte lsb    = Wire.read();            
    byte offset = Wire.read();            

    int rawCapacitance = ((msb << 8) | lsb);        
    capacitance = rawCapacitance / 524288.0 * 15.0; 

  } else {
    Serial.println("⚠️ خطأ في قراءة FDC1004 - تحقق من توصيل I2C");
    capacitance = 0.0;   
  }

  Serial.print("⚡ السعة الكهربائية للجلد: ");
  Serial.print(capacitance);
  Serial.println(" pF");
}

void sendDataBLE() {

  
  if (!deviceConnected) {
    Serial.println("⚠️ لا يوجد جهاز متصل، لم يتم الإرسال");
    return;   
  }

  String data = "";
  data += "Body Temp :" + String(bodyTemperature, 1);   
  data += ",Air Temp :" + String(airTemperature,  1);  
  data += ",Air Humidity :" + String(airHumidity,     1);  
  data += ",skin conductance :" + String(skinConductance, 2);  
  data += ",Electrical Capacitance :" + String(capacitance,     2);  
 
  pDataCharacteristic->setValue(data.c_str());  
  pDataCharacteristic->notify();                 

  Serial.print("📤 بيانات مُرسَلة: ");
  Serial.println(data);   
}


class CommandCallbacks : public BLECharacteristicCallbacks {

  void onWrite(BLECharacteristic *pCharacteristic) {

    String command = pCharacteristic->getValue().c_str();

    Serial.print("📥 Order received:");
    Serial.println(command);  

    if (command == "VIBRATE") {

      Serial.println("📳 تنفيذ الاهتزاز - تنبيه جفاف الجلد");

      digitalWrite(VIBRATION_PIN, HIGH);  
      delay(1000);                          
      digitalWrite(VIBRATION_PIN, LOW);   
      delay(500);                          
      digitalWrite(VIBRATION_PIN, HIGH);  
      delay(1000);                          
      digitalWrite(VIBRATION_PIN, LOW);   
      delay(500);                          
      digitalWrite(VIBRATION_PIN, HIGH);  
      delay(1000);                          
      digitalWrite(VIBRATION_PIN, LOW); 
    }
  }
};

void loop() {

  Serial.println("━━━━━━━━━━━ قراءة جديدة ━━━━━━━━━━━");

  
  readLM35();      
  readDHT22();     
  readGSR();       
  readFDC1004();   
  sendDataBLE();   
  delay(1000);     
}




/*
 * JE X FYZ / JE Cooler — Firmware V7.3 source.
 * Owns the ESP32-C3 control loop, thermal protection, BLE/P1, RGB, and OTA state machines.
 * Safety contract: preserve cooperative millis() timing, safe outputs, radio ownership,
 * voltage/Peltier transitions, and Local/Online OTA recovery semantics.
 * Version contract: FW_VERSION below must match this filename; keep exactly one active .ino.
 * This V7.3 source has not been compiled, packaged, flashed, or hardware-tested by Code Full.
 * The owner will perform Arduino-ESP32 Core 3.3.7 compilation and device acceptance manually.
 */

#include <Arduino.h>
#include <WiFi.h>
#include <WebServer.h>
#include <HTTPClient.h>
#include <WiFiClientSecure.h>
#include <BLESecurity.h>

#include <Preferences.h>
#include <Adafruit_NeoPixel.h>
#include <math.h>
#include <atomic>
#include <cstring>
#include "esp_heap_caps.h"
#include "esp_system.h"

#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>

#include <Update.h>

// ArduinoDroid auto-generates function prototypes before the sketch body.
// Keep all sketch-scoped enum types visible to those generated prototypes.
enum class OtaState : uint8_t;
enum class OnlineOtaFlow : uint8_t;
enum class OnlineOtaIndicatorNext : uint8_t;
enum class Voltage : uint8_t;
enum class LedMode : uint8_t;
enum class VoltageRequestSource : uint8_t;
enum class AdaptiveProfile : uint8_t;

/**
 * JE X FYZ — #include <Arduino.h>
#include <WiFi.h>
#include <WebServer.h>
#include <HTTPClient.h>
#include <WiFiClientSecure.h>
#include <BLESecurity.h>

#include <Preferences.h>
#include <Adafruit_NeoPixel.h>
#include <math.h>
#include <atomic>
#include <cstring>
#include "esp_heap_caps.h"
#include "esp_system.h"

#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>

#include <Update.h>

// ArduinoDroid auto-generates function prototypes before the sketch body.
// Keep all sketch-scoped enum types visible to those generated prototypes.
enum class OtaState : uint8_t;
enum class OnlineOtaFlow : uint8_t;
enum class OnlineOtaIndicatorNext : uint8_t;
enum class Voltage : uint8_t;
enum class LedMode : uint8_t;
enum class VoltageRequestSource : uint8_t;
enum class AdaptiveProfile : uint8_t;

/**
 * JE X FYZ — V7.3 Firmware
 * ---------------------------------------------------------------------------
 * Target: ESP32-C3 Super Mini / ESP32-C3 Dev Module
 * Framework: Arduino Standard + official Arduino-ESP32 Core 3.3.7
 *
 * Runtime architecture:
 * - Wi-Fi owns the single radio during the boot/OTA window.
 * - BLE starts only after Wi-Fi is fully turned off and settled.
 * - The main loop is cooperative/non-blocking; timed work uses millis().
 * - NTC Hotside is sampled every 1 s and is the universal thermal safety input.
 * - Manual, HOTSIDE Adaptive, and HOTSIDE_BATTERY share one Hotside authority.
 *
 * Cooling contract:
 * - Fan PWM: 25 kHz, 8-bit, 50–100%.
 * - Peltier PWM: 20 kHz, 8-bit; nominal 12 s average-duty soft-start.
 * - Peltier OFF -> ON advances by at most one 8-bit duty count per 47 ms.
 * - A delayed loop never catches up: the next count is timed from the actual step time,
 *   so loop stalls extend the ramp instead of causing a multi-count duty jump.
 * - A voltage transition pauses Peltier at 0% only if its soft-start is still active;
 *   after the existing 1 s guard, that interrupted ramp restarts from 0% with a fresh clock.
 * - If soft-start already completed, keep Peltier PWM at 100% throughout the selector
 *   transition unless a Peltier-OFF command or safety protection stops it.
 * - Adaptive entry/exit returns the selector to 5 V without a separate Peltier OFF/ON cycle.
 *   The rail-transition helper pauses only an active duty-step ramp; a completed ramp stays
 *   at 100%. An explicit OFF command or existing safety/OTA path can still stop the Peltier.
 *
 * Voltage/safety contract:
 * - Physical selector outputs: GPIO4 = 9 V, GPIO3 = 12 V.
 * - Peltier output: GPIO5. Fan output: GPIO6. WS2812: GPIO7.
 * - Selector deadtime: 200 ms. Shared voltage guard: 1 s after completion.
 * - Hotside at/above the configured limit overrides normal cooling requests.
 *
 * Adaptive contract:
 * - Adaptive startup and shutdown both return the hardware to 5 V first.
 * - Adaptive voltage increases in either profile wait 5 s after each completed upward voltage step.
 * - HOTSIDE rises one level at a time after the same 5 s safe upward dwell.
 * - Hotside limit on each Adaptive rail: Peltier OFF, Fan 100%, and a 30 s recovery timer.
 * - If Hotside stays <= hotLimit - 1 C for 5 s before timeout, keep rail and resume Peltier.
 * - An unrecovered 12 V/9 V stage steps down one rail; an unrecovered 5 V stage enters terminal lock.
 * - After thermal step-down, each recovery rail requires 60 s continuously <= hotLimit - 1 C.
 * - LED blinks red for 29 s then blue for the final second at 12 V/9 V; 5 V stays red.
 * - Terminal 5 V lock does not automatically restore voltage; manual restart remains required.
 * - Only the 12 V and 9 V lower-voltage Adaptive safety steps use a timed thermal dwell; 5 V is terminal.
 * - No rapid Hotside-rise/slope protection is present.
 * - HOTSIDE is the default Adaptive profile after boot; HOTSIDE_BATTERY remains a runtime selection only.
 * - HOTSIDE_BATTERY uses phone Battery temperature only inside the safe ceiling.
 * - Battery loss falls back to HOTSIDE runtime behavior without changing profile.
 *
 * Preferences:
 * - Persistent user settings use one shared 10 s quiet-period debounce.
 * - Any new change resets the quiet timer.
 * - After 10 s without change, only settings different from the persisted shadow are written.
 * - Adaptive Profile is runtime-only and is not persisted.
 *
 * OTA contract:
 * - OTA is supervised before normal application work.
 * - OTA safe outputs are all OFF and the physical selector is forced to 5 V.
 * - Local OTA uses the boot SoftAP; Online OTA uses the approved GitHub BIN URL.
 * - Normal RGB animation state is synchronized through an atomic mode/phase/cycle snapshot emitted at BLE transmission time.
 * - Safety/OTA LED indications remain higher priority than decorative RGB animation.
 *
 * OTA indicators are state-machine driven and never use blocking delays.
 *
 * Validation boundary:
 * - This file has been statically/model audited in the repository.
 * - ArduinoDroid/Core 3.3.7 compilation and physical ESP32 validation are
 *   separate required validation layers and are not implied by this source pass.
 * ---------------------------------------------------------------------------
 */

static constexpr char FW_VERSION[] = "V7.3";

// ============================================================================
// ========================== HEAP DIAGNOSTIC BUILD ===========================
// Diagnostic-only heap instrumentation used at named runtime checkpoints. It detects heap-integrity faults but is not physical validation.
// ============================================================================
static bool heapDiagPostAdvertisingActive = false;
static uint8_t heapDiagPostAdvertisingChecks = 0;
static uint32_t heapDiagPostAdvertisingStartedAt = 0;

static void runHeapCheck(const char* checkpointLabel) {
  Serial.print("[HEAP_CHECK] ");
  Serial.print(checkpointLabel);
  Serial.print(" | Free: ");
  Serial.print(ESP.getFreeHeap());
  Serial.print(" | Result: ");

  const bool intact = heap_caps_check_integrity_all(true);
  Serial.println(intact ? "OK" : "CORRUPTED");
  if (!intact) {
    Serial.println("[HEAP_CHECK] CORRUPTION DETECTED - STOPPING DIAGNOSTIC CHECKPOINTS");
    Serial.flush();
  }
}

static void scheduleHeapDiagPostAdvertisingChecks() {
  heapDiagPostAdvertisingActive = true;
  heapDiagPostAdvertisingChecks = 0;
  heapDiagPostAdvertisingStartedAt = millis();
}

static void processHeapDiagPostAdvertisingChecks() {
  if (!heapDiagPostAdvertisingActive) return;

  const uint32_t elapsed = millis() - heapDiagPostAdvertisingStartedAt;
  if ((heapDiagPostAdvertisingChecks & 0x01U) == 0 && elapsed >= 1000U) {
    heapDiagPostAdvertisingChecks |= 0x01U;
    runHeapCheck("CP15_1S_AFTER_ADVERTISING");
  }

  if ((heapDiagPostAdvertisingChecks & 0x02U) == 0 && elapsed >= 30000U) {
    heapDiagPostAdvertisingChecks |= 0x02U;
    runHeapCheck("CP16_30S_AFTER_ADVERTISING");
    heapDiagPostAdvertisingActive = false;
  }
}

// ======================== END HEAP DIAGNOSTIC BUILD ========================

static constexpr char PROTOCOL_VERSION[] = "P1";
static constexpr char BLE_NAME[] = "JE X FYZ";

static constexpr char SERVICE_UUID[] = "6f1c0001-7f35-4d0f-9b9a-7e9b2f5c1001";
static constexpr char RX_UUID[]      = "6f1c0002-7f35-4d0f-9b9a-7e9b2f5c1001";
static constexpr char TX_UUID[]      = "6f1c0003-7f35-4d0f-9b9a-7e9b2f5c1001";

static constexpr uint8_t PIN_NTC     = 0;
static constexpr uint8_t PIN_TOUCH   = 1;
static constexpr uint8_t PIN_12V     = 3;
static constexpr uint8_t PIN_9V      = 4;
// Physical output mapping contract (ESP32-C3):
// GPIO5 = PELTIER output, GPIO6 = FAN output.
// App BLE tokens remain logical: FAN:* drives FAN, PELTIER:* drives PELTIER.
static constexpr uint8_t PIN_PELTIER = 5;
static constexpr uint8_t PIN_FAN     = 6;
static_assert(PIN_PELTIER == 5 && PIN_FAN == 6,
              "JE X FYZ output mapping contract violated");
static constexpr uint8_t PIN_LED     = 7;
static constexpr uint8_t LED_COUNT   = 8;

static constexpr uint8_t OUTPUT_ON  = HIGH;
static constexpr uint8_t OUTPUT_OFF = LOW;

static constexpr char AP_SSID[]     = "JE X FYZ";

static constexpr char AP_PASSWORD[] = "0987654321";

// ============================================================================
// ============================ OTA SAFETY LOCK ==============================
// OTA is release-critical. Keep this section near the top of the file.
// Never remove or bypass OTA startup, OTA priority, OTA diagnostics, safe
// outputs, finalization, or boot-partition activation during feature changes.
// Every future firmware change must pass the OTA safety audit and build.
// ============================================================================
static constexpr uint32_t BOOT_AP_TIMEOUT_MS          = 10000;
static constexpr uint32_t BOOT_AP_HARD_LIMIT_MS       = 60000;
static constexpr uint32_t LED_FRAME_INTERVAL_MS       = 33;
static constexpr uint32_t OTA_RESTART_DELAY_MS        = 1200;
static constexpr uint32_t OTA_FAILURE_INDICATOR_MS    = 1000;
static constexpr uint32_t WIFI_CONNECT_TIMEOUT_MS     = 15000;
static constexpr uint8_t WIFI_CONNECT_MAX_ATTEMPTS      = 3;
static constexpr uint32_t ONLINE_OTA_HTTP_TIMEOUT_MS  = 60000;
static constexpr uint32_t ONLINE_OTA_RESULT_INDICATOR_MS = 1000;
static constexpr uint32_t OTA_MAX_FIRMWARE_BYTES     = 1792UL * 1024UL;
static_assert(OTA_MAX_FIRMWARE_BYTES <= 2 * 1024 * 1024,
              "OTA SAFETY: firmware limit exceeded");

// ============================================================================
// ======================= OTA STATE / PRIORITY LOCK =========================
// These declarations intentionally precede application feature state.
// ============================================================================
enum class OtaState : uint8_t {
  IDLE,
  BOOT_AP,
  LOCAL_UPLOAD,
  CLOUD_CONNECTING,
  CLOUD_DOWNLOADING,
  CLOUD_APPLYING,
  SUCCESS,
  FAILED,
};

enum class OnlineOtaFlow : uint8_t {
  IDLE,
  RADIO_TEARDOWN,
  WIFI_CONNECTING,
  DOWNLOAD,
  FLASH_FINALIZE,
};

enum class OnlineOtaIndicatorNext : uint8_t {
  NONE,
  PREPARE_DOWNLOAD,
  DOWNLOAD,
  FLASH_FINALIZE,
  RESTART,
  RECOVER,
};

static bool serviceOtaPriority();
static void processPendingOnlineOtaStart();

// ========================== END OTA PRIORITY LOCK ===========================

static constexpr size_t BLE_TX_QUEUE_SIZE = 48;
static constexpr size_t BLE_RX_QUEUE_SIZE = 8;
static constexpr size_t BLE_RX_BUFFER_SIZE = 512;
static constexpr uint32_t BLE_TX_INTERVAL_MS = 15;
// Internal marker resolved when it reaches the BLE notification boundary.
static constexpr char LED_SYNC_QUEUE_MARKER[] = "__JEXFYZ_LED_SYNC_SNAPSHOT__";
static constexpr uint32_t ONLINE_OTA_START_WAIT_MS = 1500;
static constexpr uint32_t BLE_START_RETRY_MS = 750;
static constexpr uint8_t BLE_START_MAX_ATTEMPTS = 8;

static constexpr float NTC_FIXED_OHMS    = 10000.0f;
static constexpr float NTC_NOMINAL_OHMS  = 10000.0f;
static constexpr float NTC_NOMINAL_C     = 25.0f;
static constexpr float NTC_BETA          = 3950.0f;
static constexpr uint32_t NTC_READ_INTERVAL_MS = 1000;
static constexpr uint32_t NTC_FAULT_LOW_MV  = 50;
static constexpr uint32_t NTC_FAULT_HIGH_MV = 3290;

static constexpr uint32_t VOLTAGE_GUARD_MS             = 1000;
static constexpr uint32_t VOLTAGE_DEADTIME_MS           = 200;
// HOTSIDE Adaptive safety dwell: 30 seconds at 12 V and 9 V only.
// 5 V is terminal with continuous red lock indication until re-arm.
// Manual Hotside protection has no time limit; red blink persists until re-arm.
static constexpr uint32_t HOT_PELTIER_OFF_MS          = 30000;
static constexpr uint32_t HOT_LIMIT_LED_BLINK_INTERVAL_MS = 250;
static constexpr uint32_t HOT_LIMIT_REARM_GREEN_INTERVAL_MS = 250;
static constexpr uint8_t HOT_LIMIT_REARM_GREEN_BLINKS = 2;
static constexpr uint32_t HOT_LIMIT_REARM_GREEN_DURATION_MS = 1000;
static constexpr uint32_t BATTERY_VALID_TTL_MS          = 5000;
static constexpr uint32_t SETTINGS_SAVE_DEBOUNCE_MS     = 10000;
// Adaptive state feedback uses three non-blocking 250 ms ON phases separated by OFF phases.
static constexpr uint32_t ADAPTIVE_STATE_INDICATOR_PHASE_MS = 250;
static constexpr uint8_t ADAPTIVE_STATE_INDICATOR_BLINKS = 3;
static constexpr uint32_t ADAPTIVE_STATE_INDICATOR_DURATION_MS =
    ADAPTIVE_STATE_INDICATOR_PHASE_MS *
    (ADAPTIVE_STATE_INDICATOR_BLINKS * 2UL);
static constexpr uint32_t ADAPTIVE_STATE_ON_COLOR = 0xFF8000;
static constexpr uint32_t ADAPTIVE_STATE_OFF_COLOR = 0xFFFFFF;
static constexpr uint32_t BLE_RADIO_SETTLE_MS = 50;
static constexpr uint32_t WIFI_OFF_SETTLE_MS = 160;

static constexpr int HOT_LIMIT_MIN = 40;
static constexpr int HOT_LIMIT_MAX = 50;
static constexpr int BATTERY_LIMIT_MIN = 20;
static constexpr int BATTERY5_LIMIT_MAX = 30;
static constexpr int BATTERY12_LIMIT_MIN = 30;
static constexpr int BATTERY12_LIMIT_MAX = 40;

static constexpr uint8_t FAN_PWM_MIN = 50;
static constexpr uint8_t FAN_PWM_MAX = 100;
static constexpr uint8_t FAN_PWM_STEP = 10;
static constexpr uint32_t FAN_PWM_FREQ = 25000;
static constexpr uint8_t FAN_PWM_RESOLUTION = 8;
static constexpr uint32_t PELTIER_PWM_FREQ = 20000;
static constexpr uint8_t PELTIER_PWM_RESOLUTION = 8;
// BEGIN HOST-TESTED PELTIER SOFT-START HELPERS
static constexpr uint32_t PELTIER_SOFT_START_MS = 12000UL;
static constexpr uint32_t PELTIER_SOFT_START_STEP_INTERVAL_MS =
    PELTIER_SOFT_START_MS / 255UL;

static bool peltierSoftStartStepDue(uint32_t nowMs, uint32_t lastStepMs) {
  return static_cast<uint32_t>(nowMs - lastStepMs) >=
         PELTIER_SOFT_START_STEP_INTERVAL_MS;
}

static uint8_t nextPeltierSoftStartDuty(uint8_t currentDuty) {
  return currentDuty < 255U
             ? static_cast<uint8_t>(currentDuty + 1U)
             : 255U;
}
// END HOST-TESTED PELTIER SOFT-START HELPERS
// Use the established post-voltage guard as Peltier rail-settle time.
static constexpr uint32_t PELTIER_VOLTAGE_SETTLE_MS = VOLTAGE_GUARD_MS;
// Battery zone hysteresis prevents small sensor noise from chattering the target voltage around configured thresholds.
static constexpr float BATTERY_HYSTERESIS_C = 0.5f;
// Rapid Hotside-rise protection is intentionally absent; Hotside temperature limit is the sole thermal safety authority.

WebServer webServer(80);
Preferences prefs;

// Persistent 5V rail interlock. A failed NVS open fails closed for this boot.
bool voltageLockActive = false;
bool voltageLockSaved = false;
bool persistedVoltageLock = false;
Adafruit_NeoPixel leds(LED_COUNT, PIN_LED, NEO_GRB + NEO_KHZ800);

BLEServer* bleServer = nullptr;
BLECharacteristic* rxCharacteristic = nullptr;
BLECharacteristic* txCharacteristic = nullptr;
volatile bool bleClientConnected = false;
String bleTxQueue[BLE_TX_QUEUE_SIZE];
size_t bleTxHead = 0;
size_t bleTxTail = 0;
size_t bleTxCount = 0;
uint32_t bleNextNotifyAt = 0;
uint32_t bleTxOverflowCount = 0;

char bleRxQueue[BLE_RX_QUEUE_SIZE][BLE_RX_BUFFER_SIZE];
std::atomic<size_t> bleRxHead{0};
std::atomic<size_t> bleRxTail{0};

volatile bool bleQueueResetPending = false;

bool onlineOtaStartPending = false;
uint32_t onlineOtaRequestedAt = 0;
uint8_t onlineWifiConnectAttempt = 0;
uint32_t stateSequence = 0;

enum class Voltage : uint8_t {
  V5 = 0,
  V9 = 1,
  V12 = 2,
};

enum class LedMode : uint8_t {
  STATIC = 1,
  BREATH = 2,
  COMET = 4,
  DUAL_CHASE = 5,
  LEFT_RIGHT = 6,
  RAINBOW = 7,
};

static bool isSupportedLedModeId(int value) {
  switch (value) {
    case 1:
    case 2:
    case 4:
    case 5:
    case 6:
    case 7:
      return true;
    default:
      return false;
  }
}

enum class VoltageRequestSource : uint8_t {
  MANUAL,
  TOUCH,
  BATTERY,
  HOTSTEP,
  ADAPTIVE,
  SAFETY,
};

Voltage currentVoltage = Voltage::V5;
Voltage pendingVoltage = Voltage::V5;

bool fanOn = false;
bool peltierOn = false;
// Hardware single-tap direction: 5V -> 9V -> 12V -> 9V -> 5V -> ...
// Touch rail progression derives from currentVoltage; no direction flag is retained.
bool peltierSoftStarting = false;
uint32_t peltierSoftStartLastStepMs = 0;
bool peltierVoltagePauseActive = false;
// Snapshot whether the interrupted transition began during the active 12 s duty-step ramp.
bool peltierVoltageResumeSoftStart = false;
uint8_t lastPeltierDuty = 0;
enum class AdaptiveProfile : uint8_t {
  HOTSIDE_PROTECTION = 0,
  HOTSIDE_BATTERY = 1,
};

bool adaptiveOn = false;
// Adaptive activation is deferred until the mandatory 5 V handoff physically completes.
bool adaptiveStartPending = false;
// Adaptive OFF keeps a safety-gated restore pending through safe-5V handoff; explicit user OFF cancels it.
bool adaptiveStopPending = false;
bool adaptiveStopRestorePeltier = false;
bool adaptiveStopIndicatorPending = false;
Voltage adaptiveCeiling = Voltage::V12;
AdaptiveProfile adaptiveProfile = AdaptiveProfile::HOTSIDE_PROTECTION;

bool ntcValid = false;
float hotsideC = NAN;
uint32_t ntcMv = 0;
uint32_t lastNtcReadMs = 0;
bool batteryValid = false;
float batteryC = NAN;
uint32_t lastBatteryRxMs = 0;
volatile bool batteryLinkLostPending = false;

int hotLimit = 45;
int battery5Limit = 25;
int battery12Limit = 35;

uint8_t fanPwm = 100;

// Adaptive 12 V PWM pacing avoids an immediate low-duty jump after a voltage handoff.
static constexpr uint32_t ADAPTIVE_FAN_DOWNSTEP_INTERVAL_MS = 10000UL;
static constexpr uint32_t ADAPTIVE_FAN_UPSTEP_INTERVAL_MS = 1000UL;
static constexpr uint8_t ADAPTIVE_FAN_STEP_PERCENT = 10;
uint32_t adaptiveFanStepStartedMs = 0;
int8_t adaptiveFanStepDirection = 0;


bool rgbOn = false;
LedMode rgbMode = LedMode::STATIC;
uint8_t rgbBrightness = 100;
uint32_t rgbColor = 0xFFFFFF;

bool settingsDirty = false;
uint32_t settingsDirtyAt = 0;
bool prefsReady = false;

// Persisted-settings shadow state. RAM is authoritative during runtime; NVS is
// updated only after 10 seconds of quiet and only for keys whose value changed.
int persistedHotLimit = 45;
int persistedBattery5Limit = 25;
int persistedBattery12Limit = 35;
bool persistedRgbOn = false;
LedMode persistedRgbMode = LedMode::STATIC;
uint8_t persistedRgbBrightness = 100;
uint32_t persistedRgbColor = 0xFFFFFF;

bool voltageLockRejectionFlashActive = false;
uint32_t voltageLockRejectionFlashStartedAt = 0;
uint8_t voltageLockRejectionFlashLastPhase = 0xFF;

bool voltageTransition = false;
uint32_t voltageTransitionAt = 0;
VoltageRequestSource voltageTransitionSource = VoltageRequestSource::MANUAL;
uint32_t lastVoltageTransitionCompleteMs = 0;
bool voltageGuardArmed = false;

String lastSafetyReasonSent;

bool voltageIndicatorActive = false;
uint32_t voltageIndicatorUntil = 0;
uint32_t lastLedFrameAtMs = 0;

bool hotProtectionActive = false;
bool adaptiveHotStepPending = false;
uint32_t peltierHotOffUntilMs = 0;

uint32_t adaptiveHotsideRiseDueMs = 0;
bool manualPeltierSafetyLatch = false;
static constexpr float MANUAL_PELTIER_REARM_HYSTERESIS_C = 1.0f;
static constexpr uint32_t HOTSIDE_REARM_STABLE_MS = 5000UL;
static constexpr uint32_t ADAPTIVE_VOLTAGE_RECOVERY_STABLE_MS = 60000UL;
uint32_t hotsideRearmStableSinceMs = 0;
bool hotsideRearmStableTiming = false;
bool hotsideRearmStable = false;
bool adaptiveThermalRecoveryActive = false;
Voltage adaptiveThermalRecoveryTarget = Voltage::V12;
uint32_t adaptiveVoltageRecoveryStableSinceMs = 0;
bool adaptiveVoltageRecoveryStableTiming = false;

enum class HotsideLimitIndicatorMode : uint8_t {
  NONE,
  ADAPTIVE_DWELL,
  RECOVERY_LOCK,
  REARM_GREEN,
};

HotsideLimitIndicatorMode hotsideLimitIndicatorMode =
    HotsideLimitIndicatorMode::NONE;
uint32_t hotsideLimitIndicatorStartedAt = 0;
uint32_t hotsideLimitIndicatorLastPhase = 0xFFFFFFFFUL;

bool adaptiveStateIndicatorActive = false;
uint32_t adaptiveStateIndicatorStartedAt = 0;
uint32_t adaptiveStateIndicatorLastPhase = 0xFFFFFFFFUL;
uint32_t adaptiveStateIndicatorColor = 0;

// ========================= OTA STATE — PROTECTED ===========================
bool otaActive = false;
OtaState otaState = OtaState::BOOT_AP;
uint32_t otaRestartAt = 0;
uint32_t otaFailureIndicatorUntil = 0;
String otaResult = "NONE";
bool otaResultPending = false;

String cloudSsid;
String cloudPassword;
String cloudUrl;
String cloudVersion;

// Core 3.3.7 exposes the ESP-IDF certificate-bundle attach hook through NetworkClientSecure.
// This wrapper enables the built-in trusted CA bundle without guessing or pinning a GitHub leaf certificate.
WiFiClientSecure cloudClient;
size_t localOtaBytesReceived = 0;
size_t localOtaExpectedBytes = 0;
bool localOtaStarted = false;

bool bleStartPending = true;
uint8_t bleStartAttempts = 0;
uint32_t bleStartRetryAt = 0;
uint32_t cloudPhaseStartedAt = 0;

OnlineOtaFlow onlineOtaFlow = OnlineOtaFlow::IDLE;
bool onlineResultIndicatorActive = false;
uint32_t onlineResultIndicatorStartedAt = 0;
uint32_t onlineResultIndicatorColor = 0;
OnlineOtaIndicatorNext onlineResultIndicatorNext = OnlineOtaIndicatorNext::NONE;
uint32_t onlineResultIndicatorLastPhase = 0xFFFFFFFFUL;
size_t onlineOtaDownloadBytesWritten = 0;
uint32_t onlineOtaDownloadLastDataAt = 0;

bool onlineHttpActive = false;
int onlineHttpResponseCode = 0;
int onlineHttpExpectedBytes = 0;
bool onlineUpdateStarted = false;
bool wifiOffSettlePending = false;
uint32_t wifiOffSettleUntilMs = 0;
uint32_t bleRadioSettleUntilMs = 0;

HTTPClient onlineHttpClient;

// ====================== OTA DIAGNOSTICS — PROTECTED =========================
String otaDiagnosticStage = "IDLE";
String otaDiagnosticError = "NONE";
int otaDiagnosticErrorCode = 0;
uint8_t otaDiagnosticProgress = 0;
uint8_t otaDiagnosticLastPublishedProgress = 255;

// ==================== END OTA DIAGNOSTIC CORE — PROTECTED =================

bool bootApActive = false;
bool bootApPending = true;
uint32_t bootApStartedAt = 0;
bool runtimeFeaturesReady = false;
bool bootApHadClient = false;
bool bootApClientSafe = false;

volatile bool bleCommandGateOpen = false;

uint32_t ledBlinkAt = 0;
bool ledBlinkPhase = false;
std::atomic<bool> bleLedResumePending{false};
// BLE callbacks only signal recovery; the main loop owns advertising API calls.
std::atomic<bool> bleAdvertiseRestartPending{false};

// Local OTA result indicator is separate from normal LED effects.
// Success: green blink for the result window, then restart.
// Failure: red blink through the existing OTA failure indicator path.
bool localOtaResultIndicatorActive = false;
uint32_t localOtaResultIndicatorStartedAt = 0;
uint32_t localOtaResultIndicatorLastPhase = 0xFFFFFFFFUL;

char bleRxBuffer[BLE_RX_BUFFER_SIZE];
size_t bleRxLength = 0;

static void showAll(uint32_t color, uint8_t brightness = 255);
static void sendText(const String& line);
static void sendDelta(const char* key, const String& value);
static void setOtaState(OtaState state);
static const char* otaStateText(OtaState state);
static void sendAck(const String& item, bool ok, const String& reason);
static void sendFullSync();
static void handleCommand(const String& command);
static void feedBleRx(const String& incoming);
static void startBle();
static void startLocalOtaAp();
static void stopLocalOtaAp();
static void startOnlineOta();
static void processOnlineOta();
static bool requestVoltage(Voltage target, VoltageRequestSource source, bool bypassGuard = false);
static bool hotsideProtectionActiveNow();
static void triggerVoltageLockRejectionFlash();
static void activateAdaptiveAfterSafeFiveVolt();
static void publishSafetyReason();
static void evaluateAdaptiveBattery();
static void processAdaptiveFanControl();
static void serviceBleTx();
static void clearBleTxQueue();
static void clearBleRxQueue();static void processBleRxQueue();
static void processPendingOnlineOtaStart();
static void setOtaDiagnosticStage(const String& stage);
static void setOtaDiagnosticProgress(uint8_t progress);
static void setOtaDiagnosticError(int errorCode, const String& error);
static void setOtaResult(const String& result, bool notifyEvent);
static String otaFailureResult(const String& mode, const String& stage, int errorCode, const String& error, uint8_t progress);
static String otaSuccessResult(const String& mode, const String& stage, const String& version);
static void failLocalOta(const String& stage, int errorCode, const String& error);
static void failOnlineOta(const String& stage, int errorCode, const String& error);
static bool validFirmwareVersion(const String& value);
static void clearCloudCredentials();
static void resetBlinkState();
static void startLocalOtaResultIndicator();
static bool processLocalOtaResultIndicator();
static void startAdaptiveStateIndicator(bool adaptiveEnabled);
static bool processAdaptiveStateIndicator();
static void initializeRuntimeFeatures();
static void requestWiFiOffShutdown();
static bool isWiFiOffSettled();
static void processBatteryLinkState();
static void updateBatteryValidity();
static void processAdaptiveHotsideFallback();
static void startHotsideThermalDwellIndicator();
static void startHotsideRecoveryLockIndicator();
static void startHotsideRearmGreenIndicator();
static bool processHotsideLimitIndicator();

static const char* adaptiveProfileText(AdaptiveProfile profile) {
  return profile == AdaptiveProfile::HOTSIDE_PROTECTION
             ? "HOTSIDE"
             : "HOTSIDE_BATTERY";
}

static AdaptiveProfile effectiveAdaptiveProfile() {
  if (adaptiveOn &&
      adaptiveProfile == AdaptiveProfile::HOTSIDE_BATTERY &&
      !batteryValid) {
    return AdaptiveProfile::HOTSIDE_PROTECTION;
  }
  return adaptiveProfile;
}

static const char* voltageToString(Voltage value) {
  switch (value) {
    case Voltage::V5:  return "5V";
    case Voltage::V9:  return "9V";
    case Voltage::V12: return "12V";
  }
  return "5V";
}

static Voltage voltageFromString(String value) {
  value.trim();
  value.toUpperCase();
  if (value == "12V") return Voltage::V12;
  if (value == "9V") return Voltage::V9;
  return Voltage::V5;
}

static bool isHigherVoltage(Voltage a, Voltage b) {
  return static_cast<uint8_t>(a) > static_cast<uint8_t>(b);
}

static Voltage lowerVoltage(Voltage value) {
  if (value == Voltage::V12) return Voltage::V9;
  return Voltage::V5;
}

static Voltage clampToAdaptiveCeiling(Voltage target) {
  return isHigherVoltage(target, adaptiveCeiling) ? adaptiveCeiling : target;
}

static String boolText(bool value) {
  return value ? "ON" : "OFF";
}

static String formatTemperature(float value, bool valid) {
  if (!valid || !isfinite(value)) return "--";
  return String(value, 1);
}

static const char* resetReasonText() {
  switch (esp_reset_reason()) {
    case ESP_RST_UNKNOWN:   return "UNKNOWN";
    case ESP_RST_POWERON:   return "POWER_ON";
    case ESP_RST_EXT:      return "EXTERNAL";
    case ESP_RST_SW:       return "SOFTWARE";
    case ESP_RST_PANIC:    return "PANIC";
    case ESP_RST_INT_WDT:  return "INT_WDT";
    case ESP_RST_TASK_WDT: return "TASK_WDT";
    case ESP_RST_WDT:      return "WDT";
    case ESP_RST_DEEPSLEEP:return "DEEPSLEEP";
    case ESP_RST_BROWNOUT: return "BROWNOUT";
    case ESP_RST_SDIO:     return "SDIO";
    default:               return "UNKNOWN";
  }
}

static bool parseHexColor(String value, uint32_t& output) {
  value.trim();
  if (value.startsWith("#")) value.remove(0, 1);
  if (value.length() != 6) return false;

  uint32_t parsed = 0;
  for (size_t i = 0; i < 6; ++i) {
    const char c = value.charAt(i);
    uint8_t digit = 0;

    if (c >= '0' && c <= '9') {
      digit = static_cast<uint8_t>(c - '0');
    } else if (c >= 'A' && c <= 'F') {
      digit = static_cast<uint8_t>(c - 'A' + 10);
    } else if (c >= 'a' && c <= 'f') {
      digit = static_cast<uint8_t>(c - 'a' + 10);
    } else {
      return false;
    }

    parsed = (parsed << 4) | digit;
  }

  output = parsed;
  return true;
}

static String colorToHex(uint32_t color) {
  char buffer[8];
  snprintf(buffer, sizeof(buffer), "#%06lX", static_cast<unsigned long>(color & 0xFFFFFFUL));
  return String(buffer);
}

static bool parseIntRange(const String& raw, int minValue, int maxValue, int& output) {
  String value = raw;
  value.trim();
  if (value.isEmpty()) return false;

  bool negative = false;
  size_t index = 0;
  if (value.charAt(0) == '-') {
    negative = true;
    index = 1;
  }
  if (index >= value.length()) return false;

  long parsed = 0;
  for (; index < value.length(); ++index) {
    const char c = value.charAt(index);
    if (c < '0' || c > '9') return false;
    parsed = parsed * 10L + static_cast<long>(c - '0');
    if (parsed > 2147483647L) return false;
  }

  if (negative) parsed = -parsed;
  if (parsed < minValue || parsed > maxValue) return false;

  output = static_cast<int>(parsed);
  return true;
}

static bool parseFloatRange(const String& raw, float minValue, float maxValue, float& output) {
  String value = raw;
  value.trim();
  if (value.isEmpty()) return false;

  bool negative = false;
  bool decimalSeen = false;
  bool digitSeen = false;
  size_t index = 0;
  if (value.charAt(0) == '-') {
    negative = true;
    index = 1;
  }
  if (index >= value.length()) return false;

  double integerPart = 0.0;
  double fractionPart = 0.0;
  double fractionScale = 0.1;

  for (; index < value.length(); ++index) {
    const char c = value.charAt(index);
    if (c >= '0' && c <= '9') {
      digitSeen = true;
      const int digit = c - '0';
      if (!decimalSeen) {
        integerPart = integerPart * 10.0 + digit;
        if (integerPart > 1000000.0) return false;
      } else {
        fractionPart += digit * fractionScale;
        fractionScale *= 0.1;
      }
      continue;
    }

    if (c == '.' && !decimalSeen) {
      decimalSeen = true;
      continue;
    }

    return false;
  }

  if (!digitSeen) return false;
  double parsed = integerPart + fractionPart;
  if (negative) parsed = -parsed;
  if (parsed < minValue || parsed > maxValue) return false;

  output = static_cast<float>(parsed);
  return isfinite(output);
}

static void loadSettings() {
  prefsReady = prefs.begin("jexfyz", false);
  if (!prefsReady) {
    voltageLockActive = true;
    voltageLockSaved = false;
    persistedVoltageLock = false;
    return;
  }

  voltageLockActive = prefs.getBool("vLock5V", false);
  persistedVoltageLock = voltageLockActive;
  voltageLockSaved = true;

  hotLimit = constrain(prefs.getInt("hotLimit", 45), HOT_LIMIT_MIN, HOT_LIMIT_MAX);
  battery5Limit = constrain(
      prefs.getInt("batt5", 25),
      BATTERY_LIMIT_MIN,
      BATTERY5_LIMIT_MAX);
  battery12Limit = constrain(
      prefs.getInt("batt12", 35),
      BATTERY12_LIMIT_MIN,
      BATTERY12_LIMIT_MAX);

  if (battery12Limit < battery5Limit + 2) {
    battery12Limit = min(BATTERY12_LIMIT_MAX, battery5Limit + 2);
  }

  rgbOn = prefs.getBool("rgbOn", false);
  const int storedMode = prefs.getUChar("rgbMode", 1);
  // Retire persisted Mirror Pulse (ID 3) and invalid values as Static.
  rgbMode = isSupportedLedModeId(storedMode)
      ? static_cast<LedMode>(storedMode)
      : LedMode::STATIC;
  if (storedMode != static_cast<int>(rgbMode)) {
    prefs.putUChar("rgbMode", static_cast<uint8_t>(rgbMode));
  }
  rgbBrightness = prefs.getUChar("brightness", 100);
  if (rgbBrightness < 1) rgbBrightness = 1;
  if (rgbBrightness > 100) rgbBrightness = 100;

  rgbColor = prefs.getUInt("rgbColor", 0xFFFFFF);
  // Remove retired per-voltage user color keys so old configuration cannot influence current behavior.
  prefs.remove("color5V");
  prefs.remove("color9V");
  prefs.remove("color12V");

  // Purge retired persistent OTA history; OTA result handoff remains event-only.
  prefs.remove("lastOta");

  // Adaptive Profile is runtime-only in V6.3. Discard the legacy persisted key
  // so V5.x configuration cannot override the V6.3 HOTSIDE default.
  prefs.remove("adaptiveProfile");
  adaptiveProfile = AdaptiveProfile::HOTSIDE_PROTECTION;

  // Bridge only the intentional successful-OTA reboot. The key is consumed and
  // deleted immediately on boot; it is not notification history.
  String bootOtaResult = prefs.getString("otaBootResult", "NONE");
  prefs.remove("otaBootResult");
  otaResult = "NONE";
  otaResultPending = false;
  String bootOtaUpper = bootOtaResult;
  bootOtaUpper.toUpperCase();
  if (bootOtaUpper.startsWith("OTA_SUCCESS|")) {
    otaResult = bootOtaResult;
    otaResultPending = true;
  }

  // Initialize the persisted shadow from the exact values loaded from NVS.
  persistedHotLimit = hotLimit;
  persistedBattery5Limit = battery5Limit;
  persistedBattery12Limit = battery12Limit;
  persistedRgbOn = rgbOn;
  persistedRgbMode = rgbMode;
  persistedRgbBrightness = rgbBrightness;
  persistedRgbColor = rgbColor;
}

static bool persistVoltageLockValue(bool desired) {
  if (!prefsReady) { voltageLockSaved = false; return false; }
  if (voltageLockSaved && persistedVoltageLock == desired) return true;
  const size_t written = prefs.putBool("vLock5V", desired);
  if (written != sizeof(bool)) { voltageLockSaved = false; return false; }
  const bool readBack = prefs.getBool("vLock5V", !desired);
  if (readBack != desired) { voltageLockSaved = false; return false; }
  persistedVoltageLock = readBack;
  voltageLockSaved = true;
  return true;
}

static void markSettingsDirty() {
  settingsDirty = true;
  settingsDirtyAt = millis();
}

static bool saveSettingsNow() {
  if (!prefsReady) return false;

  bool allSaved = true;

  if (hotLimit != persistedHotLimit) {
    if (prefs.putInt("hotLimit", hotLimit) == sizeof(int)) {
      persistedHotLimit = hotLimit;
    } else {
      allSaved = false;
    }
  }

  if (battery5Limit != persistedBattery5Limit) {
    if (prefs.putInt("batt5", battery5Limit) == sizeof(int)) {
      persistedBattery5Limit = battery5Limit;
    } else {
      allSaved = false;
    }
  }

  if (battery12Limit != persistedBattery12Limit) {
    if (prefs.putInt("batt12", battery12Limit) == sizeof(int)) {
      persistedBattery12Limit = battery12Limit;
    } else {
      allSaved = false;
    }
  }

  if (rgbOn != persistedRgbOn) {
    if (prefs.putBool("rgbOn", rgbOn) == sizeof(bool)) {
      persistedRgbOn = rgbOn;
    } else {
      allSaved = false;
    }
  }

  if (rgbMode != persistedRgbMode) {
    if (prefs.putUChar("rgbMode", static_cast<uint8_t>(rgbMode)) == sizeof(uint8_t)) {
      persistedRgbMode = rgbMode;
    } else {
      allSaved = false;
    }
  }

  if (rgbBrightness != persistedRgbBrightness) {
    if (prefs.putUChar("brightness", rgbBrightness) == sizeof(uint8_t)) {
      persistedRgbBrightness = rgbBrightness;
    } else {
      allSaved = false;
    }
  }

  if (rgbColor != persistedRgbColor) {
    if (prefs.putUInt("rgbColor", rgbColor) == sizeof(uint32_t)) {
      persistedRgbColor = rgbColor;
    } else {
      allSaved = false;
    }
  }

  if (allSaved) {
    settingsDirty = false;
  } else {
    // Never retry a failed NVS write in a tight loop. A failed write gets a fresh
    // 10-second quiet period before the next bounded retry.
    settingsDirty = true;
    settingsDirtyAt = millis();
  }

  return allSaved;
}

static void processSettingsPersistence() {
  if (settingsDirty &&
      millis() - settingsDirtyAt >= SETTINGS_SAVE_DEBOUNCE_MS) {
    saveSettingsNow();
  }
}

static void setOtaResult(const String& result, bool notifyEvent) {
  otaResult = result;
  otaResultPending = notifyEvent;
}

// Convert the user-facing 0–100% Fan setting into the 8-bit LEDC duty range.
static uint8_t fanDutyFromPercent(uint8_t percent) {
  return static_cast<uint8_t>(lroundf((percent / 100.0f) * 255.0f));
}

// Apply the current Fan ON/OFF state and percentage to the physical GPIO6 PWM channel.
static void writeFanPwm() {
  if (!fanOn) {
    if (runtimeFeaturesReady) {
      ledcWrite(PIN_FAN, 0);
    }
    return;
  }

  ledcWrite(PIN_FAN, fanDutyFromPercent(fanPwm));
}

// Force the Peltier output to 0% and cancel any pending transition resume.
static void stopPeltierOutput() {
  peltierVoltagePauseActive = false;
  peltierVoltageResumeSoftStart = false;
  peltierSoftStarting = false;
  peltierSoftStartLastStepMs = 0;
  if (lastPeltierDuty != 0) {
    ledcWrite(PIN_PELTIER, 0);
    lastPeltierDuty = 0;
  }
}

// Restart the Peltier ramp from 0% whenever the contract requires a fresh soft-start.
static void beginPeltierSoftStart() {
  peltierVoltagePauseActive = false;
  peltierSoftStarting = true;
  peltierSoftStartLastStepMs = millis();
  if (lastPeltierDuty != 0) {
    ledcWrite(PIN_PELTIER, 0);
    lastPeltierDuty = 0;
  }
}

// Pause Peltier only when a voltage change interrupts the active duty-step ramp.
// If the ramp already completed, keep GPIO5 at 100% throughout the rail change.
static void pausePeltierForVoltageTransition() {
  if (!peltierOn) return;

  if (!peltierSoftStarting) {
    peltierVoltagePauseActive = false;
    peltierVoltageResumeSoftStart = false;
    return;
  }

  peltierVoltageResumeSoftStart = true;
  peltierVoltagePauseActive = true;
  peltierSoftStarting = false;
  peltierSoftStartLastStepMs = 0;
  if (runtimeFeaturesReady) {
    ledcWrite(PIN_PELTIER, 0);
  }
  lastPeltierDuty = 0;
}

// Advance one Peltier duty count when its cooperative step interval is due.
static void processPeltierSoftStart() {
  if (!peltierOn) {
    stopPeltierOutput();
    return;
  }

  // During selector handoff, hold PWM at 0% only when an active soft-start
  // was deliberately paused. A Peltier already at 100% keeps running unless
  // the OFF/safety path above has explicitly stopped it.
  if (voltageTransition) {
    if (peltierVoltagePauseActive && lastPeltierDuty != 0) {
      ledcWrite(PIN_PELTIER, 0);
      lastPeltierDuty = 0;
    }
    return;
  }

  // Apply the existing 1 s post-transition guard only to a paused active ramp.
  // Completed ramps never set the pause flag and stay at 100% through selector handoff.
  if (peltierVoltagePauseActive) {
    if (millis() - lastVoltageTransitionCompleteMs < PELTIER_VOLTAGE_SETTLE_MS) {
      return;
    }

    const bool restartSoftStart = peltierVoltageResumeSoftStart;
    peltierVoltagePauseActive = false;
    peltierVoltageResumeSoftStart = false;
    if (restartSoftStart) {
      beginPeltierSoftStart();
    }
  }

  if (!peltierSoftStarting) {
    if (lastPeltierDuty != 255) {
      ledcWrite(PIN_PELTIER, 255);
      lastPeltierDuty = 255;
    }
    return;
  }

  const uint32_t nowMs = millis();
  if (!peltierSoftStartStepDue(nowMs, peltierSoftStartLastStepMs)) return;

  // A due loop executes exactly one count and schedules from this actual time.
  // Missed intervals are never replayed, even after a long loop stall.
  const uint8_t nextDuty = nextPeltierSoftStartDuty(lastPeltierDuty);
  if (nextDuty != lastPeltierDuty) {
    ledcWrite(PIN_PELTIER, nextDuty);
    lastPeltierDuty = nextDuty;
  }
  peltierSoftStartLastStepMs = nowMs;

  if (lastPeltierDuty == 255U) {
    peltierSoftStarting = false;
  }
}

static bool hotsideProtectionActiveNow() {
  return ntcValid && isfinite(hotsideC) && hotsideC >= static_cast<float>(hotLimit);
}

static bool hotsideRearmReady() {
  return ntcValid &&
         isfinite(hotsideC) &&
         hotsideC <=
             static_cast<float>(hotLimit) -
                 MANUAL_PELTIER_REARM_HYSTERESIS_C;
}

static void updateHotsideRearmStability() {
  if (!hotsideRearmReady()) {
    hotsideRearmStableSinceMs = 0;
    hotsideRearmStableTiming = false;
    hotsideRearmStable = false;
    return;
  }
  if (!hotsideRearmStableTiming) {
    hotsideRearmStableSinceMs = millis();
    hotsideRearmStableTiming = true;
  }
  hotsideRearmStable =
      millis() - hotsideRearmStableSinceMs >= HOTSIDE_REARM_STABLE_MS;
}

static void clearAdaptiveThermalRecovery() {
  adaptiveThermalRecoveryActive = false;
  adaptiveThermalRecoveryTarget = Voltage::V12;
  adaptiveVoltageRecoveryStableSinceMs = 0;
  adaptiveVoltageRecoveryStableTiming = false;
}

static bool manualPeltierSafetyLatchBlocksPeltier() {
  // Only enforceSafety() may clear this latch, after the full five-second
  // Hotside stability window. A single sample at hotLimit - 1 C must not bypass it.
  return manualPeltierSafetyLatch;
}

static bool safetyAllowsPeltier() {
  if (otaActive) return false;
  if (!ntcValid) return false;
  if (hotsideProtectionActiveNow()) return false;
  if (!fanOn) return false;

  if (!adaptiveOn && manualPeltierSafetyLatchBlocksPeltier()) return false;

  if (adaptiveOn) {
    if (adaptiveHotStepPending) return false;
    if (peltierHotOffUntilMs != 0) {
      if (millis() < peltierHotOffUntilMs) return false;
      if (hotsideProtectionActiveNow()) return false;
    }
  }

  return true;
}

// Reconcile requested cooling state with NTC/Fan/Peltier safety constraints and then drive hardware.
static void applyCoolingOutputs(
    bool previousFanOn,
    bool previousPeltierOn,
    uint8_t previousFanPwm) {
  // Primitive snapshots keep ArduinoDroid-generated prototypes independent of
  // sketch-defined types while preserving realtime telemetry behavior.
  if (!ntcValid) {
    fanOn = true;
    fanPwm = 100;
    peltierOn = false;
  }

  if (!fanOn) peltierOn = false;
  if (peltierOn && !safetyAllowsPeltier()) peltierOn = false;

  if (peltierOn && !previousPeltierOn) {
    beginPeltierSoftStart();
  } else if (!peltierOn) {
    stopPeltierOutput();
  }

  processPeltierSoftStart();
  writeFanPwm();

  if (fanOn != previousFanOn ||
      peltierOn != previousPeltierOn ||
      fanPwm != previousFanPwm) {
    ++stateSequence;
    if (fanOn != previousFanOn) sendDelta("FAN", boolText(fanOn));
    if (peltierOn != previousPeltierOn) sendDelta("PELTIER", boolText(peltierOn));
    if (fanPwm != previousFanPwm) sendDelta("FAN_SPEED", String(fanPwm));
  }
}


// Physical LED path: RIGHT TOP -> RIGHT BOTTOM -> LEFT BOTTOM -> LEFT TOP.
static constexpr uint8_t RIGHT_PIXELS[4] = {0, 1, 2, 3};
static constexpr uint8_t LEFT_PIXELS[4] = {7, 6, 5, 4};

static uint32_t scaleColor(uint32_t color, uint8_t brightness) {
  const uint8_t r = static_cast<uint8_t>((((color >> 16) & 0xFFU) * brightness) / 255U);
  const uint8_t g = static_cast<uint8_t>((((color >> 8) & 0xFFU) * brightness) / 255U);
  const uint8_t b = static_cast<uint8_t>(((color & 0xFFU) * brightness) / 255U);
  return leds.Color(r, g, b);
}

static uint32_t blendLevel(uint32_t color, uint8_t baseBrightness, float level) {
  if (level <= 0.0f) return 0;
  if (level > 1.0f) level = 1.0f;
  const uint8_t brightness = static_cast<uint8_t>(lroundf(baseBrightness * level));
  return scaleColor(color, brightness);
}

static void showAll(uint32_t color, uint8_t brightness) {
  const uint32_t scaled = scaleColor(color, brightness);
  for (uint8_t i = 0; i < LED_COUNT; ++i) {
    leds.setPixelColor(i, scaled);
  }
  leds.show();
}

static constexpr uint32_t VOLTAGE_COLOR_5V = 0xFF0000;
static constexpr uint32_t VOLTAGE_COLOR_9V = 0x00FF00;
static constexpr uint32_t VOLTAGE_COLOR_12V = 0x0000FF;

static uint32_t currentVoltageColor() {
  switch (currentVoltage) {
    case Voltage::V5:  return VOLTAGE_COLOR_5V;
    case Voltage::V9:  return VOLTAGE_COLOR_9V;
    case Voltage::V12: return VOLTAGE_COLOR_12V;
  }
  return VOLTAGE_COLOR_5V;
}

static uint8_t hardwareBrightness() {
  return static_cast<uint8_t>(map(rgbBrightness, 0, 100, 0, 255));
}

static void clearAllLeds() {
  leds.clear();
  leds.show();
}

static void stopUserLedOutput() {
  clearAllLeds();
  lastLedFrameAtMs = 0;
}

static void resetLedAnimationState() {
  lastLedFrameAtMs = 0;
}

static void startUserLedEffect() {  resetLedAnimationState();
}
static void startHotsideThermalDwellIndicator() {
  hotsideLimitIndicatorMode = HotsideLimitIndicatorMode::ADAPTIVE_DWELL;
  hotsideLimitIndicatorStartedAt = millis();
  hotsideLimitIndicatorLastPhase = 0xFFFFFFFFUL;
  voltageIndicatorActive = false;
  showAll(0x000000, 0);
}

static void startHotsideRecoveryLockIndicator() {
  hotsideLimitIndicatorMode = HotsideLimitIndicatorMode::RECOVERY_LOCK;
  hotsideLimitIndicatorStartedAt = millis();
  hotsideLimitIndicatorLastPhase = 0xFFFFFFFFUL;
  voltageIndicatorActive = false;
  showAll(0x000000, 0);
}

static void startHotsideRearmGreenIndicator() {
  hotsideLimitIndicatorMode = HotsideLimitIndicatorMode::REARM_GREEN;
  hotsideLimitIndicatorStartedAt = millis();
  hotsideLimitIndicatorLastPhase = 0xFFFFFFFFUL;
  voltageIndicatorActive = false;
  showAll(0x000000, 0);
}

static bool processHotsideLimitIndicator() {
  if (hotsideLimitIndicatorMode == HotsideLimitIndicatorMode::NONE) {
    return false;
  }

  const uint32_t elapsed = millis() - hotsideLimitIndicatorStartedAt;

  if (hotsideLimitIndicatorMode ==
      HotsideLimitIndicatorMode::ADAPTIVE_DWELL) {
    if (elapsed < HOT_PELTIER_OFF_MS) {
      const uint32_t phase =
          elapsed / HOT_LIMIT_LED_BLINK_INTERVAL_MS;
      if (phase != hotsideLimitIndicatorLastPhase) {
        hotsideLimitIndicatorLastPhase = phase;

        // 12 V/9 V Adaptive thermal recovery: red for the first 29 seconds,
        // blue for the final 1 second before the rail step-down.
        // 5 V is terminal and never uses the blue phase.
        const bool finalBlueWindow =
            currentVoltage != Voltage::V5 &&
            elapsed >= (HOT_PELTIER_OFF_MS - 1000UL);
        const uint32_t indicatorColor =
            finalBlueWindow ? 0x0000FF : 0xFF0000;
        const bool ledOn = (phase & 0x01U) == 0;
        showAll(ledOn ? indicatorColor : 0x000000, hardwareBrightness());
      }
      return true;
    }

    hotsideLimitIndicatorMode = HotsideLimitIndicatorMode::NONE;
    hotsideLimitIndicatorLastPhase = 0xFFFFFFFFUL;
    showAll(0x000000, 0);
    return false;
  }

  if (hotsideLimitIndicatorMode ==
      HotsideLimitIndicatorMode::RECOVERY_LOCK) {
    // Manual mode and Adaptive 5 V terminal lock: keep red blinking until
    // the thermal re-arm threshold is actually reached.
    if (!manualPeltierSafetyLatch) {
      startHotsideRearmGreenIndicator();
      return true;
    }

    const uint32_t phase =
        elapsed / HOT_LIMIT_LED_BLINK_INTERVAL_MS;
    if (phase != hotsideLimitIndicatorLastPhase) {
      hotsideLimitIndicatorLastPhase = phase;
      const bool ledOn = (phase & 0x01U) == 0;
      showAll(ledOn ? 0xFF0000 : 0x000000, hardwareBrightness());
    }
    return true;
  }

  if (hotsideLimitIndicatorMode ==
      HotsideLimitIndicatorMode::REARM_GREEN) {
    if (elapsed < HOT_LIMIT_REARM_GREEN_DURATION_MS) {
      const uint32_t phase =
          elapsed / HOT_LIMIT_REARM_GREEN_INTERVAL_MS;
      if (phase != hotsideLimitIndicatorLastPhase) {
        hotsideLimitIndicatorLastPhase = phase;
        const bool ledOn =
            (phase < HOT_LIMIT_REARM_GREEN_BLINKS * 2U) &&
            ((phase & 0x01U) == 0);
        showAll(ledOn ? 0x00FF00 : 0x000000, hardwareBrightness());
      }
      return true;
    }

    hotsideLimitIndicatorMode = HotsideLimitIndicatorMode::NONE;
    hotsideLimitIndicatorLastPhase = 0xFFFFFFFFUL;
    showAll(0x000000, 0);
    if (rgbOn) {
      startUserLedEffect();
    } else {
      stopUserLedOutput();
    }
    return true;
  }

  hotsideLimitIndicatorMode = HotsideLimitIndicatorMode::NONE;
  hotsideLimitIndicatorLastPhase = 0xFFFFFFFFUL;
  return false;
}

// Adaptive state feedback: ON = orange 3x, OFF = white 3x.
static void startAdaptiveStateIndicator(bool adaptiveEnabled) {
  adaptiveStateIndicatorActive = true;
  adaptiveStateIndicatorStartedAt = millis();
  adaptiveStateIndicatorLastPhase = 0xFFFFFFFFUL;
  adaptiveStateIndicatorColor =
      adaptiveEnabled ? ADAPTIVE_STATE_ON_COLOR : ADAPTIVE_STATE_OFF_COLOR;
  showAll(0x000000, 0);
}

static bool processAdaptiveStateIndicator() {
  if (!adaptiveStateIndicatorActive) return false;

  const uint32_t elapsed = millis() - adaptiveStateIndicatorStartedAt;

  if (elapsed < ADAPTIVE_STATE_INDICATOR_DURATION_MS) {
    const uint32_t phase = elapsed / ADAPTIVE_STATE_INDICATOR_PHASE_MS;
    if (phase != adaptiveStateIndicatorLastPhase) {
      adaptiveStateIndicatorLastPhase = phase;
      const bool ledOn =
          phase < (ADAPTIVE_STATE_INDICATOR_BLINKS * 2UL) &&
          ((phase & 0x01U) == 0);
      showAll(ledOn ? adaptiveStateIndicatorColor : 0x000000, hardwareBrightness());
    }
    return true;
  }

  showAll(0x000000, 0);
  adaptiveStateIndicatorActive = false;
  adaptiveStateIndicatorLastPhase = 0xFFFFFFFFUL;

  if (rgbOn) {
    startUserLedEffect();
  } else {
    stopUserLedOutput();
  }
  return true;
}

static void renderBlink(uint32_t color) {
  if (millis() - ledBlinkAt < 250) return;

  ledBlinkAt = millis();
  ledBlinkPhase = !ledBlinkPhase;
  showAll(ledBlinkPhase ? color : 0x000000, hardwareBrightness());}

static void startOnlineOtaResultIndicator(
    uint32_t color,
    OnlineOtaIndicatorNext nextAction) {
  onlineResultIndicatorActive = true;
  onlineResultIndicatorStartedAt = millis();
  onlineResultIndicatorColor = color;
  onlineResultIndicatorNext = nextAction;
  onlineResultIndicatorLastPhase = 0xFFFFFFFFUL;
  // Keep the LED OFF until the indicator state is actually processed.
  // This prevents a false static-color flash at the stage boundary.
  showAll(0x000000, 0);
}

static bool processOnlineOtaResultIndicator() {
  if (!onlineResultIndicatorActive) return false;

  const uint32_t elapsed = millis() - onlineResultIndicatorStartedAt;
  if (elapsed < ONLINE_OTA_RESULT_INDICATOR_MS) {
    // Compute each 250 ms phase deterministically (ON, OFF, ON, OFF) so the OTA result indicator has stable timing.
    const uint32_t phase = elapsed / 250U;
    if (phase != onlineResultIndicatorLastPhase) {
      onlineResultIndicatorLastPhase = phase;
      const bool ledOn = (phase == 0U || phase == 2U);
      showAll(ledOn ? onlineResultIndicatorColor : 0x000000, hardwareBrightness());
    }
    return true;
  }

  if (onlineResultIndicatorLastPhase != 0xFFFFFFFFUL) {
    showAll(0x000000, 0);
    onlineResultIndicatorLastPhase = 0xFFFFFFFFUL;
  }
  onlineResultIndicatorActive = false;

  const OnlineOtaIndicatorNext nextAction = onlineResultIndicatorNext;
  onlineResultIndicatorNext = OnlineOtaIndicatorNext::NONE;

  switch (nextAction) {
    case OnlineOtaIndicatorNext::PREPARE_DOWNLOAD:
      onlineOtaFlow = OnlineOtaFlow::DOWNLOAD;
      prepareOnlineOtaDownload();
      break;

    case OnlineOtaIndicatorNext::DOWNLOAD:
      onlineOtaFlow = OnlineOtaFlow::DOWNLOAD;
      setOtaState(OtaState::CLOUD_DOWNLOADING);
      setOtaDiagnosticStage("ONLINE_DOWNLOAD");
      break;

    case OnlineOtaIndicatorNext::FLASH_FINALIZE:
      onlineOtaFlow = OnlineOtaFlow::FLASH_FINALIZE;
      setOtaState(OtaState::CLOUD_APPLYING);
      setOtaDiagnosticStage("ONLINE_FLASH_FINALIZE");
      break;

    case OnlineOtaIndicatorNext::RESTART:
      onlineOtaFlow = OnlineOtaFlow::IDLE;
      otaActive = true;
      setOtaState(OtaState::SUCCESS);
      otaRestartAt = millis() + 200;
      break;

    case OnlineOtaIndicatorNext::RECOVER:
      onlineOtaFlow = OnlineOtaFlow::IDLE;
      onlineUpdateStarted = false;
      onlineHttpActive = false;
      clearCloudCredentials();
      otaActive = false;
      otaState = OtaState::IDLE;
      // Restore normal LED ownership after Online OTA recovery so the resumed BLE/runtime state can render it.
      bleLedResumePending.store(true, std::memory_order_release);
      startBle();
      break;

    case OnlineOtaIndicatorNext::NONE:
      break;
  }

  return true;
}

static bool validFirmwareVersion(const String& value) {
  String normalized = value;
  normalized.trim();
  normalized.toUpperCase();
  if (!normalized.startsWith("V") || normalized.length() < 2) return false;

  bool dotSeen = false;
  bool digitSeen = false;
  for (size_t i = 1; i < normalized.length(); ++i) {
    const char c = normalized.charAt(i);
    if (c >= '0' && c <= '9') {
      digitSeen = true;
      continue;
    }
    if (c == '.' && !dotSeen && i > 1 && i + 1 < normalized.length()) {
      dotSeen = true;
      continue;
    }
    return false;
  }
  return digitSeen;
}


static void resetBlinkState() {
  ledBlinkAt = 0;
  ledBlinkPhase = false;
}

static void startLocalOtaResultIndicator() {
  localOtaResultIndicatorActive = true;
  localOtaResultIndicatorStartedAt = millis();
  resetBlinkState();
  localOtaResultIndicatorLastPhase = 0xFFFFFFFFUL;

  // Start from a known OFF frame. processLeds() will render the
  // non-blocking green result blink on subsequent loop iterations.
  showAll(0x000000, 0);
}

static bool processLocalOtaResultIndicator() {
  if (!localOtaResultIndicatorActive) return false;

  const uint32_t elapsed = millis() - localOtaResultIndicatorStartedAt;

  // Four 250 ms phases: ON, OFF, ON, OFF.
  // Render only when the phase changes so leds.show() is not called on every
  // main-loop iteration.
  if (elapsed < 1000U) {
    const uint32_t phase = elapsed / 250U;
    if (phase != localOtaResultIndicatorLastPhase) {
      localOtaResultIndicatorLastPhase = phase;
      const bool ledOn = (phase == 0U || phase == 2U);
      showAll(ledOn ? 0x00FF00 : 0x000000, hardwareBrightness());
    }
    return true;
  }

  if (localOtaResultIndicatorLastPhase != 0xFFFFFFFFUL) {
    showAll(0x000000, 0);
    localOtaResultIndicatorLastPhase = 0xFFFFFFFFUL;
  }
  localOtaResultIndicatorActive = false;

  // Keep SUCCESS asserted while the normal OTA supervisor owns the
  // final restart boundary. No blocking delay is introduced here.
  otaRestartAt = millis() + OTA_RESTART_DELAY_MS;
  return true;
}

static void startVoltageIndicator() {
  // Voltage indication is independent of the user RGB effect switch.
  voltageIndicatorActive = true;
  voltageIndicatorUntil = millis() + 1000;
  showAll(currentVoltageColor(), hardwareBrightness());
}

static uint32_t ledAnimationCycleMs(LedMode mode) {
  switch (mode) {
    case LedMode::STATIC:     return 1000UL;
    case LedMode::BREATH:     return 2200UL;
    case LedMode::COMET:      return 1600UL;
    case LedMode::DUAL_CHASE: return 900UL;
    case LedMode::LEFT_RIGHT: return 1800UL;
    case LedMode::RAINBOW:    return 30000UL;
  }
  return 1000UL;
}

static uint32_t ledAnimationPhaseMs(uint32_t now) {
  return now % ledAnimationCycleMs(rgbMode);
}

static void publishLedAnimationSync() {
  // Queue one marker; serviceBleTx builds a fresh atomic tuple at transmit time.
  sendText(LED_SYNC_QUEUE_MARKER);
}

static void renderCustomLedFrame(uint32_t now) {
  if (now - lastLedFrameAtMs < LED_FRAME_INTERVAL_MS) return;
  lastLedFrameAtMs = now;

  leds.clear();
  const uint8_t baseBrightness = hardwareBrightness();
  const uint32_t baseColor = rgbColor;

  switch (rgbMode) {
    case LedMode::STATIC: {
      const uint32_t color = scaleColor(baseColor, baseBrightness);
      for (uint8_t i = 0; i < LED_COUNT; ++i) leds.setPixelColor(i, color);
      break;
    }

    case LedMode::BREATH: {
      const float phase = (now % 2200UL) / 2200.0f;
      const float level = 0.12f + 0.88f * (0.5f + 0.5f * sinf(phase * 2.0f * PI));
      const uint32_t color = blendLevel(baseColor, baseBrightness, level);
      for (uint8_t i = 0; i < LED_COUNT; ++i) leds.setPixelColor(i, color);
      break;
    }

    case LedMode::COMET: {
      // One smooth comet travels around the physical 8-pixel loop. The head
      // is bright with a short fading tail behind it.
      const float head = (now % 1600UL) / 200.0f;
      for (uint8_t pixel = 0; pixel < LED_COUNT; ++pixel) {
        const float distance =
            fmodf(head - static_cast<float>(pixel) + 8.0f, 8.0f);
        float level = 0.0f;
        if (distance < 1.0f) {
          level = 1.0f - distance;
        } else if (distance < 2.0f) {
          level = 0.55f * (2.0f - distance);
        } else if (distance < 3.0f) {
          level = 0.25f * (3.0f - distance);
        }
        leds.setPixelColor(
            pixel,
            blendLevel(baseColor, baseBrightness, level));
      }
      break;
    }

    case LedMode::DUAL_CHASE: {
      static constexpr uint8_t sequence[] = {0, 1, 2, 3, 2, 1};
      const uint8_t position = static_cast<uint8_t>((now / 150UL) % 6U);
      const uint8_t pair = sequence[position];
      leds.setPixelColor(LEFT_PIXELS[pair], scaleColor(baseColor, baseBrightness));
      leds.setPixelColor(RIGHT_PIXELS[pair], scaleColor(baseColor, baseBrightness));
      break;
    }

    case LedMode::LEFT_RIGHT: {
      const float phase = (now % 1800UL) / 1800.0f;
      const float wave = 0.5f + 0.5f * sinf(phase * 2.0f * PI);
      const float leftLevel = 0.10f + 0.90f * wave;
      const float rightLevel = 0.10f + 0.90f * (1.0f - wave);
      const uint32_t leftColor = blendLevel(baseColor, baseBrightness, leftLevel);
      const uint32_t rightColor = blendLevel(baseColor, baseBrightness, rightLevel);
      for (uint8_t i = 0; i < 4; ++i) {
        leds.setPixelColor(LEFT_PIXELS[i], leftColor);
        leds.setPixelColor(RIGHT_PIXELS[i], rightColor);
      }
      break;
    }

    case LedMode::RAINBOW: {
      // Whole-strip rainbow: all 8 LEDs share one color at a time.
      // One full hue cycle takes 30 seconds and changes smoothly.
      static constexpr uint32_t RAINBOW_CYCLE_MS = 30000UL;
      const uint32_t cyclePosition = now % RAINBOW_CYCLE_MS;
      const uint16_t hue = static_cast<uint16_t>(
          (static_cast<uint64_t>(cyclePosition) * 65535ULL) /
          RAINBOW_CYCLE_MS);
      const uint32_t color = Adafruit_NeoPixel::ColorHSV(
          hue, 255, baseBrightness);
      for (uint8_t i = 0; i < LED_COUNT; ++i) {
        leds.setPixelColor(i, color);
      }
      break;
    }
  }

  leds.show();
}

static void triggerVoltageLockRejectionFlash() {
  if (voltageLockRejectionFlashActive ||
      otaActive || onlineOtaStartPending || bootApClientSafe ||
      otaState == OtaState::LOCAL_UPLOAD ||
      otaState == OtaState::CLOUD_CONNECTING ||
      otaState == OtaState::CLOUD_DOWNLOADING ||
      otaState == OtaState::CLOUD_APPLYING ||
      otaState == OtaState::SUCCESS || otaState == OtaState::FAILED ||
      localOtaResultIndicatorActive || onlineResultIndicatorActive ||
      hotsideLimitIndicatorMode != HotsideLimitIndicatorMode::NONE ||
      !ntcValid || hotsideProtectionActiveNow()) {
    return;
  }
  voltageLockRejectionFlashActive = true;
  voltageLockRejectionFlashStartedAt = millis();
  voltageLockRejectionFlashLastPhase = 0xFF;
}

static void processLeds() {
  static bool ledsForcedOff = false;

  // Safety/OTA indications cancel, rather than queue, a lower-priority rejection flash.
  const bool rejectionPreempted =
      localOtaResultIndicatorActive || onlineResultIndicatorActive ||
      otaActive || onlineOtaStartPending || bootApClientSafe ||
      otaState == OtaState::LOCAL_UPLOAD ||
      otaState == OtaState::CLOUD_CONNECTING ||
      otaState == OtaState::CLOUD_DOWNLOADING ||
      otaState == OtaState::CLOUD_APPLYING ||
      otaState == OtaState::SUCCESS || otaState == OtaState::FAILED ||
      hotsideLimitIndicatorMode != HotsideLimitIndicatorMode::NONE ||
      !ntcValid || hotsideProtectionActiveNow();
  if (rejectionPreempted) voltageLockRejectionFlashActive = false;

  if (localOtaResultIndicatorActive) {
    ledsForcedOff = false;
    processLocalOtaResultIndicator();
    return;
  }

  if (adaptiveStateIndicatorActive && !voltageLockRejectionFlashActive) {
    ledsForcedOff = false;
    processAdaptiveStateIndicator();
    return;
  }

  if (onlineResultIndicatorActive) {
    ledsForcedOff = false;
    processOnlineOtaResultIndicator();
    return;
  }

  if (otaState == OtaState::SUCCESS) {
    return;
  }

  if (otaState == OtaState::FAILED) {
    ledsForcedOff = false;
    if (millis() < otaFailureIndicatorUntil) {
      renderBlink(0xFF0000);
      return;
    }

    resetBlinkState();
    setOtaState(bootApActive ? OtaState::BOOT_AP : OtaState::IDLE);
    if (!bootApActive && !otaActive) startUserLedEffect();
    return;
  }

  if (onlineOtaStartPending) {
    if (!ledsForcedOff) {
      stopUserLedOutput();
      ledsForcedOff = true;
    }
    return;
  }

  if (otaState == OtaState::CLOUD_CONNECTING ||
      otaState == OtaState::CLOUD_DOWNLOADING ||
      otaState == OtaState::CLOUD_APPLYING) {
    if (!ledsForcedOff) {
      showAll(0x000000, 0);
      ledsForcedOff = true;
    }
    return;
  }

  if (bootApClientSafe || otaActive || otaState == OtaState::LOCAL_UPLOAD) {
    if (!ledsForcedOff) {
      stopUserLedOutput();
      ledsForcedOff = true;
    }
    return;
  }

  if (hotsideLimitIndicatorMode != HotsideLimitIndicatorMode::NONE) {
    ledsForcedOff = false;
    processHotsideLimitIndicator();
    return;
  }

  if (!ntcValid) {
    if (!ledsForcedOff) {
      stopUserLedOutput();
      ledsForcedOff = true;
    }
    return;
  }

  // Two finite red flashes outrank the ordinary voltage indicator and decorative RGB.
  if (voltageLockRejectionFlashActive) {
    const uint32_t elapsed = millis() - voltageLockRejectionFlashStartedAt;
    if (elapsed >= 720UL) {
      voltageLockRejectionFlashActive = false;
      voltageLockRejectionFlashLastPhase = 0xFF;
    } else {
      const uint8_t phase = static_cast<uint8_t>(elapsed / 180UL);
      if (phase != voltageLockRejectionFlashLastPhase) {
        voltageLockRejectionFlashLastPhase = phase;
        const bool redOn = phase == 0 || phase == 2;
        showAll(redOn ? 0xFF0000 : 0x000000,
                redOn ? hardwareBrightness() : 0);
      }
      return;
    }
  }

  // Once the rejection flash has finished, resume any deferred Adaptive state indicator.
  if (adaptiveStateIndicatorActive) {
    ledsForcedOff = false;
    processAdaptiveStateIndicator();
    return;
  }

  // Voltage is a system indicator, not a user RGB effect. Let it finish with RGB disabled.
  if (voltageIndicatorActive) {
    if (millis() >= voltageIndicatorUntil) {
      voltageIndicatorActive = false;
      if (rgbOn) startUserLedEffect();
      else stopUserLedOutput();
    } else if (millis() - lastLedFrameAtMs >= LED_FRAME_INTERVAL_MS) {
      lastLedFrameAtMs = millis();
      showAll(currentVoltageColor(), hardwareBrightness());
    }
    return;
  }

  if (!rgbOn) {
    if (!ledsForcedOff) {
      stopUserLedOutput();
      ledsForcedOff = true;
    }
    return;
  }

  ledsForcedOff = false;

  renderCustomLedFrame(millis());
}

static bool voltageGuardAllows(bool bypassGuard) {
  if (bypassGuard || !voltageGuardArmed) return true;

  return millis() - lastVoltageTransitionCompleteMs >= VOLTAGE_GUARD_MS;
}

static bool manualVoltageRequestAllowed(VoltageRequestSource source) {
  if (adaptiveStartPending) {
    return source == VoltageRequestSource::ADAPTIVE ||
           source == VoltageRequestSource::SAFETY;
  }

  if (!adaptiveOn) return true;
  return source == VoltageRequestSource::BATTERY ||
         source == VoltageRequestSource::HOTSTEP ||
         source == VoltageRequestSource::ADAPTIVE ||
         source == VoltageRequestSource::SAFETY;
}

// Validate a voltage request, record its source, and open the 200 ms selector deadtime.
static bool requestVoltage(Voltage target, VoltageRequestSource source, bool bypassGuard) {
  if (otaActive) return false;
  if (voltageLockActive && target != Voltage::V5) {
    if (source == VoltageRequestSource::TOUCH ||
        source == VoltageRequestSource::MANUAL) {
      triggerVoltageLockRejectionFlash();
    }
    return false;
  }
  if (voltageTransition) return false;
  if (!manualVoltageRequestAllowed(source)) return false;
  // Respect the shared 1 s post-transition voltage guard unless the caller is an explicit safety path.
  if (!voltageGuardAllows(bypassGuard)) return false;

  // Without a trustworthy Hotside sensor, only the safe 5 V state can be requested.
  if (!ntcValid && target != Voltage::V5) return false;

  // Hotside Limit is a universal voltage safety boundary.
  // In Manual mode, a hot Hotside condition prevents normal requests above 5V.
  if (!adaptiveOn &&
      source != VoltageRequestSource::SAFETY &&
      hotsideProtectionActiveNow() &&
      target != Voltage::V5) {
    return false;
  }

  if (adaptiveOn) {
    target = clampToAdaptiveCeiling(target);
  }

  if (target == currentVoltage) return true;

  pendingVoltage = target;
  voltageTransition = true;
  voltageTransitionAt = millis();
  voltageTransitionSource = source;

  // Only an in-progress soft-start is paused; a completed ramp stays at 100%.
  pausePeltierForVoltageTransition();

  // Force the Fan to 100% for every voltage transition. Fan speed can only be changed manually while already at 12V.
  const uint8_t previousTransitionFanPwm = fanPwm;
  fanPwm = 100;
  writeFanPwm();
  if (fanPwm != previousTransitionFanPwm) {
    ++stateSequence;
    sendDelta("FAN_SPEED", String(fanPwm));
  }

  // De-assert both selector outputs before the mandatory 200 ms break-before-make window.
  digitalWrite(PIN_9V, OUTPUT_OFF);
  digitalWrite(PIN_12V, OUTPUT_OFF);

  return true;
}

// Finish a pending selector change only after the full 200 ms deadtime has elapsed.
static void completeVoltageTransition() {
  if (!voltageTransition) return;
  if (millis() - voltageTransitionAt < VOLTAGE_DEADTIME_MS) return;

  // Re-validate Hotside immediately before selector activation. Hotside is
  // the universal thermal authority and may override any pending target.
  // Preserve the origin of the request so Battery-only retargeting cannot overwrite Safety/HOTSTEP transitions.
  VoltageRequestSource completedSource = voltageTransitionSource;

  // Recheck the persistent lock immediately before any selector GPIO can be asserted.
  if (voltageLockActive && pendingVoltage != Voltage::V5) {
    pendingVoltage = Voltage::V5;
    completedSource = VoltageRequestSource::SAFETY;
  }

  // NTC validity is a final selector gate: an invalid sensor during deadtime forces the safe 5 V endpoint.
  if (!ntcValid && pendingVoltage != Voltage::V5) {
    pendingVoltage = Voltage::V5;
    completedSource = VoltageRequestSource::SAFETY;
  }

  // Re-check Hotside only while the NTC is valid; invalid NTC is handled by the safe-5V branch above.
  if (ntcValid && hotsideProtectionActiveNow()) {
    if (adaptiveOn && currentVoltage != Voltage::V5) {
      if (completedSource != VoltageRequestSource::HOTSTEP || !adaptiveHotStepPending) {
        // A non-HOTSTEP transition was already in the 200 ms selector deadtime
        // when the Hotside limit appeared. Restore the current rail instead of
        // skipping the mandatory 30 s thermal dwell at 12 V/9 V.
        pendingVoltage = currentVoltage;
        completedSource = VoltageRequestSource::SAFETY;
      }
    } else {
      pendingVoltage = Voltage::V5;
      completedSource = VoltageRequestSource::SAFETY;
    }
  }

  // If Battery data disappeared while its 200 ms selector deadtime was in
  // flight, cancel the stale Battery step and restore the current selector.
  // Hotside fallback then starts from a clean physical state.
  if (completedSource == VoltageRequestSource::BATTERY &&
      adaptiveOn &&
      adaptiveProfile == AdaptiveProfile::HOTSIDE_BATTERY &&
      !batteryValid) {
    digitalWrite(PIN_9V, currentVoltage == Voltage::V9 ? OUTPUT_ON : OUTPUT_OFF);
    digitalWrite(PIN_12V, currentVoltage == Voltage::V12 ? OUTPUT_ON : OUTPUT_OFF);
    voltageTransition = false;
    voltageTransitionSource = VoltageRequestSource::MANUAL;
    voltageGuardArmed = true;
    lastVoltageTransitionCompleteMs = millis();
    return;
  }

  // Battery Adaptive has a live target. Re-evaluate it at the end of the
  // 200 ms selector deadtime so an in-flight stale step can never be applied
  // after the battery temperature has already returned to another zone.
  if (completedSource == VoltageRequestSource::BATTERY &&
      adaptiveOn &&
      adaptiveProfile == AdaptiveProfile::HOTSIDE_BATTERY &&
      !adaptiveHotStepPending &&
      ntcValid &&
      batteryValid &&
      !hotsideProtectionActiveNow()) {
    const int liveZone = batteryZoneFor(batteryC, currentVoltage);
    const Voltage liveTarget =
        clampToAdaptiveCeiling(batteryZoneVoltage(liveZone));

    if (liveTarget == currentVoltage) {
      digitalWrite(PIN_9V, currentVoltage == Voltage::V9 ? OUTPUT_ON : OUTPUT_OFF);
      digitalWrite(PIN_12V, currentVoltage == Voltage::V12 ? OUTPUT_ON : OUTPUT_OFF);
      voltageTransition = false;
      voltageTransitionSource = VoltageRequestSource::MANUAL;
      voltageGuardArmed = true;
      lastVoltageTransitionCompleteMs = millis();
      return;
    }

    pendingVoltage =
        isHigherVoltage(liveTarget, currentVoltage)
            ? higherVoltage(currentVoltage)
            : lowerVoltage(currentVoltage);
  }

  bool previousFanOn = fanOn;
  bool previousPeltierOn = peltierOn;
  uint8_t previousFanPwm = fanPwm;

  // Capture the physically active voltage before committing the new selector state.
  const Voltage previousVoltage = currentVoltage;

  // Commit the validated target to the physical selector outputs.
  currentVoltage = pendingVoltage;
  digitalWrite(PIN_9V, currentVoltage == Voltage::V9 ? OUTPUT_ON : OUTPUT_OFF);
  digitalWrite(PIN_12V, currentVoltage == Voltage::V12 ? OUTPUT_ON : OUTPUT_OFF);

  voltageTransition = false;
  voltageTransitionSource = VoltageRequestSource::MANUAL;

  // Start the settling guard before Adaptive activation reconciles output state.
  // Otherwise an old timestamp could restart an interrupted soft-start too early.
  voltageGuardArmed = true;
  lastVoltageTransitionCompleteMs = millis();

  if (adaptiveStartPending && currentVoltage == Voltage::V5) {
    activateAdaptiveAfterSafeFiveVolt();
    previousFanOn = fanOn;
    previousPeltierOn = peltierOn;
    previousFanPwm = fanPwm;
  }

  // Complete an Adaptive-OFF handoff only after the selector has reached 5 V.
  // Keep a previously running Peltier request intact through the handoff; the common
  // output reconciler still applies NTC/Hotside safety. Explicit user OFF clears the
  // deferred restore flag so this completion path cannot turn it back on.
  if (adaptiveStopPending && currentVoltage == Voltage::V5) {
    adaptiveStopPending = false;
    if (adaptiveStopRestorePeltier) {
      fanOn = true;
      fanPwm = 100;
      peltierOn = true;
    }
    adaptiveStopRestorePeltier = false;
    if (adaptiveStopIndicatorPending) {
      startAdaptiveStateIndicator(false);
    }
    adaptiveStopIndicatorPending = false;
  }

  if (completedSource == VoltageRequestSource::HOTSTEP && adaptiveOn) {
    adaptiveHotStepPending = false;
    adaptiveHotsideRiseDueMs = 0;
    adaptiveCeiling = currentVoltage;
    sendDelta("ADAPTIVE_CEILING", voltageToString(adaptiveCeiling));

    fanOn = true;
    fanPwm = 100;
    peltierOn = false;

    // Every completed thermal downshift starts a fresh 30 s stage, including 5 V.
    startHotsideThermalDwellIndicator();
    peltierHotOffUntilMs = millis() + HOT_PELTIER_OFF_MS;
    hotsideRearmStableSinceMs = 0;
    hotsideRearmStableTiming = false;
    hotsideRearmStable = false;
  }

  // Every Adaptive upward voltage step starts a fresh 5-second dwell after
  // the selector transition has physically completed. This applies equally to
  // HOTSIDE and HOTSIDE_BATTERY profiles.
  if ((completedSource == VoltageRequestSource::ADAPTIVE ||
       completedSource == VoltageRequestSource::BATTERY) &&
      adaptiveOn &&
      !adaptiveThermalRecoveryActive &&
      isHigherVoltage(currentVoltage, previousVoltage) &&
      currentVoltage != Voltage::V12 &&
      adaptiveCeiling != Voltage::V5) {
    adaptiveHotsideRiseDueMs = millis() + 5000UL;
  }

  voltageGuardArmed = true;
  lastVoltageTransitionCompleteMs = millis();

  if (currentVoltage != Voltage::V12 || adaptiveOn) {
    fanPwm = 100;
  }

  // A true OFF -> ON starts the nominal 12 s duty-step ramp. Voltage transitions preserve the logical
  // ON request; only an interrupted ramp pauses physical PWM and restarts after settling.
  applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
  startVoltageIndicator();

  ++stateSequence;
  sendDelta("VOLTAGE", voltageToString(currentVoltage));

  if (adaptiveOn && currentVoltage == Voltage::V5 && batteryValid && ntcValid) {
    evaluateAdaptiveBattery();
  }
}

static float ntcTemperatureFromOhms(float ohms) {
  const float t0 = NTC_NOMINAL_C + 273.15f;
  const float invT = (1.0f / t0) + (logf(ohms / NTC_NOMINAL_OHMS) / NTC_BETA);
  return (1.0f / invT) - 273.15f;
}

static void sampleNtcIfDue() {
  if (millis() - lastNtcReadMs < NTC_READ_INTERVAL_MS) return;
  lastNtcReadMs = millis();

  // Exactly one calibrated ADC sample per 1-second sampling period.
  ntcMv = analogReadMilliVolts(PIN_NTC);

  if (ntcMv <= NTC_FAULT_LOW_MV || ntcMv >= NTC_FAULT_HIGH_MV) {
    ntcValid = false;
    hotsideC = NAN;
    return;
  }

  const float voltage = ntcMv / 1000.0f;
  if (!isfinite(voltage) || voltage <= 0.0f) {
    ntcValid = false;
    hotsideC = NAN;
    return;
  }

  // Keep the divider reference at the existing 3.3 V system design value.
  // Do not clamp an abnormal ADC result into a seemingly valid temperature.
  const float ntcOhms = NTC_FIXED_OHMS * ((3.3f / voltage) - 1.0f);

  if (!isfinite(ntcOhms) || ntcOhms <= 1.0f) {
    ntcValid = false;
    hotsideC = NAN;
    return;
  }

  const float temperature = ntcTemperatureFromOhms(ntcOhms);
  if (!isfinite(temperature)) {
    ntcValid = false;
    hotsideC = NAN;
    return;
  }

  ntcValid = true;
  hotsideC = temperature;
}

// Collapse runtime cooling/adaptive state to the universal sensor-safe 5 V condition.
static void forceSafeFiveVolt() {
  const bool previousAdaptive = adaptiveOn;
  // Sensor safety invalidation cancels a pending Adaptive startup before activation.
  adaptiveStartPending = false;
  const Voltage previousCeiling = adaptiveCeiling;
  const uint8_t previousPwm = fanPwm;
  const bool previousFan = fanOn;
  const bool previousPeltier = peltierOn;

  adaptiveHotStepPending = false;
  peltierHotOffUntilMs = 0;

  adaptiveHotsideRiseDueMs = 0;
  clearAdaptiveThermalRecovery();

  fanOn = true;
  peltierOn = false;
  peltierVoltagePauseActive = false;
  peltierSoftStarting = false;
  peltierSoftStartLastStepMs = 0;
  adaptiveOn = false;
  adaptiveCeiling = Voltage::V12;
  fanPwm = 100;

  if (voltageTransition) {

    pendingVoltage = Voltage::V5;
  } else if (currentVoltage != Voltage::V5) {
    requestVoltage(Voltage::V5, VoltageRequestSource::SAFETY, true);
  }

  applyCoolingOutputs(previousFan, previousPeltier, previousPwm);

  if (previousFan != fanOn) sendDelta("FAN", boolText(fanOn));
  if (previousPeltier != peltierOn) sendDelta("PELTIER", boolText(peltierOn));
  if (previousAdaptive != adaptiveOn) sendDelta("ADAPTIVE", boolText(adaptiveOn));
  if (previousCeiling != adaptiveCeiling) {
    sendDelta("ADAPTIVE_CEILING", voltageToString(adaptiveCeiling));
  }
  if (previousPwm != fanPwm) sendDelta("FAN_SPEED", String(fanPwm));
  publishSafetyReason();
}

// Apply the highest-priority thermal/sensor rules after normal feature evaluation.
static void enforceSafety() {
  const bool previousFanOn = fanOn;
  const bool previousPeltierOn = peltierOn;
  const uint8_t previousFanPwm = fanPwm;
  if (!ntcValid) {
    clearAdaptiveThermalRecovery();
    forceSafeFiveVolt();
    hotProtectionActive = false;
    return;
  }
  const bool hotNow = hotsideProtectionActiveNow();
  if (hotNow && !hotProtectionActive) {
    if (adaptiveOn) startHotsideThermalDwellIndicator();
    else startHotsideRecoveryLockIndicator();
  }
  hotProtectionActive = hotNow;

  if (manualPeltierSafetyLatch && hotsideRearmStable) {
    manualPeltierSafetyLatch = false;
    startHotsideRearmGreenIndicator();
  }
  if (adaptiveOn) {
    if (hotNow) {
      fanOn = true;
      fanPwm = 100;
      if (peltierOn) {
        peltierOn = false;
        stopPeltierOutput();
      }
      adaptiveHotsideRiseDueMs = 0;
      // All three Adaptive rails receive a 30 second recovery stage.
      if (!adaptiveHotStepPending && peltierHotOffUntilMs == 0) {
        peltierHotOffUntilMs = millis() + HOT_PELTIER_OFF_MS;
        startHotsideThermalDwellIndicator();
      }
    } else if (!voltageTransition &&
               !adaptiveHotStepPending &&
               peltierHotOffUntilMs == 0) {
      fanOn = true;
      // At 12 V, Adaptive Fan PWM may reduce speed only when the rolling
      // temperature window proves Hotside is safely below the configured limit.
      // At 5 V and 9 V retain the existing full-speed Adaptive behavior.
      if (currentVoltage != Voltage::V12) fanPwm = 100;
      peltierOn = true;
    }
  } else if (hotNow) {
    fanOn = true;
    fanPwm = 100;
    if (peltierOn) {
      peltierOn = false;
      stopPeltierOutput();
    }
    manualPeltierSafetyLatch = true;
  }
  if (peltierOn && !fanOn) {
    peltierOn = false;
    stopPeltierOutput();
  }
  applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
}

// Advance HOTSIDE Adaptive cooldown and 5 s upward-voltage timing without blocking the main loop.
static void processAdaptiveHotTimer() {
  if (!adaptiveOn || !ntcValid) return;
  const uint32_t now = millis();

  if (peltierHotOffUntilMs != 0) {
    if (now < peltierHotOffUntilMs &&
        hotsideRearmStable &&
        !voltageTransition &&
        !adaptiveHotStepPending) {
      peltierHotOffUntilMs = 0;
      adaptiveHotsideRiseDueMs = 0;
      adaptiveVoltageRecoveryStableSinceMs = 0;
      adaptiveVoltageRecoveryStableTiming = false;
      const bool previousFanOn = fanOn;
      const bool previousPeltierOn = peltierOn;
      const uint8_t previousFanPwm = fanPwm;
      fanOn = true;
      fanPwm = 100;
      peltierOn = true;
      startHotsideRearmGreenIndicator();
      applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
      return;
    }
    if (now < peltierHotOffUntilMs || voltageTransition || adaptiveHotStepPending) return;

    peltierHotOffUntilMs = 0;
    if (currentVoltage == Voltage::V5) {
      const bool previousFanOn = fanOn;
      const bool previousPeltierOn = peltierOn;
      const uint8_t previousFanPwm = fanPwm;
      adaptiveOn = false;
      adaptiveStartPending = false;
      adaptiveHotStepPending = false;
      adaptiveHotsideRiseDueMs = 0;
      clearAdaptiveThermalRecovery();
      fanOn = true;
      fanPwm = 100;
      peltierOn = false;
      manualPeltierSafetyLatch = true;
      startHotsideRecoveryLockIndicator();
      applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
      sendDelta("ADAPTIVE", "OFF");
      sendDelta("ADAPTIVE_CEILING", "12V");
      publishSafetyReason();
      return;
    }

    if (!adaptiveThermalRecoveryActive) {
      adaptiveThermalRecoveryTarget = adaptiveCeiling;
      adaptiveThermalRecoveryActive = true;
      adaptiveVoltageRecoveryStableSinceMs = 0;
      adaptiveVoltageRecoveryStableTiming = false;
    }
    const Voltage target = lowerVoltage(currentVoltage);
    adaptiveHotStepPending = true;
    const bool accepted = requestVoltage(target, VoltageRequestSource::HOTSTEP, true);
    if (!accepted) {
      adaptiveHotStepPending = false;
      peltierHotOffUntilMs = now + 250UL;
      sendDelta("SAFETY_REASON", "VOLTAGE_STEP_FAILED");
    }
    return;
  }

  if (voltageTransition || adaptiveHotStepPending) return;
  if (adaptiveThermalRecoveryActive) {
    if (currentVoltage == adaptiveThermalRecoveryTarget) {
      clearAdaptiveThermalRecovery();
      adaptiveHotsideRiseDueMs = 0;
      return;
    }
    if (!hotsideRearmReady() || !peltierOn || peltierHotOffUntilMs != 0) {
      adaptiveVoltageRecoveryStableSinceMs = 0;
      adaptiveVoltageRecoveryStableTiming = false;
      return;
    }
    if (!adaptiveVoltageRecoveryStableTiming) {
      adaptiveVoltageRecoveryStableSinceMs = now;
      adaptiveVoltageRecoveryStableTiming = true;
      return;
    }
    if (now - adaptiveVoltageRecoveryStableSinceMs < ADAPTIVE_VOLTAGE_RECOVERY_STABLE_MS) return;
    Voltage next = higherVoltage(currentVoltage);
    if (isHigherVoltage(next, adaptiveThermalRecoveryTarget)) next = adaptiveThermalRecoveryTarget;
    if (next == currentVoltage) {
      clearAdaptiveThermalRecovery();
      return;
    }
    const Voltage previousCeiling = adaptiveCeiling;
    if (isHigherVoltage(next, adaptiveCeiling)) adaptiveCeiling = next;
    const bool accepted = requestVoltage(next, VoltageRequestSource::ADAPTIVE, true);
    if (!accepted) {
      adaptiveCeiling = previousCeiling;
      adaptiveVoltageRecoveryStableSinceMs = 0;
      adaptiveVoltageRecoveryStableTiming = false;
      sendDelta("SAFETY_REASON", "ADAPTIVE_RECOVERY_WAIT");
      return;
    }
    adaptiveVoltageRecoveryStableSinceMs = 0;
    adaptiveVoltageRecoveryStableTiming = false;
    adaptiveHotsideRiseDueMs = 0;
    return;
  }

  if (effectiveAdaptiveProfile() != AdaptiveProfile::HOTSIDE_PROTECTION) return;
  if (currentVoltage == Voltage::V12 || adaptiveCeiling == Voltage::V5) return;
  if (hotsideProtectionActiveNow()) return;
  if (adaptiveHotsideRiseDueMs == 0) {
    adaptiveHotsideRiseDueMs = now + 5000UL;
    return;
  }
  if (now < adaptiveHotsideRiseDueMs) return;
  adaptiveHotsideRiseDueMs = 0;
  const Voltage target = higherVoltage(currentVoltage);
  if (isHigherVoltage(target, adaptiveCeiling)) return;
  const bool accepted = requestVoltage(target, VoltageRequestSource::ADAPTIVE, true);
  if (!accepted) {
    adaptiveHotsideRiseDueMs = now + 5000UL;
    sendDelta("SAFETY_REASON", "ADAPTIVE_RISE_WAIT");
  }
}


// Select a target PWM tier from the whole-degree Hotside category.
static uint8_t adaptiveFanTargetPwm(float temperatureC) {
  if (!isfinite(temperatureC)) return FAN_PWM_MAX;

  // Use 2 C target bands relative to the configured Hotside limit, grouped by
  // floored whole-degree categories. At a 40 C limit: 40..38 -> 100%,
  // 37..36 -> 90%, 35..34 -> 80%, 33..32 -> 70%, 31..30 -> 60%,
  // and 29 C or lower -> 50%. The urgent raw-temperature safety override is
  // independent and still forces 100% at/above hotLimit immediately.
  const int temperatureCategoryC = static_cast<int>(floorf(temperatureC));
  const int belowLimitC = hotLimit - temperatureCategoryC;
  if (belowLimitC <= 2) return FAN_PWM_MAX;  // limit through limit - 2 C: 100%
  if (belowLimitC <= 4) return 90;           // limit - 3 to -4 C: 90%
  if (belowLimitC <= 6) return 80;           // limit - 5 to -6 C: 80%
  if (belowLimitC <= 8) return 70;           // limit - 7 to -8 C: 70%
  if (belowLimitC <= 10) return 60;          // limit - 9 to -10 C: 60%
  return FAN_PWM_MIN;                        // limit - 11 C or lower: fixed 50%
}

static void resetAdaptiveFanPwmStepClock() {
  adaptiveFanStepStartedMs = 0;
  adaptiveFanStepDirection = 0;
}

static void setAdaptiveFanPwm(uint8_t target) {
  target = target < FAN_PWM_MIN ? FAN_PWM_MIN : target;
  target = target > FAN_PWM_MAX ? FAN_PWM_MAX : target;
  if (fanPwm == target) return;

  const bool previousFanOn = fanOn;
  const bool previousPeltierOn = peltierOn;
  const uint8_t previousFanPwm = fanPwm;
  fanPwm = target;
  applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
}

// Adaptive 12 V PWM uses a paced target: each down-step waits 10 seconds and
// each up-step waits 1 second. The clock restarts after voltage transitions and
// safety dwell so the fan never jumps immediately to a low tier after 9 V -> 12 V.
static void processAdaptiveFanControl() {
  if (!ntcValid) {
    resetAdaptiveFanPwmStepClock();
    return;
  }
  if (!adaptiveOn) {
    resetAdaptiveFanPwmStepClock();
    return;
  }

  // A limit/protection event is urgent; do not rate-limit the safety increase to 100%.
  if (hotsideProtectionActiveNow() || hotsideC >= static_cast<float>(hotLimit)) {
    resetAdaptiveFanPwmStepClock();
    setAdaptiveFanPwm(FAN_PWM_MAX);
    return;
  }

  // Preserve full cooling through voltage handoff, thermal dwell or inactive outputs.
  // Resetting here guarantees a fresh 10-second grace period when 12 V becomes stable.
  if (voltageTransition || adaptiveHotStepPending ||
      peltierHotOffUntilMs != 0 || !fanOn || !peltierOn) {
    resetAdaptiveFanPwmStepClock();
    setAdaptiveFanPwm(FAN_PWM_MAX);
    return;
  }
  if (currentVoltage != Voltage::V12) {
    resetAdaptiveFanPwmStepClock();
    return;
  }

  const uint8_t target = adaptiveFanTargetPwm(hotsideC);
  if (target == fanPwm) {
    resetAdaptiveFanPwmStepClock();
    return;
  }

  const int8_t direction = target < fanPwm ? -1 : 1;
  const uint32_t now = millis();
  if (adaptiveFanStepDirection != direction) {
    adaptiveFanStepDirection = direction;
    adaptiveFanStepStartedMs = now;
    return;
  }

  const uint32_t intervalMs = direction < 0
      ? ADAPTIVE_FAN_DOWNSTEP_INTERVAL_MS
      : ADAPTIVE_FAN_UPSTEP_INTERVAL_MS;
  if (now - adaptiveFanStepStartedMs < intervalMs) return;

  const int current = static_cast<int>(fanPwm);
  const int targetValue = static_cast<int>(target);
  const int step = static_cast<int>(ADAPTIVE_FAN_STEP_PERCENT);
  const int nextValue = direction < 0
      ? ((current - step) < targetValue ? targetValue : current - step)
      : ((current + step) > targetValue ? targetValue : current + step);
  setAdaptiveFanPwm(static_cast<uint8_t>(nextValue));
  adaptiveFanStepStartedMs = now;
  if (fanPwm == target) resetAdaptiveFanPwmStepClock();
}

static String safetyReason() {
  if (!ntcValid) return "NTC_ERROR";
  if (hotsideProtectionActiveNow()) return "HOTSIDE_PROTECTION";
  if (manualPeltierSafetyLatchBlocksPeltier()) return "PELTIER_SAFETY_LATCH";
  if (peltierOn && !fanOn) return "FAN_REQUIRED";
  return "NONE";
}

static void invalidateBatterySource() {
  const bool hadState = batteryValid || isfinite(batteryC);
  batteryValid = false;
  batteryC = NAN;
  lastBatteryRxMs = 0;

  if (hadState) {
    sendDelta("BATTERY", "--");
    sendDelta("BATTERY_VALID", "0");
  }

  if (adaptiveOn &&
      adaptiveProfile == AdaptiveProfile::HOTSIDE_BATTERY) {
    sendDelta("ADAPTIVE_PROFILE", "HOTSIDE");
  }
}

static void updateBatteryValidity() {
  if (!batteryValid) return;
  if (millis() - lastBatteryRxMs < BATTERY_VALID_TTL_MS) return;
  invalidateBatterySource();
}

static void processBatteryLinkState() {
  if (!batteryLinkLostPending) return;
  batteryLinkLostPending = false;
  invalidateBatterySource();
}

static void processAdaptiveHotsideFallback() {
  if (!adaptiveOn ||
      adaptiveProfile != AdaptiveProfile::HOTSIDE_BATTERY ||
      batteryValid) {
    return;
  }

  // Battery is unavailable: preserve the configured profile, but use the
  // effective HOTSIDE controller until a fresh PHONE:BT value returns.
  if (hotsideProtectionActiveNow() ||
      voltageTransition ||
      peltierHotOffUntilMs != 0) {
    return;
  }

  if (currentVoltage != Voltage::V12 && adaptiveHotsideRiseDueMs == 0) {
    adaptiveHotsideRiseDueMs = millis() + 5000UL;
  }
}

static int batteryZoneFor(float temperature, Voltage referenceVoltage) {
  if (!isfinite(temperature)) return 9;

  // Use the current voltage as the hysteresis state so each configured threshold has a 0.5 C entry/exit deadband.
  const float lowEnter = static_cast<float>(battery5Limit) + BATTERY_HYSTERESIS_C;
  const float lowExit = static_cast<float>(battery5Limit) - BATTERY_HYSTERESIS_C;
  const float highEnter = static_cast<float>(battery12Limit) + BATTERY_HYSTERESIS_C;
  const float highExit = static_cast<float>(battery12Limit) - BATTERY_HYSTERESIS_C;

  if (referenceVoltage == Voltage::V5) {
    return temperature >= lowEnter ? 9 : 5;
  }

  if (referenceVoltage == Voltage::V9) {
    if (temperature < lowExit) return 5;
    if (temperature >= highEnter) return 12;
    return 9;
  }

  return temperature < highExit ? 9 : 12;
}

static Voltage batteryZoneVoltage(int zone) {
  if (zone >= 12) return Voltage::V12;
  if (zone >= 9) return Voltage::V9;
  return Voltage::V5;
}

static Voltage higherVoltage(Voltage value) {
  if (value == Voltage::V5) return Voltage::V9;
  return Voltage::V12;
}

// Convert the latest phone Battery temperature into a one-step target inside the Hotside ceiling.
static void evaluateAdaptiveBattery() {
  if (!adaptiveOn ||
      adaptiveProfile != AdaptiveProfile::HOTSIDE_BATTERY ||
      !ntcValid ||
      !batteryValid) return;
  if (adaptiveHotStepPending ||
      adaptiveThermalRecoveryActive ||
      peltierHotOffUntilMs != 0 ||
      hotsideProtectionActiveNow()) return;

  const int zone = batteryZoneFor(batteryC, currentVoltage);
  const Voltage desiredTarget =
      clampToAdaptiveCeiling(batteryZoneVoltage(zone));

  if (desiredTarget == currentVoltage) {
    // No upward target remains; clear any pending rise dwell so a later
    // temperature increase starts a fresh 5-second window.
    adaptiveHotsideRiseDueMs = 0;
    return;
  }
  if (voltageTransition) return;

  const bool rising = isHigherVoltage(desiredTarget, currentVoltage);
  const Voltage stepTarget =
      rising ? higherVoltage(currentVoltage)
             : lowerVoltage(currentVoltage);

  if (rising) {
    // HOTSIDE_BATTERY uses the same 5-second cooperative dwell for every
    // upward voltage step as the HOTSIDE Adaptive profile.
    const uint32_t now = millis();
    if (adaptiveHotsideRiseDueMs == 0) {
      adaptiveHotsideRiseDueMs = now + 5000UL;
      return;
    }
    if (now < adaptiveHotsideRiseDueMs) return;
    adaptiveHotsideRiseDueMs = 0;
  } else {
    // Downward voltage changes remain immediate; the 5-second dwell is only
    // for increases.
    adaptiveHotsideRiseDueMs = 0;
  }

  const bool accepted =
      requestVoltage(stepTarget, VoltageRequestSource::BATTERY, false);

  if (!accepted && rising) {
    adaptiveHotsideRiseDueMs = millis() + 5000UL;
    sendDelta("SAFETY_REASON", "ADAPTIVE_RISE_WAIT");
  }
}

static void clearBleTxQueue() {
  for (size_t i = 0; i < BLE_TX_QUEUE_SIZE; ++i) bleTxQueue[i] = "";
  bleTxHead = 0;
  bleTxTail = 0;
  bleTxCount = 0;
  bleNextNotifyAt = millis();
}

static void clearBleRxQueue() {
  const size_t currentTail =
      bleRxTail.load(std::memory_order_acquire);
  bleRxHead.store(currentTail, std::memory_order_release);
}

static void enqueueBleRxPayload(const String& payload) {
  if (payload.isEmpty()) return;

  const size_t copyLength =
      (static_cast<size_t>(payload.length()) < (BLE_RX_BUFFER_SIZE - 1))
          ? static_cast<size_t>(payload.length())
          : (BLE_RX_BUFFER_SIZE - 1);
  const size_t currentHead =
      bleRxHead.load(std::memory_order_acquire);
  const size_t currentTail =
      bleRxTail.load(std::memory_order_relaxed);
  const size_t nextTail = (currentTail + 1) % BLE_RX_QUEUE_SIZE;

  if (nextTail != currentHead) {
    memcpy(bleRxQueue[currentTail], payload.c_str(), copyLength);
    bleRxQueue[currentTail][copyLength] = '\0';
    bleRxTail.store(nextTail, std::memory_order_release);
  }
}

static void processBleRxQueue() {
  if (!bleClientConnected) {
    clearBleRxQueue();
    return;
  }

  char payloadBuffer[BLE_RX_BUFFER_SIZE];
  payloadBuffer[0] = '\0';

  const size_t currentHead =
      bleRxHead.load(std::memory_order_relaxed);
  const size_t currentTail =
      bleRxTail.load(std::memory_order_acquire);

  if (currentHead != currentTail) {
    memcpy(payloadBuffer, bleRxQueue[currentHead], BLE_RX_BUFFER_SIZE);
    bleRxQueue[currentHead][0] = '\0';

    const size_t nextHead = (currentHead + 1) % BLE_RX_QUEUE_SIZE;
    bleRxHead.store(nextHead, std::memory_order_release);

    feedBleRx(String(payloadBuffer));
  }
}

static void sendText(const String& line) {
  if (txCharacteristic == nullptr || !BLEDevice::getInitialized()) return;
  if (!bleClientConnected || line.isEmpty()) return;

  String payload = line;
  if (payload.length() > 177) payload = payload.substring(0, 177);
  payload += '\n';

  if (bleTxCount < BLE_TX_QUEUE_SIZE) {
    bleTxQueue[bleTxTail] = payload;
    bleTxTail = (bleTxTail + 1) % BLE_TX_QUEUE_SIZE;
    ++bleTxCount;
  } else {
    // Drop newest non-critical telemetry instead of blocking the loop, and keep an explicit loss counter for diagnostics.
    ++bleTxOverflowCount;
  }
}

static void serviceBleTx() {
  if (bleQueueResetPending) {
    bleQueueResetPending = false;
    clearBleTxQueue();
    clearBleRxQueue();
  }

  if (!bleClientConnected || txCharacteristic == nullptr || !BLEDevice::getInitialized()) {
    return;
  }
  if (millis() < bleNextNotifyAt) return;

  String payload;
  if (bleTxCount > 0) {
    payload = bleTxQueue[bleTxHead];
    bleTxQueue[bleTxHead] = "";
    bleTxHead = (bleTxHead + 1) % BLE_TX_QUEUE_SIZE;
    --bleTxCount;
  }

  if (payload.isEmpty()) return;

  if (payload == String(LED_SYNC_QUEUE_MARKER) + "\n") {
    // Capture the live mode and phase together immediately before notify().
    // A queued phase sample can therefore never age while waiting behind BLE traffic.
    const uint32_t syncNow = millis();
    payload = "LED_SYNC:" +
        String(static_cast<uint8_t>(rgbMode)) + "," +
        String(ledAnimationPhaseMs(syncNow)) + "," +
        String(ledAnimationCycleMs(rgbMode)) + "\n";
  }

  txCharacteristic->setValue(payload);
  txCharacteristic->notify();
  bleNextNotifyAt = millis() + BLE_TX_INTERVAL_MS;
}

static void sendDelta(const char* key, const String& value) {
  sendText(String(key) + ":" + value);
}

static void sendAck(const String& item, bool ok, const String& reason) {
  sendText("ACK:" + item + "=" + (ok ? "OK" : "DENIED") + ";REASON=" + reason);
}

static const char* otaStateText(OtaState state) {
  switch (state) {
    case OtaState::BOOT_AP:          return "BOOT_AP";
    case OtaState::LOCAL_UPLOAD:     return "LOCAL_UPLOAD";
    case OtaState::CLOUD_CONNECTING: return "CLOUD_CONNECTING";
    case OtaState::CLOUD_DOWNLOADING: return "CLOUD_DOWNLOADING";
    case OtaState::CLOUD_APPLYING:   return "CLOUD_APPLYING";
    case OtaState::SUCCESS:          return "SUCCESS";
    case OtaState::FAILED:           return "FAILED";
    case OtaState::IDLE:             return "IDLE";
  }
  return "IDLE";
}

// ====================== OTA DIAGNOSTIC CORE — LOCKED ========================
static String sanitizeOtaDetail(String value) {
  value.replace("|", "/");
  value.replace("\r", " ");
  value.replace("\n", " ");
  value.trim();
  if (value.isEmpty()) value = "UNKNOWN";
  if (value.length() > 96) value = value.substring(0, 96);
  return value;
}

static void setOtaDiagnosticStage(const String& stage) {
  otaDiagnosticStage = stage;
  if (bleClientConnected) {
    sendDelta("OTA_STAGE", otaDiagnosticStage);
  }
}

static void setOtaDiagnosticProgress(uint8_t progress) {
  progress = constrain(progress, static_cast<uint8_t>(0), static_cast<uint8_t>(100));
  otaDiagnosticProgress = progress;
  if (bleClientConnected &&
      (otaDiagnosticLastPublishedProgress == 255 ||
       progress == 0 ||
       progress == 100 ||
       progress >= otaDiagnosticLastPublishedProgress + 5)) {
    otaDiagnosticLastPublishedProgress = progress;
    sendDelta("OTA_PROGRESS", String(progress));
  }
}

static void setOtaDiagnosticError(int errorCode, const String& error) {
  otaDiagnosticErrorCode = errorCode;
  otaDiagnosticError = sanitizeOtaDetail(error);
  if (bleClientConnected) {
    sendDelta("OTA_ERROR_CODE", String(otaDiagnosticErrorCode));
    sendDelta("OTA_ERROR", otaDiagnosticError);
  }
}

static String otaFailureResult(
    const String& mode,
    const String& stage,
    int errorCode,
    const String& error,
    uint8_t progress) {
  return "OTA_FAILED|MODE=" + mode +
         "|STAGE=" + stage +
         "|CODE=" + String(errorCode) +
         "|ERROR=" + sanitizeOtaDetail(error) +
         "|PROGRESS=" + String(progress);
}

static String otaSuccessResult(
    const String& mode,
    const String& stage,
    const String& version) {
  return "OTA_SUCCESS|MODE=" + mode +
         "|STAGE=" + stage +
         "|VERSION=" + sanitizeOtaDetail(version) +
         "|PROGRESS=100";
}

static constexpr int OTA_ERROR_WRITE = 1;
static constexpr int OTA_ERROR_SPACE = 4;
static constexpr int OTA_ERROR_MAGIC_BYTE = 8;
static constexpr int OTA_ERROR_STREAM = 6;
static constexpr int OTA_ERROR_SIZE = 5;
// ================= END OTA DIAGNOSTIC CORE — LOCKED ========================
static void setOtaState(OtaState state) {
  if (otaState == state) return;
  otaState = state;
  sendDelta("OTA_STATE", otaStateText(otaState));
}

static void sendFullSync() {
  clearBleTxQueue();
  sendText("<SYNC_START>");
  sendDelta("STATE_SEQ", String(stateSequence));
  sendDelta("VERSION", FW_VERSION);
  sendDelta("PROTOCOL", PROTOCOL_VERSION);
  sendDelta("BLE_SESSION", bleCommandGateOpen ? "READY" : "SYNC_REQUIRED");
  sendDelta("VOLTAGE", voltageToString(currentVoltage));
  sendDelta("VOLTAGE_LOCK", boolText(voltageLockActive));
  sendDelta("VOLTAGE_LOCK_SAVED", boolText(voltageLockSaved));
  sendDelta("FAN", boolText(fanOn));
  sendDelta("PELTIER", boolText(peltierOn));
  sendDelta("HOT", formatTemperature(hotsideC, ntcValid));
  sendDelta("BATTERY", formatTemperature(batteryC, batteryValid));
  sendDelta("BATTERY_VALID", batteryValid ? "1" : "0");
  sendDelta("ADAPTIVE", boolText(adaptiveOn));
  sendDelta("ADAPTIVE_CEILING", voltageToString(adaptiveCeiling));
  sendDelta("ADAPTIVE_PROFILE", adaptiveProfileText(effectiveAdaptiveProfile()));
  sendDelta("RGB", boolText(rgbOn));
  sendDelta("MODE", String(static_cast<uint8_t>(rgbMode)));
  publishLedAnimationSync();
  sendDelta("BRIGHTNESS", String(rgbBrightness));
  sendDelta("RGB_COLOR", colorToHex(rgbColor));
  sendDelta("FAN_SPEED", String(fanPwm));
  const String reason = safetyReason();
  sendDelta("SAFETY", reason == "NONE" ? "OK" : "LOCKED");
  lastSafetyReasonSent = reason;
  sendDelta("SAFETY_REASON", reason);
  sendDelta("OTA_STATE", otaStateText(otaState));
  sendDelta("OTA_STAGE", otaDiagnosticStage);
  sendDelta("OTA_PROGRESS", String(otaDiagnosticProgress));
  sendDelta("OTA_ERROR_CODE", String(otaDiagnosticErrorCode));
  sendDelta("OTA_ERROR", otaDiagnosticError);
  sendDelta("BLE_TX_DROPS", String(bleTxOverflowCount));

  // Consume each OTA result once. Later SYNC calls report NONE.
  const String otaEvent = otaResultPending ? otaResult : "NONE";
  otaResultPending = false;
  otaResult = "NONE";
  sendDelta("LAST_OTA_RESULT", otaEvent);
  sendDelta("RESET_REASON", resetReasonText());
  sendDelta("TEMP_HOT_LIMIT", String(hotLimit));
  sendDelta("BATT_5", String(battery5Limit));
  sendDelta("BATT_12", String(battery12Limit));
  sendDelta("NTC_MV", String(ntcMv));
  sendText("<SYNC_END>");
}

static void publishSafetyReason() {
  const String reason = safetyReason();
  if (reason != lastSafetyReasonSent) {
    lastSafetyReasonSent = reason;
    sendDelta("SAFETY", reason == "NONE" ? "OK" : "LOCKED");
    sendDelta("SAFETY_REASON", reason);
  }
}

static void sendHotsideTelemetry() {
  sendDelta("HOT", formatTemperature(hotsideC, ntcValid));
  publishLedAnimationSync();
  publishSafetyReason();
}

static void dispatchBleLine(const String& raw) {
  String command = raw;
  command.trim();
  if (command.isEmpty()) return;
  if (command.length() >= BLE_RX_BUFFER_SIZE) return;

  if (!bleCommandGateOpen && command != "SYNC" && command != "SYNC_READY") {
    sendAck("SESSION", false, "SYNC_REQUIRED");
    return;
  }

  handleCommand(command);
}

static void feedBleRx(const String& incoming) {
  for (size_t i = 0; i < incoming.length(); ++i) {
    const char c = incoming[i];

    if (c == '\r') continue;

    if (c == '\n') {
      if (bleRxLength > 0) {
        bleRxBuffer[bleRxLength] = '\0';
        dispatchBleLine(String(bleRxBuffer));
        bleRxLength = 0;
      }
      continue;
    }

    if (bleRxLength >= BLE_RX_BUFFER_SIZE - 1) {

      bleRxLength = 0;
      continue;
    }

    bleRxBuffer[bleRxLength++] = c;
  }
}

class ServerCallbacks : public BLEServerCallbacks {
 public:
  void onConnect(BLEServer* server) override {
    bleClientConnected = true;

    bleCommandGateOpen = false;
    bleQueueResetPending = true;
  }

  void onDisconnect(BLEServer* server) override {
    (void)server;

    bleClientConnected = false;
    bleCommandGateOpen = false;
    bleQueueResetPending = true;
    batteryLinkLostPending = true;

    if (!otaActive && !bootApActive) {
      // Callback context only records the restart request; the main loop performs the BLE advertising API call.
      bleAdvertiseRestartPending.store(true, std::memory_order_release);
    }
  }

};

class RxCallbacks : public BLECharacteristicCallbacks {
 public:
  void onWrite(BLECharacteristic* characteristic) override {
    enqueueBleRxPayload(characteristic->getValue());
  }
};
static ServerCallbacks serverCallbacks;static RxCallbacks rxCallbacks;

static void stopBleRadio(bool releaseBluetoothMemory) {
  const bool activeGattSession =
      !releaseBluetoothMemory &&
      bleServer != nullptr &&
      bleClientConnected &&
      bleServer->getConnectedCount() > 0;
  const uint16_t activeGattConnId =
      activeGattSession ? bleServer->getConnId() : 0;

  bleQueueResetPending = true;
  bleCommandGateOpen = false;

  if (BLEDevice::getInitialized()) {
    if (activeGattSession) {
      // Online OTA must terminate the active GATT session before Wi-Fi takes
      // ownership of the ESP32-C3 single radio.
      bleServer->disconnect(activeGattConnId);
    }
    bleClientConnected = false;

    if (releaseBluetoothMemory) {
      BLEDevice::deinit(true);
    } else {
      BLEDevice::stopAdvertising();
    }
    // Cooperative settle: return to the main loop instead of spinning here.
    bleRadioSettleUntilMs = millis() + BLE_RADIO_SETTLE_MS;
  }

  if (releaseBluetoothMemory) {
    bleServer = nullptr;
    rxCharacteristic = nullptr;
    txCharacteristic = nullptr;
  }

  bleStartPending = true;
  bleStartRetryAt =
      bleRadioSettleUntilMs > millis()
          ? bleRadioSettleUntilMs
          : millis();
}

static void stopBleForBootWiFiClient() {
  stopBleRadio(true);
}

static void requestWiFiOffShutdown() {
  if (wifiOffSettlePending) return;
  WiFi.mode(WIFI_OFF);
  wifiOffSettleUntilMs = millis() + WIFI_OFF_SETTLE_MS;
  wifiOffSettlePending = true;
}

static bool isWiFiOffSettled() {
  if (!wifiOffSettlePending) return true;
  if (static_cast<int32_t>(millis() - wifiOffSettleUntilMs) < 0) return false;
  wifiOffSettlePending = false;
  return true;
}

static void scheduleBleRetry() {
  bleStartPending = true;
  if (bleStartAttempts < BLE_START_MAX_ATTEMPTS) ++bleStartAttempts;
  bleStartRetryAt = millis() + BLE_START_RETRY_MS;
}

static void startBle() {
  if (otaActive) return;
  if (bootApActive) return;

  if (!isWiFiOffSettled()) {
    bleStartPending = true;
    bleStartRetryAt = wifiOffSettleUntilMs;
    return;
  }

  if (millis() < bleRadioSettleUntilMs) {
    bleStartPending = true;
    bleStartRetryAt = bleRadioSettleUntilMs;
    return;
  }

  runHeapCheck("CP04_STARTBLE_ENTRY");

  // Wi-Fi shutdown is owned by the caller at the radio-handoff boundary.
  // Do not repeat disconnect/SoftAP disconnect/WIFI_OFF here.
  yield();

  runHeapCheck("CP05_AFTER_WIFI_OFF");

  if (BLEDevice::getInitialized()) {
    if (bleServer != nullptr &&
        rxCharacteristic != nullptr &&
        txCharacteristic != nullptr) {
      BLEDevice::startAdvertising();
      bleStartPending = false;
      bleStartAttempts = 0;
      bleStartRetryAt = 0;
      Serial.println("BLE: READY/ADVERTISING");
      return;
    }

    // Recover from a stale/partial controller state instead of treating
    // getInitialized() as a complete BLE startup.
    BLEDevice::deinit(true);
    bleServer = nullptr;
    rxCharacteristic = nullptr;
    txCharacteristic = nullptr;
    bleRadioSettleUntilMs = millis() + BLE_RADIO_SETTLE_MS;
    bleStartPending = true;
    bleStartRetryAt = bleRadioSettleUntilMs;
    runHeapCheck("CP05B_AFTER_CONDITIONAL_DEINIT");
    return;
  }

  Serial.println("BLE: START");

  if (!BLEDevice::init(BLE_NAME)) {
    Serial.println("BLE: INIT FAILED");
    scheduleBleRetry();
    return;
  }
  runHeapCheck("CP06_AFTER_BLE_INIT");

  BLEDevice::setMTU(247);

  // All command writes, including Wi-Fi credentials, require an encrypted bonded link.
  // No passkey input/display exists on this device; use Secure Connections with Just Works.
  static BLESecurity bleSecurity;
  (void)bleSecurity;
  BLESecurity::setCapability(ESP_IO_CAP_NONE);
  BLESecurity::setAuthenticationMode(true, false, true);

  bleServer = BLEDevice::createServer();
  if (bleServer == nullptr) {
    BLEDevice::deinit(true);
    scheduleBleRetry();
    return;
  }
  bleServer->setCallbacks(&serverCallbacks);
  runHeapCheck("CP07_AFTER_CREATE_SERVER");

  BLEService* service = bleServer->createService(SERVICE_UUID);
  if (service == nullptr) {
    BLEDevice::deinit(true);
    bleServer = nullptr;
    scheduleBleRetry();
    return;
  }
  runHeapCheck("CP08_AFTER_CREATE_SERVICE");

  uint32_t rxProperties = BLECharacteristic::PROPERTY_WRITE;
#if defined(CONFIG_NIMBLE_ENABLED)
  rxProperties |= BLECharacteristic::PROPERTY_WRITE_ENC;
#endif
  rxCharacteristic = service->createCharacteristic(RX_UUID, rxProperties);
  if (rxCharacteristic == nullptr) {
    BLEDevice::deinit(true);
    bleServer = nullptr;
    scheduleBleRetry();
    return;
  }
  rxCharacteristic->setCallbacks(&rxCallbacks);
#if defined(CONFIG_BLUEDROID_ENABLED)
  rxCharacteristic->setAccessPermissions(ESP_GATT_PERM_WRITE_ENC);
#endif
  runHeapCheck("CP09_AFTER_CREATE_RX");

  txCharacteristic = service->createCharacteristic(
      TX_UUID,
      BLECharacteristic::PROPERTY_NOTIFY);
  if (txCharacteristic == nullptr) {
    BLEDevice::deinit(true);
    bleServer = nullptr;
    rxCharacteristic = nullptr;
    scheduleBleRetry();
    return;
  }
  runHeapCheck("CP10_AFTER_CREATE_TX");
  txCharacteristic->addDescriptor(new BLE2902());
  runHeapCheck("CP11_AFTER_BLE2902");

  service->start();
  runHeapCheck("CP12_AFTER_SERVICE_START");

  BLEAdvertising* advertising = BLEDevice::getAdvertising();
  runHeapCheck("CP13_AFTER_GET_ADVERTISING");
  if (advertising == nullptr) {
    BLEDevice::deinit(true);
    bleServer = nullptr;
    rxCharacteristic = nullptr;
    txCharacteristic = nullptr;
    scheduleBleRetry();
    return;
  }

  advertising->addServiceUUID(SERVICE_UUID);
  advertising->setScanResponse(true);
  advertising->setMinPreferred(0x06);
  advertising->setMaxPreferred(0x12);
  BLEDevice::startAdvertising();
  runHeapCheck("CP14_AFTER_START_ADVERTISING");
  scheduleHeapDiagPostAdvertisingChecks();

  bleClientConnected = false;
  bleAdvertiseRestartPending.store(false, std::memory_order_release);
  bleTxOverflowCount = 0;
  clearBleTxQueue();
  clearBleRxQueue();
  bleQueueResetPending = false;
  bleStartPending = false;
  bleStartAttempts = 0;
  bleStartRetryAt = 0;

  Serial.println("BLE: READY/ADVERTISING");

  if (rgbOn) {
    startUserLedEffect();
  } else {
    stopUserLedOutput();
  }
}

static void serviceBleStartRecovery() {
  if (otaActive || bootApActive) return;

  // Main-loop context owns BLE advertising restart after callback notification.
  if (bleAdvertiseRestartPending.exchange(false, std::memory_order_acq_rel)) {
    if (BLEDevice::getInitialized() &&
        bleServer != nullptr &&
        rxCharacteristic != nullptr &&
        txCharacteristic != nullptr) {
      BLEDevice::startAdvertising();
      bleStartPending = false;
      bleStartAttempts = 0;
      bleStartRetryAt = 0;
      bleLedResumePending.store(true, std::memory_order_release);
      return;
    }

    // An incomplete BLE controller state falls through to the normal restart supervisor.
    bleStartPending = true;
    bleStartRetryAt = millis();
  }

  if (BLEDevice::getInitialized() &&
      bleServer != nullptr &&
      rxCharacteristic != nullptr &&
      txCharacteristic != nullptr) {
    return;
  }

  if (millis() < bleStartRetryAt) return;

  requestWiFiOffShutdown();
  if (!isWiFiOffSettled()) return;
  startBle();
}

// ============================================================================
// ========================== OTA ENGINE — LOCKED ============================
// Online OTA uses the official Arduino-ESP32 HTTPClient + Update lifecycle.
// Firebase is the App-side release metadata/control plane; GitHub is the binary plane.
// The firmware download is streamed directly into the inactive OTA partition.
// Data is processed in small fixed-size reads with explicit idle-timeout checks;
// no firmware-sized RAM buffer or resumable Range transport is used.
// ============================================================================

// Only the approved JE X FYZ GitHub repository may be used as the OTA binary source.
static bool validGitHubFirmwareUrl(const String& value) {
  String url = value;
  url.trim();
  if (url.length() == 0 || url.length() >= BLE_RX_BUFFER_SIZE) return false;
  if (!url.startsWith("https://raw.githubusercontent.com/TenzoNkz/JEXFYZ-Firmware/")) {
    return false;
  }
  if (!url.endsWith(".bin")) return false;
  return true;
}

static void clearCloudCredentials() {
  cloudSsid = "";
  cloudPassword = "";
  cloudUrl = "";
  cloudVersion = "";
}

static void stopWiFiRadio() {
  WiFi.disconnect(true, false);
  WiFi.softAPdisconnect(true);
  requestWiFiOffShutdown();
}

static void applyOtaSafeOutputs() {
  fanOn = false;
  peltierOn = false;
  adaptiveOn = false;
  adaptiveStartPending = false;
  adaptiveStopPending = false;
  adaptiveStopRestorePeltier = false;
  adaptiveStopIndicatorPending = false;
  adaptiveCeiling = Voltage::V12;
  fanPwm = 100;
  currentVoltage = Voltage::V5;
  pendingVoltage = Voltage::V5;

  // OTA owns the physical outputs, including the user RGB LED.
  stopUserLedOutput();

  stopPeltierOutput();
  if (runtimeFeaturesReady) {
    ledcWrite(PIN_FAN, 0);
  }
  digitalWrite(PIN_9V, OUTPUT_OFF);
  digitalWrite(PIN_12V, OUTPUT_OFF);
}

static String updateErrorDetail() {
  const char* detail = Update.errorString();
  String message = detail == nullptr ? "UPDATE_FAILED" : String(detail);
  if (message.isEmpty()) message = "UPDATE_FAILED";
  return message;
}

static void failOnlineOta(
    const String& stage,
    int errorCode,
    const String& error) {
  otaRestartAt = 0;
  onlineOtaFlow = OnlineOtaFlow::IDLE;

  setOtaDiagnosticStage(stage);
  setOtaDiagnosticError(errorCode, error);
  setOtaResult(
      otaFailureResult("ONLINE", stage, errorCode, error, otaDiagnosticProgress),
      true);

  if (onlineHttpActive) {
    onlineHttpClient.end();
    onlineHttpActive = false;
  }
  cloudClient.stop();

  if (onlineUpdateStarted) {
    Update.onProgress(nullptr);
    Update.abort();
    onlineUpdateStarted = false;
  }

  stopWiFiRadio();
  clearCloudCredentials();
  applyOtaSafeOutputs();

  setOtaState(OtaState::FAILED);
  otaActive = true;
  startOnlineOtaResultIndicator(0xFF0000, OnlineOtaIndicatorNext::RECOVER);
}

static bool prepareOnlineOtaDownload() {
  setOtaDiagnosticStage("ONLINE_GITHUB_CONNECT");
  setOtaDiagnosticProgress(0);
  setOtaDiagnosticError(0, "NONE");

  cloudClient.stop();
  // Restore the previously working Online OTA path: TLS encryption without certificate validation.
  cloudClient.setInsecure();
  cloudClient.setTimeout(ONLINE_OTA_HTTP_TIMEOUT_MS);

  onlineHttpClient.end();
  if (!onlineHttpClient.begin(cloudClient, cloudUrl)) {
    failOnlineOta("ONLINE_GITHUB_CONNECT", -1, "HTTP_BEGIN_FAILED");
    return false;
  }
  onlineHttpActive = true;
  onlineHttpResponseCode = 0;
  onlineHttpExpectedBytes = 0;

  // Direct raw GitHub URL only: do not follow a redirect to another host.
  onlineHttpClient.setFollowRedirects(HTTPC_DISABLE_FOLLOW_REDIRECTS);
  onlineHttpClient.setConnectTimeout(15000);
  onlineHttpClient.setTimeout(ONLINE_OTA_HTTP_TIMEOUT_MS);
  onlineHttpClient.setReuse(false);
  onlineHttpClient.setUserAgent("JE-X-FYZ-OTA");
  onlineHttpClient.setAcceptEncoding("identity");

  Serial.print("OTA ONLINE: GITHUB BIN URL=");
  Serial.println(cloudUrl);

  const int responseCode = onlineHttpClient.GET();
  onlineHttpResponseCode = responseCode;
  if (responseCode <= 0) {
    failOnlineOta(
        "ONLINE_GITHUB_CONNECT",
        responseCode,
        HTTPClient::errorToString(responseCode));
    return false;
  }

  if (responseCode != HTTP_CODE_OK) {
    failOnlineOta(
        "ONLINE_GITHUB_CONNECT",
        responseCode,
        "HTTP_" + String(responseCode));
    return false;
  }

  const int contentLength = onlineHttpClient.getSize();
  onlineHttpExpectedBytes = contentLength;
  if (contentLength <= 0) {
    failOnlineOta(
        "ONLINE_GITHUB_CONNECT",
        -102,
        "CONTENT_LENGTH_MISSING");
    return false;
  }

  if (static_cast<size_t>(contentLength) > OTA_MAX_FIRMWARE_BYTES ||
      static_cast<size_t>(contentLength) > ESP.getFreeSketchSpace()) {
    failOnlineOta(
        "ONLINE_GITHUB_CONNECT",
        OTA_ERROR_SPACE,
        "FIRMWARE_TOO_LARGE");
    return false;
  }

  NetworkClient* stream = onlineHttpClient.getStreamPtr();
  if (stream == nullptr) {
    failOnlineOta(
        "ONLINE_GITHUB_CONNECT",
        -103,
        "HTTP_STREAM_UNAVAILABLE");
    return false;
  }

  // Do not use Stream::peek() as a transport gate here. On some network/client
  // states the stream can legitimately have no byte buffered yet even though
  // the HTTP body is valid. The first actual body byte is validated after a
  // successful read in performOnlineOtaDownload().

  setOtaDiagnosticStage("ONLINE_GITHUB_CONNECTED");
  setOtaDiagnosticProgress(0);
  startOnlineOtaResultIndicator(
      0x00FF00,
      OnlineOtaIndicatorNext::DOWNLOAD);
  return true;
}

// Read at most one bounded network chunk per loop pass and stream it into the inactive OTA partition.
static bool performOnlineOtaDownload() {
  setOtaDiagnosticStage("ONLINE_DOWNLOAD");
  setOtaDiagnosticError(0, "NONE");

  if (!onlineHttpActive || onlineHttpExpectedBytes <= 0) {
    failOnlineOta(
        "ONLINE_DOWNLOAD",
        -104,
        "HTTP_SESSION_NOT_READY");
    return false;
  }

  if (!onlineUpdateStarted) {
    if (!Update.begin(
            static_cast<size_t>(onlineHttpExpectedBytes),
            U_FLASH)) {
      const int code = static_cast<int>(Update.getError());
      failOnlineOta("ONLINE_FLASH_PREPARE", code, updateErrorDetail());
      return false;
    }

    onlineUpdateStarted = true;
    onlineOtaDownloadBytesWritten = 0;
    onlineOtaDownloadLastDataAt = millis();
  }

  NetworkClient* stream = onlineHttpClient.getStreamPtr();
  if (stream == nullptr) {
    failOnlineOta(
        "ONLINE_DOWNLOAD",
        -103,
        "HTTP_STREAM_UNAVAILABLE");
    return false;
  }

  static constexpr size_t ONLINE_OTA_READ_BUFFER_SIZE = 1024;
  const size_t availableBytes = static_cast<size_t>(stream->available());

  if (availableBytes == 0) {
    if (!onlineHttpClient.connected()) {
      failOnlineOta(
          "ONLINE_DOWNLOAD",
          OTA_ERROR_STREAM,
          "STREAM_CLOSED_PREMATURELY");
      return false;
    }

    if (millis() - onlineOtaDownloadLastDataAt >= 10000UL) {
      failOnlineOta(
          "ONLINE_DOWNLOAD",
          OTA_ERROR_STREAM,
          "STREAM_TIMEOUT");
      return false;
    }

    return true;
  }

  const size_t remaining =
      static_cast<size_t>(onlineHttpExpectedBytes) -
      onlineOtaDownloadBytesWritten;
  const size_t toRead = min(
      min(availableBytes, ONLINE_OTA_READ_BUFFER_SIZE),
      remaining);

  uint8_t buffer[ONLINE_OTA_READ_BUFFER_SIZE];
  const int bytesRead = stream->read(buffer, toRead);
  if (bytesRead <= 0) {
    if (!onlineHttpClient.connected()) {
      failOnlineOta("ONLINE_DOWNLOAD", OTA_ERROR_STREAM, "STREAM_READ_ERROR");
      return false;
    }

    if (millis() - onlineOtaDownloadLastDataAt >= 10000UL) {
      failOnlineOta(
          "ONLINE_DOWNLOAD",
          OTA_ERROR_STREAM,
          "STREAM_READ_TIMEOUT");
      return false;
    }

    return true;
  }

  if (onlineOtaDownloadBytesWritten == 0 &&
      static_cast<uint8_t>(buffer[0]) != 0xE9) {
    failOnlineOta(
        "ONLINE_IMAGE_VALIDATE",
        OTA_ERROR_MAGIC_BYTE,
        "WRONG_FIRMWARE_MAGIC");
    return false;
  }

  onlineOtaDownloadLastDataAt = millis();

  const size_t written =
      Update.write(buffer, static_cast<size_t>(bytesRead));

  if (written != static_cast<size_t>(bytesRead)) {
    const int code = static_cast<int>(Update.getError());
    failOnlineOta(
        "ONLINE_DOWNLOAD",
        code != 0 ? code : OTA_ERROR_WRITE,
        code != 0 ? updateErrorDetail() : "UPDATE_WRITE_ERROR");
    return false;
  }

  onlineOtaDownloadBytesWritten += written;

  if (onlineOtaDownloadBytesWritten >=
      static_cast<size_t>(onlineHttpExpectedBytes)) {
    onlineHttpClient.end();
    onlineHttpActive = false;
    cloudClient.stop();

    setOtaDiagnosticProgress(100);
    setOtaDiagnosticStage("ONLINE_DOWNLOAD_COMPLETE");
    setOtaDiagnosticError(0, "NONE");

    // Restore the pre-yellow V3.2 stage result: BLUE, then finalize.
    startOnlineOtaResultIndicator(
        0x0000FF,
        OnlineOtaIndicatorNext::FLASH_FINALIZE);
  }

  return true;
}

static bool finalizeOnlineOtaFlash() {
  setOtaDiagnosticStage("ONLINE_FLASH_FINALIZE");
  setOtaDiagnosticError(0, "NONE");

  if (!onlineUpdateStarted) {
    failOnlineOta(
        "ONLINE_FLASH_FINALIZE",
        -105,
        "UPDATE_NOT_STARTED");
    return false;
  }

  const bool finalized = Update.end();
  if (!finalized) {
    const int code = static_cast<int>(Update.getError());
    failOnlineOta(
        "ONLINE_FLASH_FINALIZE",
        code,
        updateErrorDetail());
    return false;
  }

  onlineUpdateStarted = false;
  Update.onProgress(nullptr);
  stopWiFiRadio();

  setOtaDiagnosticStage("ONLINE_FLASH_SUCCESS");
  setOtaDiagnosticProgress(100);
  setOtaDiagnosticError(0, "NONE");
  setOtaResult(
      otaSuccessResult(
          "ONLINE",
          "ONLINE_FLASH_SUCCESS",
          cloudVersion.isEmpty() ? "UNKNOWN" : cloudVersion),
      true);

  clearCloudCredentials();

  // Final GREEN indicator executes only after Update.end() has succeeded.
  startOnlineOtaResultIndicator(
      0x00FF00,
      OnlineOtaIndicatorNext::RESTART);
  return true;
}

// Start Online OTA only after validating credentials, source URL, and remote firmware version.
static void startOnlineOta() {
  if (otaActive) return;
  if (cloudSsid.isEmpty() || cloudPassword.isEmpty() || !validGitHubFirmwareUrl(cloudUrl)) return;

  otaActive = true;
  // A new Online OTA supersedes any undelivered previous OTA result.
  otaResultPending = false;
  otaResult = "NONE";
  // OTA owns LED output from this boundary onward; cancel any normal touch
  // confirmation animation so it cannot reappear during OTA recovery.
  adaptiveStateIndicatorActive = false;
  adaptiveStateIndicatorLastPhase = 0xFFFFFFFFUL;
  setOtaState(OtaState::CLOUD_CONNECTING);
  setOtaDiagnosticStage("ONLINE_REQUEST");
  setOtaDiagnosticProgress(0);
  setOtaDiagnosticError(0, "NONE");

  if (!validFirmwareVersion(cloudVersion)) {
    failOnlineOta("ONLINE_VERSION_CHECK", -1, "INVALID_VERSION");
    return;
  }

  setOtaDiagnosticStage("ONLINE_VERSION_CHECK");

  if (cloudVersion.equalsIgnoreCase(FW_VERSION)) {
    setOtaDiagnosticStage("ONLINE_UP_TO_DATE");
    setOtaDiagnosticProgress(100);
    setOtaResult(
        String("OTA_UP_TO_DATE|MODE=ONLINE|STAGE=ONLINE_UP_TO_DATE|VERSION=") +
            FW_VERSION + "|PROGRESS=100",
        true);
    sendDelta("LAST_OTA_RESULT", otaResult);
    otaResultPending = false;
    otaResult = "NONE";
    setOtaState(OtaState::IDLE);
    otaActive = false;
    onlineOtaStartPending = false;
    clearCloudCredentials();
    return;
  }

  setOtaDiagnosticStage("ONLINE_WIFI_CONNECT");
  otaRestartAt = 0;
  cloudPhaseStartedAt = millis();
  onlineOtaFlow = OnlineOtaFlow::WIFI_CONNECTING;
  onlineWifiConnectAttempt = 1;
  onlineResultIndicatorActive = false;
  onlineResultIndicatorNext = OnlineOtaIndicatorNext::NONE;
  onlineHttpActive = false;
  onlineUpdateStarted = false;

  setOtaResult(
      "IN_PROGRESS|MODE=ONLINE|STAGE=ONLINE_WIFI_CONNECT|PROGRESS=0",
      false);
  applyOtaSafeOutputs();
  // Online OTA must begin with the LED completely OFF while Wi-Fi connects.
  stopUserLedOutput();

  clearBleTxQueue();
  clearBleRxQueue();
  
  // Stop BLE advertising/controller state before the Wi-Fi radio handoff; the operation is non-blocking and recovered by the supervisor.
  stopBleRadio(false); // Restore the pre-yellow V3.2 Online OTA BLE handoff baseline.
  bleStartPending = false;
  bleStartAttempts = 0;

  WiFi.disconnect(true, false);
  WiFi.softAPdisconnect(true);
  requestWiFiOffShutdown();
  
  // Hand off to the nonblocking radio-teardown state machine.
  onlineOtaFlow = OnlineOtaFlow::RADIO_TEARDOWN;
  cloudPhaseStartedAt = millis();
}

// Advance the Online OTA radio/download/finalize state machine one cooperative step at a time.
static void processOnlineOta() {
  if (onlineResultIndicatorActive) {
    processOnlineOtaResultIndicator();
    return;
  }

  switch (onlineOtaFlow) {
    case OnlineOtaFlow::RADIO_TEARDOWN:
      if (!isWiFiOffSettled()) return;
      {
        wifiOffSettlePending = false;
        WiFi.mode(WIFI_STA);
        WiFi.setHostname("JE-X-FYZ");
        WiFi.setSleep(false);
        
        WiFi.setAutoReconnect(false);

        // Restore the pre-yellow V3.2 connection baseline: one WiFi.begin()
        // per clean radio-teardown attempt, with bounded retries.
        WiFi.begin(cloudSsid.c_str(), cloudPassword.c_str());
        cloudPhaseStartedAt = millis();
        onlineOtaFlow = OnlineOtaFlow::WIFI_CONNECTING;
      }
      return;

    case OnlineOtaFlow::WIFI_CONNECTING:
      if (WiFi.status() == WL_CONNECTED) {
        // Blue confirms Wi-Fi connection; GitHub HTTPS starts after this indicator.
        setOtaDiagnosticStage("ONLINE_WIFI_CONNECTED");
        setOtaDiagnosticProgress(0);
        startOnlineOtaResultIndicator(
            0x0000FF,
            OnlineOtaIndicatorNext::PREPARE_DOWNLOAD);
        return;
      }

      // Restore the pre-yellow V3.2 retry behavior. Fast driver failures or the
      // normal 15-second timeout enter a clean cooperative radio teardown.
      if (otaActive &&
          (millis() - cloudPhaseStartedAt >= WIFI_CONNECT_TIMEOUT_MS ||
           WiFi.status() == WL_CONNECT_FAILED ||
           WiFi.status() == WL_NO_SSID_AVAIL)) {
        if (onlineWifiConnectAttempt < WIFI_CONNECT_MAX_ATTEMPTS) {
          ++onlineWifiConnectAttempt;
          setOtaDiagnosticStage(
              "ONLINE_WIFI_RETRY_" + String(onlineWifiConnectAttempt));
          setOtaDiagnosticProgress(0);

          WiFi.disconnect(true, false);
          requestWiFiOffShutdown();
          onlineOtaFlow = OnlineOtaFlow::RADIO_TEARDOWN;
          cloudPhaseStartedAt = millis();
        } else {
          failOnlineOta(
              "ONLINE_WIFI_FAILED",
              -1,
              "WIFI_FAILED_AFTER_RETRIES");
        }
      }
      return;

    case OnlineOtaFlow::DOWNLOAD:
      // An active streaming state must be serviced on every loop pass; the downloader owns its own initialization guard.
      performOnlineOtaDownload();
      return;

    case OnlineOtaFlow::FLASH_FINALIZE:
      finalizeOnlineOtaFlash();
      return;

    case OnlineOtaFlow::IDLE:
      return;
  }
}

static const char LOCAL_OTA_PAGE[] PROGMEM = R"HTML(
<!doctype html>
<html>
<head>
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>JE X FYZ OTA</title>
<style>
body{margin:0;background:#0f1014;color:#fff;font-family:Arial,sans-serif}
main{max-width:560px;margin:28px auto;padding:22px}
.card{background:#1a1c23;border-radius:20px;padding:22px;box-shadow:0 8px 28px #0008}
h1{margin:0 0 6px;font-size:25px}p{color:#a8acb8}
input{width:100%;box-sizing:border-box;margin:14px 0;padding:14px;border-radius:12px;border:1px solid #3d414d;background:#101116;color:#fff}
button{width:100%;padding:14px;border:0;border-radius:12px;background:#4e8cff;color:#fff;font-weight:800}
progress{width:100%;height:18px;margin-top:16px}
#status{margin-top:12px;font-size:13px;color:#a8acb8}
.small{font-size:12px;color:#8b909d;margin-top:14px}
</style>
</head>
<body>
<main><div class="card">
<h1>JE X FYZ</h1>
<p>Firmware OTA</p>
<p>Current firmware: <b>%VERSION%</b></p>
<form id="otaForm">
<input id="firmware" type="file" accept=".bin" required>
<button id="uploadBtn" type="submit">Upload &amp; Update</button>
</form>
<progress id="progress" value="0" max="100"></progress>
<div id="status">Ready.</div>
<div class="small">Successful OTA: green blink, then restart. Failed OTA: red blink; Wi-Fi remains active for retry.</div>
</div></main>
<script>
const form=document.getElementById('otaForm');
const fileInput=document.getElementById('firmware');
const btn=document.getElementById('uploadBtn');
const progress=document.getElementById('progress');
const status=document.getElementById('status');
form.addEventListener('submit',e=>{
  e.preventDefault();
  if(!fileInput.files.length)return;
  const xhr=new XMLHttpRequest();
  const file=fileInput.files[0];
   xhr.open('POST','/update?size='+encodeURIComponent(file.size.toString()));
  xhr.upload.onprogress=e=>{
    if(e.lengthComputable)progress.value=(e.loaded/e.total)*100;
    status.textContent='Uploading... '+progress.value.toFixed(0)+'%';
  };
  xhr.onload=()=>{
    if(xhr.status===200){progress.value=100;status.textContent='Update verified. Green blink, then device will restart.';btn.disabled=true;}
    else { status.textContent='OTA failed: '+(xhr.responseText||'Unknown OTA error'); btn.disabled=false; }
  };
  xhr.onerror=()=>status.textContent='Connection error.';
  btn.disabled=true;
  const data=new FormData();
  data.append('firmware',fileInput.files[0]);
  xhr.send(data);
});
</script>
</body>
</html>
)HTML";

static void abortLocalOtaTransaction() {
  if (localOtaStarted) {
    Update.abort();
  }
  localOtaStarted = false;
}

static void failLocalOta(
    const String& stage,
    int errorCode,
    const String& error) {
  abortLocalOtaTransaction();
  setOtaDiagnosticStage(stage);
  setOtaDiagnosticError(errorCode, error);
  setOtaResult(
      otaFailureResult("LOCAL", stage, errorCode, error, otaDiagnosticProgress),
      true);
  setOtaState(OtaState::FAILED);
  localOtaResultIndicatorActive = false;
  localOtaResultIndicatorLastPhase = 0xFFFFFFFFUL;
  resetBlinkState();
  showAll(0x000000, 0);
  otaFailureIndicatorUntil = millis() + OTA_FAILURE_INDICATOR_MS;
  otaActive = false;
  localOtaBytesReceived = 0;
  localOtaExpectedBytes = 0;
  applyOtaSafeOutputs();

  // Keep Local OTA AP active after a failure so another upload can retry.
  // The FAILED state is rendered as a non-blocking red blink.
  bootApActive = true;
  bootApHadClient = true;
  bootApClientSafe = true;
}

static void localOtaUploadHandler() {
  HTTPUpload& upload = webServer.upload();

  if (upload.status == UPLOAD_FILE_START) {
    otaRestartAt = 0;
    otaActive = true;
    otaResultPending = false;
    otaResult = "NONE";
    setOtaState(OtaState::LOCAL_UPLOAD);
    setOtaDiagnosticStage("LOCAL_FILE_CHECK");
    setOtaDiagnosticProgress(0);
    setOtaDiagnosticError(0, "NONE");
    resetBlinkState();
    localOtaResultIndicatorActive = false;
    localOtaResultIndicatorLastPhase = 0xFFFFFFFFUL;
    showAll(0x000000, 0);
    abortLocalOtaTransaction();
    localOtaBytesReceived = 0;
    localOtaExpectedBytes = 0;

    String filename = upload.filename;
    filename.toLowerCase();
    if (!filename.endsWith(".bin")) {
      failLocalOta("LOCAL_FILE_CHECK", -1, "INVALID_FILE_TYPE");
      return;
    }

    if (!webServer.hasArg("size")) {
      failLocalOta("LOCAL_SIZE_CHECK", -1, "SIZE_REQUIRED");
      return;
    }

    const long parsedSize = webServer.arg("size").toInt();
    if (parsedSize <= 0 ||
        parsedSize > static_cast<long>(OTA_MAX_FIRMWARE_BYTES)) {
      failLocalOta("LOCAL_SIZE_CHECK", -1, "INVALID_FILE_SIZE");
      return;
    }

    localOtaExpectedBytes = static_cast<size_t>(parsedSize);

    const size_t freeSketchSpace =
        static_cast<size_t>(ESP.getFreeSketchSpace());
    if (localOtaExpectedBytes > freeSketchSpace) {
      failLocalOta(
          "LOCAL_SIZE_CHECK",
          OTA_ERROR_SPACE,
          "FIRMWARE_EXCEEDS_FREE_SKETCH_SPACE_" +
              String(static_cast<unsigned long>(freeSketchSpace)));
      return;
    }

    applyOtaSafeOutputs();
    setOtaDiagnosticStage("LOCAL_UPDATE_BEGIN");

    if (!Update.begin(localOtaExpectedBytes)) {
      const int updateErrorCode = static_cast<int>(Update.getError());
      const String updateError = Update.errorString();
      Update.printError(Serial);
      failLocalOta(
          "LOCAL_UPDATE_BEGIN",
          updateErrorCode,
          "UPDATE_BEGIN_FAILED_" + updateError);
      return;
    }

    localOtaStarted = true;
    setOtaDiagnosticStage("LOCAL_RECEIVE");
    setOtaResult(
        "IN_PROGRESS|MODE=LOCAL|STAGE=LOCAL_RECEIVE|PROGRESS=0",
        false);
    return;
  }

  if (upload.status == UPLOAD_FILE_WRITE) {
    if (otaState != OtaState::LOCAL_UPLOAD ||
        !otaActive ||
        !localOtaStarted) {
      return;
    }

    if (upload.currentSize == 0) return;
    setOtaDiagnosticStage("LOCAL_FLASH_WRITE");

    const size_t chunkSize = static_cast<size_t>(upload.currentSize);
    if (localOtaBytesReceived + chunkSize > localOtaExpectedBytes) {
      failLocalOta("LOCAL_SIZE_VERIFY", OTA_ERROR_SIZE, "UPLOAD_SIZE_EXCEEDED");
      return;
    }

    // Validate the ESP32 application-image magic before the first local OTA flash write.
    if (localOtaBytesReceived == 0 &&
        static_cast<uint8_t>(upload.buf[0]) != 0xE9) {
      failLocalOta(
          "LOCAL_IMAGE_VALIDATE",
          OTA_ERROR_MAGIC_BYTE,
          "WRONG_FIRMWARE_MAGIC");
      return;
    }

    const size_t written = Update.write(upload.buf, chunkSize);
    if (written != chunkSize) {
      Update.printError(Serial);
      failLocalOta(
          "LOCAL_FLASH_WRITE",
          OTA_ERROR_WRITE,
          "UPDATE_WRITE_FAILED");
      return;
    }

    localOtaBytesReceived += chunkSize;
    const uint8_t progress = static_cast<uint8_t>(
        min<size_t>(
            100,
            (localOtaBytesReceived * 100ULL) /
                max<size_t>(1, localOtaExpectedBytes)));
    setOtaDiagnosticProgress(progress);
    return;
  }

  if (upload.status == UPLOAD_FILE_END) {
    if (otaState != OtaState::LOCAL_UPLOAD ||
        !otaActive ||
        !localOtaStarted) {
      return;
    }

    setOtaDiagnosticStage("LOCAL_SIZE_VERIFY");
    if (localOtaBytesReceived == 0 ||
        localOtaBytesReceived != localOtaExpectedBytes) {
      char detail[96];
      snprintf(
          detail,
          sizeof(detail),
          "UPLOAD_SIZE_MISMATCH_%lu_%lu",
          static_cast<unsigned long>(localOtaBytesReceived),
          static_cast<unsigned long>(localOtaExpectedBytes));
      failLocalOta("LOCAL_SIZE_VERIFY", OTA_ERROR_SIZE, detail);
      return;
    }

    setOtaDiagnosticProgress(100);
    setOtaDiagnosticStage("LOCAL_IMAGE_VERIFY");

    localOtaStarted = false;
    if (!Update.end(true)) {      const int updateErrorCode = static_cast<int>(Update.getError());
      const String updateError = Update.errorString();
      Update.printError(Serial);
      failLocalOta(
          "LOCAL_IMAGE_VERIFY",
          updateErrorCode,
          "UPDATE_END_FAILED_" + updateError);
      return;
    }

    setOtaDiagnosticStage("LOCAL_BOOT_PARTITION");
    setOtaDiagnosticError(0, "NONE");
    setOtaResult(
        otaSuccessResult("LOCAL", "LOCAL_BOOT_PARTITION", FW_VERSION),
        true);
    setOtaState(OtaState::SUCCESS);
    otaActive = true;
    otaRestartAt = 0;
    localOtaExpectedBytes = 0;

    // Local OTA success has its own visible green blink before restart.
    // The blink is non-blocking and remains under OTA priority supervision.
    startLocalOtaResultIndicator();
    return;
  }

  if (upload.status == UPLOAD_FILE_ABORTED) {
    failLocalOta("LOCAL_RECEIVE", OTA_ERROR_STREAM, "UPLOAD_ABORTED");
  }
}

static void handleOtaRoot() {
  String html = FPSTR(LOCAL_OTA_PAGE);
  html.replace("%VERSION%", FW_VERSION);
  webServer.send(200, "text/html", html);
}

static void handleOtaPost() {
  webServer.sendHeader("Connection", "close");

  if (otaState == OtaState::FAILED) {
    webServer.send(
        500,
        "text/plain",
        "OTA FAILED: " + otaResult);
    return;
  }

  if (otaState == OtaState::SUCCESS) {
    webServer.send(
        200,
        "text/plain",
        "OTA verified. Green indicator active; device will restart.");
    return;
  }

  webServer.send(
      409,
      "text/plain",
      "OTA not finalized: " + otaResult);
}

static void startLocalOtaAp() {
  onlineOtaStartPending = false;
  // Local OTA owns the LED output from the boot-AP boundary onward.
  adaptiveStateIndicatorActive = false;
  adaptiveStateIndicatorLastPhase = 0xFFFFFFFFUL;
  // Boot AP is not a safety state until a Wi-Fi client actually connects.
  // Keep the restored user LED state visible while the AP waits for a client.
  bootApActive = true;
  bootApHadClient = false;
  bootApClientSafe = false;
  otaActive = false;
  setOtaState(OtaState::BOOT_AP);

  Serial.println("WIFI AP: START");
  Serial.println("WIFI AP: STEP 1 SIMPLE SOFTAP");

  const bool apOk = WiFi.softAP(AP_SSID, AP_PASSWORD);

  Serial.print("WIFI AP: SOFTAP RESULT=");
  Serial.println(apOk ? "OK" : "FAIL");
  if (!apOk) {
    Serial.println("WIFI AP: FAIL AT SOFTAP");
    bootApActive = false;
    setOtaState(OtaState::FAILED);
    otaFailureIndicatorUntil = millis() + OTA_FAILURE_INDICATOR_MS;
    requestWiFiOffShutdown();
    bleStartPending = true;
    bleStartRetryAt = wifiOffSettleUntilMs;
    return;
  }

  Serial.println("WIFI AP: STEP 2 HTTP");
  bootApStartedAt = millis();
  Serial.print("WIFI AP: READY SSID=");
  Serial.print(AP_SSID);
  Serial.print(" IP=");
  Serial.println(WiFi.softAPIP());

  webServer.on("/", HTTP_GET, handleOtaRoot);
  webServer.on("/update", HTTP_POST, handleOtaPost, localOtaUploadHandler);
  webServer.begin();
  Serial.println("WIFI AP: HTTP READY");
}

static void stopLocalOtaAp() {
  runHeapCheck("CP01_BEFORE_WEBSERVER_STOP");
  webServer.stop();
  runHeapCheck("CP02_AFTER_WEBSERVER_STOP");

  stopWiFiRadio();
  runHeapCheck("CP03_AFTER_STOP_WIFI_RADIO");
  bootApActive = false;
  if (otaState == OtaState::BOOT_AP) {
    setOtaState(OtaState::IDLE);
  }
}

// ======================== END OTA ENGINE — LOCKED ==========================
static bool setFanState(bool desired, String& reason) {
  if (adaptiveStartPending) {
    reason = "ADAPTIVE_STARTING";
    return false;
  }
  if (adaptiveOn) {
    reason = "ADAPTIVE_ACTIVE";
    return false;
  }

  if (!ntcValid) {
    reason = "NTC_ERROR";
    return false;
  }

  if (!desired && peltierOn) {
    reason = "PELTIER_ON";
    return false;
  }

  if (!desired && hotsideProtectionActiveNow()) {
    reason = "HOTSIDE_PROTECTION";
    return false;
  }

  if (fanOn != desired) {
    bool previousFanOn = fanOn;
    bool previousPeltierOn = peltierOn;
    uint8_t previousFanPwm = fanPwm;
    fanOn = desired;
    applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
  }

  reason = "OK";
  return fanOn == desired;
}

static bool setPeltierState(bool desired, String& reason) {
  if (adaptiveStartPending) {
    reason = "ADAPTIVE_STARTING";
    return false;
  }
  if (adaptiveOn) {
    reason = "ADAPTIVE_ACTIVE";
    return false;
  }

  if (!desired) {
    // An explicit user OFF always cancels a deferred Adaptive-stop restoration.
    adaptiveStopRestorePeltier = false;
    if (peltierOn) {
      bool previousFanOn = fanOn;
      bool previousPeltierOn = peltierOn;
      uint8_t previousFanPwm = fanPwm;
      peltierOn = false;
      applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
    }
    reason = "OK";
    return true;
  }

  if (voltageTransition) {
    reason = "VOLTAGE_TRANSITION";
    return false;
  }

  if (!ntcValid) {
    reason = "NTC_ERROR";
    return false;
  }

  if (!fanOn) {
    reason = "FAN_REQUIRED";
    return false;
  }

  if (hotsideProtectionActiveNow()) {
    reason = "HOTSIDE_PROTECTION";
    return false;
  }

  if (manualPeltierSafetyLatchBlocksPeltier()) {
    reason = "PELTIER_SAFETY_LATCH";
    return false;
  }

  if (!peltierOn) {
    bool previousFanOn = fanOn;
    bool previousPeltierOn = peltierOn;
    uint8_t previousFanPwm = fanPwm;
    peltierOn = true;
    applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
  }

  publishSafetyReason();
  // Peltier ON/OFF commands have no LED feedback. Green is reserved for
  // the Hotside thermal re-arm event.
  reason = peltierOn ? "OK" : safetyReason();
  return peltierOn;
}

static bool forceAdaptiveFiveVolt() {

  if (voltageTransition) {
    pendingVoltage = Voltage::V5;
    return true;
  }

  if (currentVoltage == Voltage::V5) return true;

  return requestVoltage(
      Voltage::V5,
      VoltageRequestSource::ADAPTIVE,
      true);
}

static void activateAdaptiveAfterSafeFiveVolt() {
  if (!adaptiveStartPending || currentVoltage != Voltage::V5) return;
  if (voltageLockActive) {
    adaptiveStartPending = false;
    adaptiveOn = false;
    sendDelta("ADAPTIVE", "OFF");
    return;
  }

  bool previousFanOn = fanOn;
  bool previousPeltierOn = peltierOn;
  uint8_t previousFanPwm = fanPwm;

  if (!ntcValid) {
    adaptiveStartPending = false;
    adaptiveOn = false;
    adaptiveCeiling = Voltage::V12;
    sendDelta("ADAPTIVE", "OFF");
    publishSafetyReason();
    return;
  }

  adaptiveStartPending = false;
  adaptiveOn = true;
  adaptiveCeiling = Voltage::V12;
  adaptiveHotStepPending = false;
  peltierHotOffUntilMs = 0;

  adaptiveHotsideRiseDueMs = 0;
  fanOn = true;
  fanPwm = 100;

  if (hotsideProtectionActiveNow()) {
    adaptiveOn = false;
    adaptiveCeiling = Voltage::V12;
    peltierOn = false;
    sendDelta("ADAPTIVE", "OFF");
    sendDelta("ADAPTIVE_CEILING", "12V");
    applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
    publishSafetyReason();
    return;
  }

  peltierOn = true;
  const uint32_t previousSequence = stateSequence;
  applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);

  if (stateSequence == previousSequence) ++stateSequence;
  sendDelta("ADAPTIVE", "ON");
  sendDelta("ADAPTIVE_CEILING", voltageToString(adaptiveCeiling));
  startAdaptiveStateIndicator(true);

  // All Adaptive profiles wait 5 seconds before their first upward
  // voltage step after the mandatory safe-5V activation.
  adaptiveHotsideRiseDueMs = millis() + 5000UL;

  if (batteryValid) {
    evaluateAdaptiveBattery();
  }
}

static void setAdaptiveState(bool desired, String& reason) {
  if (desired && voltageLockActive) {
    reason = "VOLTAGE_LOCKED";
    return;
  }
  if (desired) {
    // Adaptive is a mode switch only; it never powers on missing cooling outputs.
    // Both Fan and Peltier must already be ON from the Control menu.
    if (!fanOn || !peltierOn) {
      reason = "FAN_AND_PELTIER_REQUIRED";
      return;
    }

    if (manualPeltierSafetyLatchBlocksPeltier()) {
      reason = "PELTIER_SAFETY_LATCH";
      return;
    }

    if (adaptiveOn) {
      reason = "OK";
      return;
    }

    if (adaptiveStartPending) {
      reason = "STARTING";
      return;
    }

    if (!ntcValid) {
      adaptiveOn = false;
      adaptiveStartPending = false;
      adaptiveCeiling = Voltage::V12;
      reason = "NTC_ERROR";
      return;
    }

    // Starting a fresh Adaptive session clears previous thermal downshift history.
    clearAdaptiveThermalRecovery();
    // Stage 1: remain Adaptive-OFF while forcing the hardware to 5V.
    adaptiveStartPending = true;
    adaptiveStopPending = false;
    adaptiveStopRestorePeltier = false;
    adaptiveStopIndicatorPending = false;
    adaptiveCeiling = Voltage::V12;
    adaptiveHotStepPending = false;
    peltierHotOffUntilMs = 0;
    adaptiveHotsideRiseDueMs = 0;

    if (currentVoltage == Voltage::V5 && !voltageTransition) {
      // No selector handoff is required. activateAdaptiveAfterSafeFiveVolt()
      // applies Fan=100%, validates Hotside again, and starts the indicator on success.
      activateAdaptiveAfterSafeFiveVolt();
      reason = adaptiveOn ? "OK" : "NTC_ERROR";
      return;
    }

    // Keep Peltier state intact during the Adaptive safe-5V handoff.
    // requestVoltage() pauses only an active soft-start; a completed ramp stays
    // at 100%. The common safety path still overrides Peltier state if required.
    const bool previousFanOn = fanOn;
    const bool previousPeltierOn = peltierOn;
    const uint8_t previousFanPwm = fanPwm;
    fanPwm = 100;
    applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);

    if (voltageTransition) {
      // Redirect the existing handoff to the required 5V endpoint without
      // forcing an additional Peltier OFF/ON cycle.
      pendingVoltage = Voltage::V5;
      reason = "STARTING";
      return;
    }

    if (!requestVoltage(Voltage::V5, VoltageRequestSource::ADAPTIVE, true)) {
      adaptiveStartPending = false;
      reason = "VOLTAGE_FORCE_FAILED";
      return;
    }

    reason = "STARTING";
    return;
  }

  // OFF cancels an in-flight Adaptive start and retains the safe-5V behavior.
  const bool wasAdaptiveOn = adaptiveOn;
  const bool restorePeltierAfterStop = peltierOn;
  bool previousFanOn = fanOn;
  bool previousPeltierOn = peltierOn;
  uint8_t previousFanPwm = fanPwm;

  adaptiveStartPending = false;
  adaptiveOn = false;
  adaptiveHotStepPending = false;
  peltierHotOffUntilMs = 0;
  adaptiveHotsideRiseDueMs = 0;
  clearAdaptiveThermalRecovery();
  adaptiveCeiling = Voltage::V12;
  adaptiveStopPending = false;
  adaptiveStopRestorePeltier = false;
  adaptiveStopIndicatorPending = false;
  fanPwm = 100;

  const bool handoffRequired =
      currentVoltage != Voltage::V5 || voltageTransition;

  // Keep the logical Peltier state intact during the safe-5V handoff.
  // forceAdaptiveFiveVolt() routes rail changes through requestVoltage(), which
  // pauses only an active soft-start; completed ramps stay at 100%. Explicit OFF
  // and the existing Hotside/NTC/OTA safety paths still take precedence.
  applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
  previousFanOn = fanOn;
  previousPeltierOn = peltierOn;
  previousFanPwm = fanPwm;

  if (!forceAdaptiveFiveVolt()) {
    reason = "VOLTAGE_FORCE_FAILED";
    if (handoffRequired && restorePeltierAfterStop) {
      const bool fanBeforeRestore = fanOn;
      const bool peltierBeforeRestore = peltierOn;
      const uint8_t pwmBeforeRestore = fanPwm;
      peltierOn = true;
      applyCoolingOutputs(
          fanBeforeRestore,
          peltierBeforeRestore,
          pwmBeforeRestore);
      previousFanOn = fanOn;
      previousPeltierOn = peltierOn;
      previousFanPwm = fanPwm;
    }
  } else {
    reason = "OK";
    if (handoffRequired) {
      adaptiveStopPending = true;
      adaptiveStopRestorePeltier = restorePeltierAfterStop;
      adaptiveStopIndicatorPending = wasAdaptiveOn;
    } else if (wasAdaptiveOn) {
      // At 5V already: the OFF state is complete, so show its indicator immediately.
      startAdaptiveStateIndicator(false);
    }
  }

  applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
}
static bool setVoltageLock(bool desired, String& reason) {
  const bool previousActive = voltageLockActive;
  const bool previousSaved = voltageLockSaved;
  bool handoffReady = true;

  if (desired) {
    // Runtime interlock takes effect before NVS I/O or handoff work.
    voltageLockActive = true;
    if (adaptiveOn || adaptiveStartPending) {
      String adaptiveReason;
      setAdaptiveState(false, adaptiveReason);
    }
    adaptiveStartPending = false;
    adaptiveOn = false;

    // Redirect an in-flight transition without restarting its 200 ms clock.
    if (voltageTransition) {
      pendingVoltage = Voltage::V5;
      voltageTransitionSource = VoltageRequestSource::SAFETY;
    } else if (currentVoltage != Voltage::V5) {
      handoffReady = requestVoltage(
          Voltage::V5, VoltageRequestSource::SAFETY, true);
    }

    const bool saved = persistVoltageLockValue(true);
    voltageLockSaved = saved;
    if (previousActive != voltageLockActive || previousSaved != voltageLockSaved) {
      ++stateSequence;
    }
    reason = !handoffReady
        ? "VOLTAGE_FORCE_FAILED"
        : saved ? "OK" : "NVS_SAVE_FAILED";
    return handoffReady && saved;
  }

  // Unlock is fail-closed: don't remove the runtime ceiling until NVS confirms OFF.
  if (!persistVoltageLockValue(false)) {
    voltageLockSaved = false;
    reason = "NVS_SAVE_FAILED";
    return false;
  }

  voltageLockActive = false;
  voltageLockSaved = true;
  if (previousActive != voltageLockActive || previousSaved != voltageLockSaved) {
    ++stateSequence;
  }
  reason = "OK";
  return true;
}

static bool setRgbState(bool desired) {
  if (rgbOn == desired) return true;

  rgbOn = desired;
  ++stateSequence;
  markSettingsDirty();

  if (rgbOn) {
    startUserLedEffect();
  } else {
    stopUserLedOutput();
  }

  sendDelta("RGB", boolText(rgbOn));
  publishLedAnimationSync();
  return true;
}

static bool setFanSpeed(uint8_t value, String& reason) {
  if (voltageTransition) {
    reason = "VOLTAGE_TRANSITION";
    return false;
  }

  if (adaptiveStartPending) {
    reason = "ADAPTIVE_STARTING";
    return false;
  }

  if (value < FAN_PWM_MIN || value > FAN_PWM_MAX || value % FAN_PWM_STEP != 0) {
    reason = "RANGE_50_100_STEP_10";
    return false;
  }

  if (adaptiveOn) {
    reason = "ADAPTIVE_ACTIVE";
    return false;
  }

  if (currentVoltage != Voltage::V12) {
    reason = "MANUAL_12V_ONLY";
    return false;
  }

  if (fanPwm != value) {
    fanPwm = value;
    writeFanPwm();
    sendDelta("FAN_SPEED", String(fanPwm));
  }

  reason = "OK";
  return true;
}

static void handleSettingsReset(const String& group) {
  String normalized = group;
  normalized.trim();
  normalized.toUpperCase();

  if (normalized == "TEMPERATURE") {
    if (adaptiveOn) {
      sendAck("RESET_TEMPERATURE", false, "ADAPTIVE_ACTIVE");
      return;
    }
    const bool changed = hotLimit != 45 || battery5Limit != 25 || battery12Limit != 35;
    hotLimit = 45;
    battery5Limit = 25;
    battery12Limit = 35;
    if (changed) {
      markSettingsDirty();
      enforceSafety();
      sendDelta("TEMP_HOT_LIMIT", String(hotLimit));
      sendDelta("BATT_5", String(battery5Limit));
      sendDelta("BATT_12", String(battery12Limit));
    }
    sendDelta("TEMP_HOT_LIMIT", String(hotLimit));
    sendDelta("BATT_5", String(battery5Limit));
    sendDelta("BATT_12", String(battery12Limit));
    sendDelta("FAN", boolText(fanOn));
    sendDelta("PELTIER", boolText(peltierOn));
    sendAck("RESET_TEMPERATURE", true, "OK");
    return;
  }

  sendAck("RESET", false, "UNKNOWN_GROUP");
}

static void handleCommand(const String& command) {
  if (command == "SYNC") {
    sendFullSync();
    return;
  }

  if (command == "SYNC_READY") {
    bleCommandGateOpen = true;

    sendFullSync();
    sendAck("SYNC_READY", true, "OK");
    return;
  }

  if (command == "OTAENTER") {
    sendAck("OTAENTER", true, "READY");
    return;
  }

  if (command.startsWith("SSID:")) {
    cloudSsid = command.substring(5);
    cloudSsid.trim();
    sendAck("SSID", !cloudSsid.isEmpty(), cloudSsid.isEmpty() ? "INVALID" : "OK");
    return;
  }

  if (command.startsWith("PASS:")) {
    cloudPassword = command.substring(5);
    sendAck("PASS", !cloudPassword.isEmpty(), cloudPassword.isEmpty() ? "INVALID" : "OK");
    return;
  }

  if (command.startsWith("URL:")) {
    cloudUrl = command.substring(4);
    cloudUrl.trim();
    const bool ok = validGitHubFirmwareUrl(cloudUrl);
    sendAck("URL", ok, ok ? "OK" : "HTTPS_REQUIRED");
    return;
  }
  if (command.startsWith("VERSION:")) {
    cloudVersion = command.substring(8);
    cloudVersion.trim();
    sendAck("VERSION", !cloudVersion.isEmpty(), cloudVersion.isEmpty() ? "INVALID" : "OK");
    return;
  }

  if (command == "CLOUDOTA") {
    if (cloudSsid.isEmpty() || cloudPassword.isEmpty() || !validGitHubFirmwareUrl(cloudUrl) || cloudVersion.isEmpty()) {
      sendAck("CLOUDOTA", false, "MISSING_METADATA");
      return;
    }

    if (onlineOtaStartPending) {
      sendAck("CLOUDOTA", false, "ALREADY_PENDING");
      return;
    }

    sendAck("CLOUDOTA", true, "STARTING");
    onlineOtaStartPending = true;
    onlineOtaRequestedAt = millis();

    // Online OTA owns the LED immediately when the request is accepted.
    // This closes the BLE-drain handoff window where the normal user LED
    // effect could otherwise remain visible (often as a static blue frame).
    applyOtaSafeOutputs();
    stopUserLedOutput();
    return;
  }

  if (command == "RGB:ON") {
    const bool ok = setRgbState(true);
    sendDelta("RGB", boolText(rgbOn));
    sendAck("RGB", ok, ok ? "OK" : "FAILED");
    return;
  }

  if (command == "RGB:OFF") {
    const bool ok = setRgbState(false);
    sendDelta("RGB", boolText(rgbOn));
    sendAck("RGB", ok, ok ? "OK" : "FAILED");
    return;
  }

  if (command.startsWith("MODE:")) {
    int value = 0;
    if (!parseIntRange(command.substring(5), 1, 7, value)) {
      sendAck("MODE", false, "INVALID");
      return;
    }

    if (!isSupportedLedModeId(value)) {
      sendAck("MODE", false, "UNSUPPORTED");
      return;
    }

    const LedMode newMode = static_cast<LedMode>(value);
    if (rgbMode != newMode) {
      rgbMode = newMode;
      markSettingsDirty();
      if (rgbOn) startUserLedEffect();
      sendDelta("MODE", String(value));
      publishLedAnimationSync();
    }
    sendDelta("MODE", String(static_cast<uint8_t>(rgbMode)));

    sendAck("MODE", true, "OK");
    return;
  }

  if (command.startsWith("BRIGHTNESS:")) {
    int value = 0;
    if (!parseIntRange(command.substring(11), 1, 100, value)) {
      sendAck("BRIGHTNESS", false, "RANGE_1_100");
      return;
    }

    if (rgbBrightness != static_cast<uint8_t>(value)) {
      rgbBrightness = static_cast<uint8_t>(value);
      markSettingsDirty();
      if (rgbOn) startUserLedEffect();
      sendDelta("BRIGHTNESS", String(value));
    }
    sendDelta("BRIGHTNESS", String(rgbBrightness));

    sendAck("BRIGHTNESS", true, "OK");
    return;
  }

  if (command.startsWith("COLOR:")) {
    uint32_t parsed = 0;
    if (!parseHexColor(command.substring(6), parsed)) {
      sendAck("COLOR", false, "INVALID_HEX");
      return;
    }

    if (rgbColor != parsed) {
      rgbColor = parsed;
      markSettingsDirty();
      if (rgbOn) startUserLedEffect();
      sendDelta("RGB_COLOR", colorToHex(rgbColor));
    }
    sendDelta("RGB_COLOR", colorToHex(rgbColor));

    sendAck("COLOR", true, "OK");
    return;
  }

  if (command.startsWith("HOTLIMIT:")) {
    if (adaptiveOn) {
      sendAck("HOTLIMIT", false, "ADAPTIVE_ACTIVE");
      return;
    }
    int value = 0;
    if (!parseIntRange(command.substring(9), HOT_LIMIT_MIN, HOT_LIMIT_MAX, value)) {
      sendAck("HOTLIMIT", false, "RANGE_40_50");
      return;
    }

    if (hotLimit != value) {
      hotLimit = value;
      markSettingsDirty();
      enforceSafety();
      sendDelta("TEMP_HOT_LIMIT", String(hotLimit));
    }
    sendDelta("TEMP_HOT_LIMIT", String(hotLimit));

    sendAck("HOTLIMIT", true, "OK");
    return;
  }

  if (command.startsWith("BATT5:")) {
    if (adaptiveOn) {
      sendAck("BATT5", false, "ADAPTIVE_ACTIVE");
      return;
    }
    int value = 0;
    if (!parseIntRange(command.substring(6), BATTERY_LIMIT_MIN, BATTERY5_LIMIT_MAX, value)) {
      sendAck("BATT5", false, "RANGE_20_30");
      return;
    }

    if (value >= battery12Limit - 1) {      sendAck("BATT5", false, "MUST_BE_BELOW_BATT12");
      return;
    }

    if (battery5Limit != value) {
      battery5Limit = value;
      markSettingsDirty();
      sendDelta("BATT_5", String(battery5Limit));
    }
    sendDelta("BATT_5", String(battery5Limit));

    sendAck("BATT5", true, "OK");
    return;
  }

  if (command.startsWith("BATT12:")) {
    if (adaptiveOn) {
      sendAck("BATT12", false, "ADAPTIVE_ACTIVE");
      return;
    }
    int value = 0;
    if (!parseIntRange(command.substring(7), BATTERY12_LIMIT_MIN, BATTERY12_LIMIT_MAX, value)) {
      sendAck("BATT12", false, "RANGE_30_40");
      return;
    }

    if (value <= battery5Limit + 1) {
      sendAck("BATT12", false, "MUST_BE_ABOVE_BATT5");
      return;
    }

    if (battery12Limit != value) {
      battery12Limit = value;
      markSettingsDirty();
      sendDelta("BATT_12", String(battery12Limit));
    }
    sendDelta("BATT_12", String(battery12Limit));

    sendAck("BATT12", true, "OK");
    return;
  }

  if (command.startsWith("VOLTAGE_LOCK:")) {
    String desiredText = command.substring(13);
    desiredText.trim();
    desiredText.toUpperCase();
    if (desiredText != "ON" && desiredText != "OFF") {
      sendAck("VOLTAGE_LOCK", false, "INVALID");
      return;
    }

    String reason;
    const bool ok = setVoltageLock(desiredText == "ON", reason);
    sendDelta("VOLTAGE_LOCK", boolText(voltageLockActive));
    sendDelta("VOLTAGE_LOCK_SAVED", boolText(voltageLockSaved));
    sendDelta("ADAPTIVE", boolText(adaptiveOn));
    sendDelta("ADAPTIVE_CEILING", voltageToString(adaptiveCeiling));
    sendDelta("FAN", boolText(fanOn));
    sendDelta("PELTIER", boolText(peltierOn));
    sendAck("VOLTAGE_LOCK", ok, reason);
    return;
  }

  if (command.startsWith("VOLTAGE:")) {
    if (adaptiveOn) {
      sendAck("VOLTAGE", false, "ADAPTIVE_ACTIVE");
      return;
    }

    String rawTarget = command.substring(8);
    rawTarget.trim();
    Voltage target = voltageFromString(rawTarget);
    const bool requestedValid = rawTarget.equalsIgnoreCase("5V") ||
                                rawTarget.equalsIgnoreCase("9V") ||
                                rawTarget.equalsIgnoreCase("12V");
    if (!requestedValid) {
      sendAck("VOLTAGE", false, "INVALID");
      return;
    }

    if (voltageLockActive && target != Voltage::V5) {
      triggerVoltageLockRejectionFlash();
      sendAck("VOLTAGE", false, "VOLTAGE_LOCKED");
      return;
    }
    const bool accepted = requestVoltage(target, VoltageRequestSource::MANUAL, false);
    sendAck("VOLTAGE", accepted,
            accepted ? "ACCEPTED" : "VOLTAGE_GUARD_OR_BUSY");
    return;
  }

  if (command == "FAN:ON") {
    String reason;
    const bool ok = setFanState(true, reason);
    sendDelta("FAN", boolText(fanOn));
    sendDelta("PELTIER", boolText(peltierOn));
    sendAck("FAN", ok, reason);
    return;
  }

  if (command == "FAN:OFF") {
    String reason;
    const bool ok = setFanState(false, reason);
    sendDelta("FAN", boolText(fanOn));
    sendDelta("PELTIER", boolText(peltierOn));
    sendAck("FAN", ok, reason);
    return;
  }

  if (command == "PELTIER:ON") {
    String reason;
    const bool ok = setPeltierState(true, reason);
    sendDelta("FAN", boolText(fanOn));
    sendDelta("PELTIER", boolText(peltierOn));
    if (!ok) sendDelta("SAFETY_REASON", reason);
    sendAck("PELTIER", ok, reason);
    return;
  }

  if (command == "PELTIER:OFF") {
    String reason;
    const bool ok = setPeltierState(false, reason);
    sendDelta("FAN", boolText(fanOn));
    sendDelta("PELTIER", boolText(peltierOn));
    sendAck("PELTIER", ok, reason);
    return;
  }

  if (command.startsWith("ADAPTIVE_PROFILE:")) {
    if (voltageLockActive) {
      sendAck("ADAPTIVE_PROFILE", false, "VOLTAGE_LOCKED");
      return;
    }
    if (adaptiveStartPending) {
      sendAck("ADAPTIVE_PROFILE", false, "ADAPTIVE_STARTING");
      return;
    }
    if (adaptiveOn) {
      sendAck("ADAPTIVE_PROFILE", false, "ADAPTIVE_ACTIVE");
      return;
    }

    String rawProfile = command.substring(17);
    rawProfile.trim();
    rawProfile.toUpperCase();

    AdaptiveProfile nextProfile;
    if (rawProfile == "HOTSIDE") {
      nextProfile = AdaptiveProfile::HOTSIDE_PROTECTION;
    } else if (rawProfile == "HOTSIDE_BATTERY") {
      nextProfile = AdaptiveProfile::HOTSIDE_BATTERY;
    } else {
      sendAck("ADAPTIVE_PROFILE", false, "INVALID");
      return;
    }

    if (adaptiveProfile != nextProfile) {
      adaptiveProfile = nextProfile;
      sendDelta("ADAPTIVE_PROFILE",
                adaptiveProfile == AdaptiveProfile::HOTSIDE_PROTECTION
                    ? "HOTSIDE"
                    : "HOTSIDE_BATTERY");
    }
    sendDelta("ADAPTIVE_PROFILE",
              adaptiveProfile == AdaptiveProfile::HOTSIDE_PROTECTION
                  ? "HOTSIDE"
                  : "HOTSIDE_BATTERY");

    sendAck("ADAPTIVE_PROFILE", true, "OK");
    return;
  }

  if (command == "ADAPTIVE:ON") {
    String reason;
    setAdaptiveState(true, reason);
    sendDelta("ADAPTIVE", boolText(adaptiveOn));
    sendDelta("ADAPTIVE_CEILING", voltageToString(adaptiveCeiling));
    const bool accepted = adaptiveOn || adaptiveStartPending;
    sendAck("ADAPTIVE", accepted, reason);
    return;
  }

  if (command == "ADAPTIVE:OFF") {
    String reason;
    setAdaptiveState(false, reason);
    sendDelta("ADAPTIVE", boolText(adaptiveOn));
    sendDelta("ADAPTIVE_CEILING", voltageToString(adaptiveCeiling));
    sendDelta("FAN", boolText(fanOn));
    sendDelta("PELTIER", boolText(peltierOn));
    const bool accepted = reason == "OK";
    sendAck("ADAPTIVE", accepted, reason);
    return;
  }

  if (command.startsWith("FANSPEED:")) {
    int value = 0;
    String reason;
    if (!parseIntRange(command.substring(9), FAN_PWM_MIN, FAN_PWM_MAX, value)) {
      sendAck("FANSPEED", false, "RANGE_50_100_STEP_10");
      return;
    }
    const bool ok = setFanSpeed(static_cast<uint8_t>(value), reason);
    sendDelta("FAN_SPEED", String(fanPwm));
    sendDelta("FAN", boolText(fanOn));
    sendAck("FANSPEED", ok, reason);
    return;
  }

  if (command.startsWith("RESET:")) {
    handleSettingsReset(command.substring(6));
    return;
  }

  if (command.startsWith("PHONE:BT=")) {
    float value = 0.0f;
    if (!parseFloatRange(command.substring(9), 0.0f, 100.0f, value)) {
      invalidateBatterySource();
      return;
    }

    if (!isfinite(value) || value < 0.0f || value > 100.0f) {
      if (batteryValid || !isnan(batteryC)) {
        batteryValid = false;
        batteryC = NAN;
        sendDelta("BATTERY", "--");
        sendDelta("BATTERY_VALID", "0");
      }
      return;
    }

    const bool wasValid = batteryValid;
    const bool valueChanged = !wasValid || isnan(batteryC) || fabsf(batteryC - value) > 0.05f;

    batteryC = value;
    batteryValid = true;
    lastBatteryRxMs = millis();

    if (valueChanged) sendDelta("BATTERY", formatTemperature(batteryC, true));
    if (!wasValid) sendDelta("BATTERY_VALID", "1");

    if (adaptiveOn &&
        adaptiveProfile == AdaptiveProfile::HOTSIDE_BATTERY) {
      sendDelta("ADAPTIVE_PROFILE", "HOTSIDE_BATTERY");
    }

    if (adaptiveOn) {
      evaluateAdaptiveBattery();
    }
    return;
  }

  sendAck("COMMAND", false, "UNKNOWN");
}

static void processPendingOnlineOtaStart() {
  if (!onlineOtaStartPending || otaActive || bootApActive) return;

  const bool queueDrained = bleTxCount == 0;
  const bool txSettled = queueDrained && millis() >= bleNextNotifyAt;
  const bool waitExpired = millis() - onlineOtaRequestedAt >= ONLINE_OTA_START_WAIT_MS;
  if (!txSettled && !waitExpired && bleClientConnected) return;

  onlineOtaStartPending = false;
  startOnlineOta();
}

static void executeTouchSingle() {
  if (otaActive) return;

  if (voltageLockActive) {
    triggerVoltageLockRejectionFlash();
    sendAck("TOUCH_VOLTAGE", false, "VOLTAGE_LOCKED");
    return;
  }

  if (adaptiveOn || adaptiveStartPending) {
    triggerVoltageLockRejectionFlash();
    sendAck("TOUCH_VOLTAGE", false, "ADAPTIVE_ACTIVE");
    return;
  }

  // Derive each step from the physically applied rail: 5V -> 9V -> 12V -> 5V.
  const Voltage next = currentVoltage == Voltage::V5
      ? Voltage::V9
      : currentVoltage == Voltage::V9 ? Voltage::V12 : Voltage::V5;

  const bool accepted = requestVoltage(next, VoltageRequestSource::TOUCH, false);
  if (!accepted) triggerVoltageLockRejectionFlash();

  sendAck("TOUCH_VOLTAGE", accepted,
          accepted ? "OK" : (voltageLockActive ? "VOLTAGE_LOCKED" : "VOLTAGE_GUARD_OR_BUSY"));
}

static void executeTouchDouble() {
  if (otaActive) return;

  const bool accepted = setRgbState(!rgbOn);
  sendAck("TOUCH_RGB", accepted, accepted ? "OK" : "FAILED");
}

static void executeTouchLong() {
  if (otaActive) return;
  // Fan/Peltier are forced OFF during the initial boot AP window.
  // Touch remains active, but cooling cannot be started until startup completes.
  if (bootApActive && !bootApClientSafe) return;

  // Preserve the existing Touch Adaptive-OFF path. While Adaptive is active,
  // the 5-second hold exits Adaptive rather than directly toggling cooling.
  if (adaptiveOn) {
    String reason;
    setAdaptiveState(false, reason);

    // Touch bypasses handleCommand("ADAPTIVE:OFF"), so publish the authoritative
    // mode and cooling snapshot here as well. App dashboard and Floating Monitor
    // consume these state deltas; an ACK alone only reports the Touch outcome.
    sendDelta("ADAPTIVE", boolText(adaptiveOn));
    sendDelta("ADAPTIVE_CEILING", voltageToString(adaptiveCeiling));
    sendDelta("FAN", boolText(fanOn));
    sendDelta("PELTIER", boolText(peltierOn));
    sendDelta("FAN_SPEED", String(fanPwm));

    if (adaptiveOn) {
      sendAck("TOUCH_ADAPTIVE", false, reason);
      return;
    }

    sendAck("TOUCH_ADAPTIVE", true, "OFF");
    return;
  }

  // Toggle both outputs as one paired control. Existing safety rules remain authoritative.
  const bool desired = !(fanOn && peltierOn);
  bool previousFanOn = fanOn;
  bool previousPeltierOn = peltierOn;
  uint8_t previousFanPwm = fanPwm;

  if (desired && hotsideProtectionActiveNow()) {
    sendAck("TOUCH_COOLING", false, "HOTSIDE_PROTECTION");
    return;
  }

  if (desired && manualPeltierSafetyLatchBlocksPeltier()) {
    sendAck("TOUCH_COOLING", false, "PELTIER_SAFETY_LATCH");
    return;
  }

  // Hardware touch ON has no fan-speed control: always run the fan at 100%.
  // Peltier OFF -> ON still enters the nominal 12-second duty-step soft-start.
  if (desired) fanPwm = 100;

  fanOn = desired;
  peltierOn = desired;
  applyCoolingOutputs(previousFanOn, previousPeltierOn, previousFanPwm);
  publishSafetyReason();
  // Peltier ON/OFF commands have no LED feedback. Green is reserved for
  // the Hotside thermal re-arm event.
  sendAck("TOUCH_COOLING", peltierOn == desired,
          desired ? (peltierOn ? "ON" : safetyReason()) : "OFF");
}

static void processTouchInput() {
  static constexpr uint32_t STARTUP_GRACE_MS = 1000;
  static constexpr uint32_t QUALIFICATION_MS = 30;
  static constexpr uint32_t MIN_TAP_PRESS_MS = 60;
  static constexpr uint32_t TAP_MAX_PRESS_MS = 500;
  static constexpr uint32_t DOUBLE_TAP_WINDOW_MS = 800;
  static constexpr uint32_t LONG_PRESS_MS = 5000;

  const uint32_t now = millis();

  // Give the TTP223 time to complete its power-on calibration.
  if (now < STARTUP_GRACE_MS) return;

  // ---------- RAW INPUT QUALIFICATION ----------
  const bool rawState = digitalRead(PIN_TOUCH) == HIGH;

  static bool filterInitialized = false;
  static bool lastRawState = false;
  static uint32_t rawStateChangedAt = 0;
  static uint32_t rawPressStartedAt = 0;
  static bool qualifiedState = false;
  static bool startupTouchBlocked = false;

  if (!filterInitialized) {
    filterInitialized = true;
    lastRawState = rawState;
    rawStateChangedAt = now;
    qualifiedState = rawState;
    rawPressStartedAt = now;
    startupTouchBlocked = rawState;  } else if (rawState != lastRawState) {
    lastRawState = rawState;
    rawStateChangedAt = now;
    if (rawState) rawPressStartedAt = now;
  }

  bool edgeDown = false;
  bool edgeUp = false;

  if (rawState != qualifiedState &&
      now - rawStateChangedAt >= QUALIFICATION_MS) {
    qualifiedState = rawState;
    if (qualifiedState) {
      edgeDown = true;
    } else {
      edgeUp = true;
    }
  }

  // Never convert a touch already held during boot into a gesture.
  if (startupTouchBlocked) {
    if (edgeUp) {
      startupTouchBlocked = false;
      qualifiedState = false;
    }
    return;
  }

  // ---------- GESTURE ENGINE ----------
  static bool inputPressed = false;
  static bool longPressHandled = false;
  static uint32_t pressStartedAt = 0;
  static uint32_t sequenceStartedAt = 0;
  static uint8_t tapCount = 0;
  static bool secondTapInProgress = false;
  static bool multiTapCancelled = false;

  // If a pending first/second tap sequence expires before a new press,
  // resolve it before treating the new press as a fresh gesture.
  if (edgeDown && tapCount > 0 && !inputPressed &&
      now - sequenceStartedAt >= DOUBLE_TAP_WINDOW_MS) {
    if (tapCount == 1) {
      executeTouchSingle();
    } else if (tapCount == 2) {
      executeTouchDouble();
    }
    tapCount = 0;
    sequenceStartedAt = 0;
    secondTapInProgress = false;
  }

  if (edgeDown) {
    inputPressed = true;
    longPressHandled = false;
    pressStartedAt = now;

    if (tapCount == 1 &&
        now - sequenceStartedAt < DOUBLE_TAP_WINDOW_MS) {
      secondTapInProgress = true;
      multiTapCancelled = false;
    } else if (tapCount == 2 &&
               now - sequenceStartedAt < DOUBLE_TAP_WINDOW_MS) {
      // Preserve the existing safety/UX rule: 3+ taps in one double-tap
      // sequence cancel the sequence without executing Voltage or RGB.
      tapCount = 0;
      sequenceStartedAt = 0;
      secondTapInProgress = false;
      multiTapCancelled = true;
    } else {
      secondTapInProgress = false;
      multiTapCancelled = false;
    }
  }

  // Long press runs continuously while the qualified input stays HIGH.
  // A release occurring after 5 seconds is also treated as a long press.
  if (inputPressed && !longPressHandled &&
      now - pressStartedAt >= LONG_PRESS_MS) {
    longPressHandled = true;
    tapCount = 0;
    sequenceStartedAt = 0;
    secondTapInProgress = false;
    multiTapCancelled = false;
    executeTouchLong();
  }

  if (edgeUp) {
    inputPressed = false;

    const uint32_t rawPressDuration =
        (rawStateChangedAt >= rawPressStartedAt)
            ? (rawStateChangedAt - rawPressStartedAt)
            : (now - pressStartedAt);

    if (longPressHandled || rawPressDuration > TAP_MAX_PRESS_MS) {
      tapCount = 0;
      sequenceStartedAt = 0;
      secondTapInProgress = false;
      multiTapCancelled = false;
    } else if (rawPressDuration >= MIN_TAP_PRESS_MS) {
      if (multiTapCancelled) {
        // Consume the cancelling third tap without creating a new tap.
        tapCount = 0;
        sequenceStartedAt = 0;
        secondTapInProgress = false;
        multiTapCancelled = false;
      } else if (tapCount == 0) {
        // A valid first tap starts the double-tap decision window at release.
        tapCount = 1;
        sequenceStartedAt = now;
        secondTapInProgress = false;
      } else if (tapCount == 1 && secondTapInProgress) {
        // Count the second tap now, but resolve the double only when the
        // decision window expires. This preserves 3+ tap cancellation.
        tapCount = 2;
        secondTapInProgress = false;
      }
    } else if (multiTapCancelled) {
      multiTapCancelled = false;
      tapCount = 0;
      sequenceStartedAt = 0;
      secondTapInProgress = false;
    } else if (tapCount == 1 && secondTapInProgress) {
      // Too-short second attempt is ignored; preserve the valid first tap.
      secondTapInProgress = false;
    }
  }

  // Resolve the completed tap sequence after the decision window.
  // A second tap that started before the deadline may release after it;
  // in that case tapCount == 2 and the double is resolved immediately here.
  if (!inputPressed && tapCount > 0 &&
      now - sequenceStartedAt >= DOUBLE_TAP_WINDOW_MS) {
    if (tapCount == 1) {
      executeTouchSingle();
    } else if (tapCount == 2) {
      executeTouchDouble();
    }
    tapCount = 0;
    sequenceStartedAt = 0;
    secondTapInProgress = false;
    multiTapCancelled = false;
  }
}

// ============================================================================
// ====================== OTA PRIORITY SUPERVISOR — LOCKED ====================
// Executed first by loop(). OTA gets control before normal feature processing.
// ============================================================================
// Global OTA supervisor: service OTA before normal application logic and own the LED/output path when active.
static bool serviceOtaPriority() {
  if (otaState == OtaState::SUCCESS &&
      otaRestartAt != 0 &&
      millis() >= otaRestartAt) {
    // Write the one-boot success handoff only at the actual restart boundary.
    // Power removal before this boundary leaves no persistent OTA result.
    String resultUpper = otaResult;
    resultUpper.toUpperCase();
    if (resultUpper.startsWith("OTA_SUCCESS|") && prefsReady) {
      prefs.putString("otaBootResult", otaResult);
    }
    ESP.restart();
    return true;
  }

  if (bootApActive) {
    webServer.handleClient();
    const uint8_t clientCount = WiFi.softAPgetStationNum();

    if (clientCount > 0 && !bootApHadClient) {
      bootApHadClient = true;
      bootApClientSafe = true;
      applyOtaSafeOutputs();
      stopUserLedOutput();
      stopBleForBootWiFiClient();
    } else if (clientCount == 0 &&
               bootApClientSafe &&
               otaState == OtaState::BOOT_AP &&
               !otaActive) {
      // Safety is tied to an actual Wi-Fi client/session, not to AP power-on.
      // If the client leaves before Local OTA starts, restore normal runtime
      // immediately while keeping BLE disabled until Wi-Fi is off.
      bootApClientSafe = false;
      bootApHadClient = false;
      Serial.println("WIFI AP: CLIENT DISCONNECTED -> NORMAL RUNTIME");
      return false;
    } else if (otaState != OtaState::LOCAL_UPLOAD &&
               !otaActive &&
               millis() - bootApStartedAt >= BOOT_AP_HARD_LIMIT_MS) {
      stopLocalOtaAp();
      bootApClientSafe = false;
      Serial.println("WIFI AP: HARD TIMEOUT -> BLE HANDOFF");
      bootApHadClient = false;
      bleStartPending = true;
      bleStartRetryAt = millis();
      return false;
    } else if (clientCount == 0 &&
               otaState != OtaState::LOCAL_UPLOAD &&
               !otaActive &&
               millis() - bootApStartedAt >= BOOT_AP_TIMEOUT_MS) {
      stopLocalOtaAp();
      bootApClientSafe = false;
      Serial.println("WIFI AP: TIMEOUT -> BLE HANDOFF");
      bootApHadClient = false;
      bleStartPending = true;
      bleStartRetryAt = millis();
      return false;
    }

    if (bootApClientSafe ||
        otaState == OtaState::LOCAL_UPLOAD ||
        otaActive) {
      processLeds();
      return true;
    }

    // No client connected: boot AP is only a waiting network service.
    // Normal LED/touch/application processing continues immediately.
    return false;
  }

  if (otaState == OtaState::LOCAL_UPLOAD) {
    webServer.handleClient();
    processLeds();
    return true;
  }

  if (otaActive &&
      (otaState != OtaState::SUCCESS ||
       onlineResultIndicatorActive)) {
    processOnlineOta();
    // Result indicators are rendered exclusively by processOnlineOta().
    // The normal LED renderer resumes only after the indicator/recovery state
    // has ended, preventing double-driving and clipped red/green flashes.
    if (!onlineResultIndicatorActive) {
      processLeds();
    }
    return true;
  }

  return false;
}

// ================ END OTA PRIORITY SUPERVISOR — LOCKED =====================

static void setupTouch() {
  pinMode(PIN_TOUCH, INPUT);
}

static void initializeRuntimeFeatures() {
  if (runtimeFeaturesReady) return;

  Serial.println("BOOT: INIT HARDWARE");

  pinMode(PIN_12V, OUTPUT);
  pinMode(PIN_9V, OUTPUT);
  pinMode(PIN_FAN, OUTPUT);
  pinMode(PIN_PELTIER, OUTPUT);
  digitalWrite(PIN_12V, OUTPUT_OFF);
  digitalWrite(PIN_9V, OUTPUT_OFF);
  digitalWrite(PIN_FAN, OUTPUT_OFF);
  digitalWrite(PIN_PELTIER, OUTPUT_OFF);

  pinMode(PIN_NTC, INPUT);
  pinMode(PIN_TOUCH, INPUT);
  setupTouch();

  analogReadResolution(12);
  analogSetPinAttenuation(PIN_NTC, ADC_11db);

  ledcAttach(PIN_FAN, FAN_PWM_FREQ, FAN_PWM_RESOLUTION);
  ledcWrite(PIN_FAN, 0);
  ledcAttach(PIN_PELTIER, PELTIER_PWM_FREQ, PELTIER_PWM_RESOLUTION);
  lastPeltierDuty = 0;

  leds.begin();
  // Initialize the LED hardware to a known OFF frame first.
  // loadSettings() restores the persisted user LED state immediately after this.
  clearAllLeds();

  loadSettings();

  currentVoltage = Voltage::V5;
  pendingVoltage = Voltage::V5;
  fanOn = false;
  peltierOn = false;
  peltierVoltagePauseActive = false;
  peltierSoftStarting = false;
  peltierSoftStartLastStepMs = 0;
  lastPeltierDuty = 0;
  adaptiveOn = false;
  adaptiveCeiling = Voltage::V12;
  fanPwm = 100;

  batteryValid = false;
  batteryC = NAN;
  ntcValid = false;
  hotsideC = NAN;

  runtimeFeaturesReady = true;

  lastNtcReadMs = millis() - NTC_READ_INTERVAL_MS;
  sampleNtcIfDue();
  enforceSafety();

  Serial.println("BOOT: FEATURES READY");
}

// Arduino entry point: initialize diagnostics/hardware, then defer the boot SoftAP handoff to loop().
void setup() {
  otaDiagnosticStage = "BOOT_AP";
  otaDiagnosticError = "NONE";
  otaDiagnosticErrorCode = 0;
  otaDiagnosticProgress = 0;
  otaDiagnosticLastPublishedProgress = 255;

  Serial.begin(115200);
  Serial.println();
  Serial.print("BOOT: RESET_REASON=");
  Serial.println(resetReasonText());
  Serial.print("JE X FYZ: BOOT ");
  Serial.print(FW_VERSION);
  Serial.println(" / CORE 3.3.7 ARDUINO STANDARD HEAP-DIAG");

  initializeRuntimeFeatures();

  // ========================================================================
  // ======================= OTA BOOT PATH — PROTECTED =======================
  // Match the Horizon Cooler runtime context: complete setup() first, then
  // enter the official Arduino Wi-Fi AP path from loop(). BLE is not started
  // while the boot AP window owns the single radio.
  // ========================================================================
  bootApPending = true;
  Serial.println("BOOT: WIFI AP DEFERRED TO LOOP");
  // ==================== END OTA BOOT PATH — PROTECTED =====================
}

// Cooperative runtime scheduler. OTA has absolute priority; normal features run only after the OTA gate releases.
void loop() {
  // =================== OTA LOOP PRIORITY — PROTECTED =======================
  // ================= OTA PRIORITY: DO NOT MOVE DOWN =================
  if (serviceOtaPriority()) return;

  if (bootApPending) {
    bootApPending = false;
    Serial.println("BOOT: START WIFI AP FROM LOOP");
    startLocalOtaAp();
  }

  serviceBleStartRecovery();

  if (bleLedResumePending.load(std::memory_order_acquire) && !otaActive && !bootApActive) {
    bleLedResumePending.store(false, std::memory_order_relaxed);
    if (rgbOn) {
      startUserLedEffect();
    } else {
      stopUserLedOutput();
    }
  }

  if (bleQueueResetPending) {
    bleQueueResetPending = false;
    clearBleTxQueue();
    clearBleRxQueue();
  }

  serviceBleTx();
  processBleRxQueue();
  processPendingOnlineOtaStart();

  if (serviceOtaPriority()) return;
  // ================ END OTA LOOP PRIORITY — PROTECTED ======================

  processHeapDiagPostAdvertisingChecks();

  processTouchInput();
  sampleNtcIfDue();
  updateHotsideRearmStability();
  updateBatteryValidity();
  processBatteryLinkState();
  processAdaptiveHotTimer();
  completeVoltageTransition();
  if (voltageLockActive && !voltageTransition && currentVoltage != Voltage::V5) {
    requestVoltage(Voltage::V5, VoltageRequestSource::SAFETY, true);
  }
  processAdaptiveHotsideFallback();
  evaluateAdaptiveBattery();
  processAdaptiveFanControl();

  const bool bootCoolingLocked =
      bootApActive &&
      !bootApClientSafe &&
      otaState == OtaState::BOOT_AP;
  if (bootCoolingLocked) {
    bool previousFanOn = fanOn;
    bool previousPeltierOn = peltierOn;
    uint8_t previousFanPwm = fanPwm;
    fanOn = false;
    peltierOn = false;
    peltierVoltagePauseActive = false;
    peltierSoftStarting = false;
    peltierSoftStartLastStepMs = 0;
    if (runtimeFeaturesReady) {
      ledcWrite(PIN_FAN, 0);
      if (lastPeltierDuty != 0) {
        ledcWrite(PIN_PELTIER, 0);
        lastPeltierDuty = 0;
      }
    }

    if (fanOn != previousFanOn ||
        peltierOn != previousPeltierOn ||
        fanPwm != previousFanPwm) {
      ++stateSequence;
      if (fanOn != previousFanOn) sendDelta("FAN", boolText(fanOn));
      if (peltierOn != previousPeltierOn) sendDelta("PELTIER", boolText(peltierOn));
      if (fanPwm != previousFanPwm) sendDelta("FAN_SPEED", String(fanPwm));
    }
  } else {
    enforceSafety();
  }

  processPeltierSoftStart();
  processSettingsPersistence();

  static uint32_t lastHotTelemetryMs = 0;
  if (millis() - lastHotTelemetryMs >= NTC_READ_INTERVAL_MS) {
    lastHotTelemetryMs = millis();
    sendHotsideTelemetry();
  }

  processLeds();
  serviceBleTx();

  yield();
}
# JE Cooler X — Native App Specification

## Scope and application identity

This application is the legacy JE X FYZ Flutter application itself, imported into this repository under DEC-BRAIN-037 so that the shipped behaviour is the predecessor's rather than a reproduction. `TenzoNkz/JEXFYZ-App` is the read-only source of that code and is no longer the distribution channel. The application keeps namespace and production application ID `com.horizontalzzz.jexfyz`; its non-publishing Debug build adds `.debug`. No store publication, OTA operation, firmware change or physical test is authorized here.

## Screens and state

The app provides Home, Control, Temperature, Connection, Lighting, Floating Monitor and Settings surfaces. Each reading displayed as live device data must originate from the connected P1 session. Unknown or missing values remain unavailable; there are no synthetic sensor values.

Control supports the inherited P1 commands and interlocks: manual/Adaptive mode, Peltier, Fan, 5/9/12V, and supported fan-speed ranges. Commands are gated on an active P1 session; relevant operations require matching ACK and/or authoritative telemetry confirmation. Peltier cannot be enabled while Adaptive is active. Fan OFF is rejected while Peltier is ON. Voltage lock and Adaptive state continue to gate voltage/fan-speed operations.

Temperature history records only received telemetry fields and retains at most 30 days of local samples. Settings retain language, appearance, notification preferences, Auto Connect and known cooler identity. Auto Connect is passive: it does not prompt for permissions or enable Bluetooth.

Lighting exposes RGB power, firmware modes, brightness and colour commands. UI updates are driven by device telemetry rather than optimistic local claims. The Floating Monitor is opt-in, requires Android overlay permission, and reuses the existing BLE session.

## Safety and identity

- Official-App identity authorization remains **NOT IMPLEMENTED**. BLE bonding/encryption, a valid P1 frame, and `SYNC_READY` are not official-App trust evidence.
- The application does not invent firmware telemetry or indicate hardware safety.
- No firmware flashing, OTA execution, GPIO, serial, USB, energised load or physical operation is included.
- Permissions are requested only at the point of use; notification and overlay behavior are permission-aware.

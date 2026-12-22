# JE X FYZ Firmware V7.3

The sole active sketch is `JEXFYZ-V7.3.ino` in this directory and declares `FW_VERSION="V7.3"`.

Peltier PWM remains 20 kHz / 8-bit. The OFF→ON soft-start uses a 12,000 ms nominal duty envelope with at most one 8-bit count added per 47 ms. Each due loop schedules from its actual execution time; delayed loops do not replay missed increments. This bounds average commanded-duty slew only. It is not measured-current limiting and does not suppress the 20 kHz switching-edge amplitude.

The previous V7.2 sketch is retained in Git history. Repository source checks and host-side helper tests do not compile the full Arduino sketch. Arduino-ESP32 Core 3.3.7 compilation, BIN-to-source identity, OTA/flash, and physical/electrical/thermal/touch acceptance remain separate owner validation.

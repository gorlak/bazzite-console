# Marantz receiver

The receiver is CEC logical address 5 (Audio System). With the PC on one of its inputs,
it decides whether HDMI from the PC reaches the TV, so its CEC behaviour matters as
much as the TV's.

## Models

### CINEMA 60 (scootscoot)

- **Doesn't wake on Image View On or Active Source.** It wakes on a **System Audio
  Mode Request**, so `cec-power` sends one when the receiver reports standby.
- **Often doesn't pass HDMI hotplug through in standby.** The PC then has no EDID and
  no physical address, which is why hosts behind it need `CEC_FALLBACK_PA`.
- **Often doesn't answer power-status queries while it boots,** so `cec-power` only
  retries a wake when the receiver explicitly reports standby.
- CEC 1.4: like the LG TV, ignores the CEC 2.0 Backup logical addresses.

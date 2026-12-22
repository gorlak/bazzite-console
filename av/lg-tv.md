# LG TV

LG calls HDMI-CEC **SIMPLINK**. Turn on SIMPLINK and **Auto Power Sync** (in the
SIMPLINK settings) so the TV powers on and off with CEC commands. LG TVs are CEC 1.4:
they ignore devices on the CEC 2.0 Backup logical addresses (12/13), which matters
when the Playback addresses are full (see
[`pc/pulse-eight-cec-adapter`](../pc/pulse-eight-cec-adapter/README.md)).

## Models

### scootscoot's LG TV

- Physical address 0.0.0.0, receiver on HDMI 1.
- **Ignored direct Standby and power-status queries from the PC** until a firmware
  update through the TV's own menu (2026-12-08). If the TV won't go to standby or never
  answers `--give-device-power-status`, update the firmware first.

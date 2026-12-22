# scootscoot

Bazzite (KDE/Kinoite, Steam game mode) gaming appliance.

- **TV:** LG (CEC 1.4)
- **Receiver:** Marantz CINEMA 60. The PC is on input 5.
- **CEC adapter:** Pulse-Eight USB (`2548:1002`)
- **Controller:** Xbox Wireless Controller via Xbox Wireless Adapter (`045e:02e6`, xone
  driver), on its own extension cable to a motherboard port (no hub)
- **Board:** ASUS ROG STRIX X570-I GAMING (BIOS 4021), Ryzen 7 5800X3D, Radeon RX 9070-series

Full hardware and software versions: [`inventory.md`](inventory.md). Regenerate it with
`tools/inventory > hosts/scootscoot/inventory.md` after updates, and run the same on the
other machine to compare.

Run `./install.sh` to apply every topic, or a topic's own `install.sh` for just that topic.

| Topic | What it covers |
|---|---|
| [`cec/`](cec/) | HDMI-CEC: console-style power sync with the TV and receiver, Xbox button switches input |
| [`controller/`](controller/) | Xbox controller dropping after resume/reboot: hub removed, upstream xone build until Bazzite ships the fixes |

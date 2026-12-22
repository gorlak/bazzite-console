# Inventory: scootscoot

Generated 2026-12-22T15:41:13-05:00 by `tools/inventory`.

## System

- **Image:** bazzite-deck:stable 45.20261221
- **Kernel:** 7.3.9-ogc1.1.fc45.x86_64
- **Board:** ASUSTeK COMPUTER INC. ROG STRIX X570-I GAMING
- **BIOS:** American Megatrends Inc. 4021 (08/09/2021)
- **CPU:** AMD Ryzen 7 5800X3D 8-Core Processor
- **GPU:** VGA compatible controller [0300]: Advanced Micro Devices, Inc. [AMD/ATI] Navi 48 [Radeon RX 9070/9070 XT/9070 GRE] [1002:7550] (rev c3)

## Packages

- kmod-xone-1000.0.0.git.1442.85e53359-2.fc45.x86_64
- xone-kmod-common-1000.0.0.git.1442.85e53359-2.fc45.noarch
- libcec-8.1.7-1.fc45.x86_64
- linux-cec-0.2.1-1.20260807git2b7a801.fc46.x86_64
- inputplumber-0.86.1-1.fc45.x86_64
- steam-1.0.0.87-5.fc45.x86_64
- gamescope: terra-gamescope-3.17.2^1-1.fc45.x86_64

## USB devices

Path, ID, product, device revision (bcdDevice), speed (Mb/s), driver.

| Path | ID | Product | Rev | Speed | Driver |
|---|---|---|---|---|---|
| 3-3 | 050d:0021 | Belkin International,Inc USB2.0 Hub | 47a4 | 480 | hub |
| 3-3.2 | 050d:002f | Belkin International,Inc USB 2.0 BILLBOARD | 0143 | 12 | - |
| 3-5 | 0b05:18f3 | AsusTek Computer Inc. AURA LED Controller | 0100 | 12 | usbhid |
| 3-6 | 8087:0029 |   | 0001 | 12 | btusb |
| 4-3 | 050d:0020 | Belkin International,Inc USB3.1 Hub | 47a4 | 5000 | hub |
| 4-3.1 | 0bda:8157 | CMI USB 10/100/1G/2.5G/5G LAN | 30f0 | 10000 | r8152 |
| 5-1 | 046d:c548 | Logitech USB Receiver | 0500 | 12 | usbhid |
| 5-2 | 045e:02e6 | Microsoft Inc. XBOX ACC | 0100 | 480 | xone-dongle |
| 5-4 | 2548:1002 | Pulse-Eight CEC Adapter | 1000 | 12 | cdc_acm,usbhid |

```
/:  Bus 001.Port 001: Dev 001, Class=root_hub, Driver=xhci_hcd/6p, 480M
/:  Bus 002.Port 001: Dev 001, Class=root_hub, Driver=xhci_hcd/4p, 10000M
/:  Bus 003.Port 001: Dev 001, Class=root_hub, Driver=xhci_hcd/6p, 480M
    |__ Port 003: Dev 002, If 0, Class=Hub, Driver=hub/2p, 480M
        |__ Port 002: Dev 005, If 0, Class=Billboard, Driver=[none], 12M
    |__ Port 005: Dev 003, If 0, Class=Vendor Specific Class, Driver=[none], 12M
    |__ Port 005: Dev 003, If 2, Class=Human Interface Device, Driver=usbhid, 12M
    |__ Port 006: Dev 004, If 0, Class=Wireless, Driver=btusb, 12M
    |__ Port 006: Dev 004, If 1, Class=Wireless, Driver=btusb, 12M
/:  Bus 004.Port 001: Dev 001, Class=root_hub, Driver=xhci_hcd/4p, 10000M
    |__ Port 003: Dev 002, If 0, Class=Hub, Driver=hub/2p, 5000M
        |__ Port 001: Dev 003, If 0, Class=Vendor Specific Class, Driver=r8152, 10000M
/:  Bus 005.Port 001: Dev 001, Class=root_hub, Driver=xhci_hcd/4p, 480M
    |__ Port 001: Dev 002, If 0, Class=Human Interface Device, Driver=usbhid, 12M
    |__ Port 001: Dev 002, If 1, Class=Human Interface Device, Driver=usbhid, 12M
    |__ Port 001: Dev 002, If 2, Class=Human Interface Device, Driver=usbhid, 12M
    |__ Port 002: Dev 003, If 0, Class=Vendor Specific Class, Driver=xone-dongle, 480M
    |__ Port 004: Dev 004, If 0, Class=Communications, Driver=cdc_acm, 12M
    |__ Port 004: Dev 004, If 1, Class=CDC Data, Driver=cdc_acm, 12M
    |__ Port 004: Dev 004, If 2, Class=Human Interface Device, Driver=usbhid, 12M
/:  Bus 006.Port 001: Dev 001, Class=root_hub, Driver=xhci_hcd/4p, 10000M
```

## Xbox Wireless Adapter (xone)

- **Adapter:** 045e:02e6 at 5-2, rev 0100, 480 Mb/s
- **Behind a hub:** no
- **USB power/control:** auto (wakeup enabled)
- **Firmware file:** xone_dongle_02e6.bin.xz sha256 7a83467e885b4fc5…
- **Firmware file:** xow_dongle_045e_02e6.bin sha256 080ce4091e53a4ef…
- **Firmware file:** xow_dongle_045e_02e6.bin.xz sha256 7a83467e885b4fc5…
- **xone_dongle module (stock file):** srcversion 228407C6EB982C5BA099BF0
- **xone_dongle module (loaded):** srcversion 30C16B3EB5ED523F5466CB0: upstream build, commit 688ed99028a8 (xone-override)

`/usr/lib/modprobe.d/xone.conf`:

```
blacklist mt76x2u
```

## Pulse-Eight CEC adapter

- **Adapter:** 2548:1002 CEC Adapter at 5-4, rev 1000

From the kernel log this boot:

```
Firmware version 000c
Firmware build date 2020-04-28T14:20:49
```

Stored settings (autonomous mode, auto power on): only shown above if the driver's
dynamic debug was on; otherwise check with `tools/pulse8-config` (port must be free).

## CEC

```
Driver Info:
Driver Name                : pulse8-cec
Adapter Name               : serio10
Driver version             : 7.3.9
Physical Address           : 1.5.0.0
CEC Version                : 2.0
OSD Name                   : 'scootscoot'
Logical Address          : 1 (Recording Device 1)
```

Bus topology:

```
	System Information for device 0 (TV) from device 1 (Recording Device 1):
		CEC Version                : 1.4
		Physical Address           : 0.0.0.0
		Primary Device Type        : TV
		Vendor ID                  : 0x00e091 (LG)
		OSD Name                   : Tx, OK, Rx, OK, Feature Abort
		Menu Language              : eng
		Power Status               : On
	System Information for device 4 (Playback Device 1) from device 1 (Recording Device 1):
		CEC Version                : 1.4
		Physical Address           : 1.3.0.0
		Primary Device Type        : Playback
		Vendor ID                  : 0x080046 (Sony)
		OSD Name                   : 'UBP-X1100ES'
		Power Status               : Standby
	System Information for device 5 (Audio System) from device 1 (Recording Device 1):
		CEC Version                : 1.4
		Physical Address           : 1.0.0.0
		Primary Device Type        : Audio System
		Vendor ID                  : 0x000678 (Marantz)
		OSD Name                   : 'CINEMA 60'
		Power Status               : On
	System Information for device 8 (Playback Device 2) from device 1 (Recording Device 1):
		CEC Version                : 2.0
		Physical Address           : 1.4.1.0
		Primary Device Type        : Playback
		Vendor ID                  : 0x0010fa, 4346
		OSD Name                   : 'Apple TV'
		Power Status               : Standby
		Features                   :
		    CEC Version            : 2.0
		    All Device Types       : Playback
		    RC Source Profile      :
			Source Has Device Root Menu
			Source Has Media Top Menu
		    Device Features        :
			Supports Deck Control
	System Information for device 11 (Playback Device 3) from device 1 (Recording Device 1):
		CEC Version                : Tx, OK, Rx, Timeout
		Physical Address           : 1.2.0.0
		Primary Device Type        : Playback
		Vendor ID                  : 0xffffff, 16777215
		OSD Name                   : 'Dune'
		Power Status               : Standby
	Topology:
	    0.0.0.0: TV
	        1.0.0.0: Audio System
	            1.2.0.0: Playback Device 3
	            1.3.0.0: Playback Device 1
	                1.4.1.0: Playback Device 2
	    1.5.0.0: Recording Device 1
```

cecd effective config:

```
LogicalAddress = 1
WakeTv = false
SuspendTv = false
AllowStandby = false
Uinput = true
```

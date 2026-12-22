# Desired behavior

What every machine in this repo should do, independent of its TV, receiver or
adapter. The `pc/` component READMEs say *how* it's achieved; each host's README says
which rows it has verified. When adding a host, walk through every row below on the
real hardware.

The model is a game console: the PC owns the TV and receiver while it's in use, and
leaves them alone otherwise.

## States

- **PC:** `off`, `on`, `asleep` (suspend). `reboot` is a passage through `off` that
  should look like nothing happened.
- **AV** (TV and receiver together): `standby`, `on, showing PC`, `on, showing
  another source` (Apple TV, disc player, ...).

```mermaid
stateDiagram-v2
    direction LR
    [*] --> Off
    Off --> On: power button / boot<br/>AV → on, showing PC
    On --> Asleep: Steam → Sleep / idle<br/>AV → standby (unless showing another source)
    Asleep --> On: resume (controller, button)<br/>AV → on, showing PC
    On --> Off: Steam → Shut down<br/>AV → standby (unless showing another source)
    On --> On: reboot<br/>AV untouched
    On --> On: Xbox button / controller turned on<br/>AV → on, showing PC
```

## Transitions

PC events:

| # | Event | AV before | AV after | Notes |
|---|---|---|---|---|
| P1 | Cold boot | any | on, showing PC | Picture and sound by the time Steam is up (receiver boot can take ~15 s). Boot must not wait on CEC. |
| P2 | Resume from sleep | any | on, showing PC | Same as P1. |
| P3 | Sleep | on, showing PC (or off) | standby | Both TV and receiver, sent *before* the PC sleeps (the adapter goes away with it). Sleep may take a few extra seconds for this. |
| P3a | Sleep (idle timer) | on, showing another source | unchanged | You're watching something else; the PC just goes to sleep. |
| P4 | Shut down | on, showing PC (or off) | standby | Same as P3, and they **stay** off: nothing wakes them later. |
| P4a | Shut down | on, showing another source | unchanged | Same as P3a. |
| P5 | Reboot | on | unchanged | Don't blink the TV off and on. |

Controller events (like an Apple TV remote):

| # | Event | AV before | AV after | Notes |
|---|---|---|---|---|
| C1 | Xbox button, or controller turned on | standby | on, showing PC | Full wake, same as P1. Works even when the TV and receiver are off. |
| C2 | Xbox button | on, other source | on, showing PC | Switch input only, no wake sequence. |
| C3 | Xbox button | on, showing PC | unchanged | No audio dropout or blank screen mid-game. Steam still gets the button (Guide menu). |
| C4 | Repeated presses | | | At most one switch every few seconds. |

Events from other devices:

| # | Event | PC after | AV after | Notes |
|---|---|---|---|---|
| X1 | Someone picks another source (Apple TV remote, TV input menu) | on | showing that source | The PC doesn't grab the input back on its own. Only C1/C2 or a wake do. (The PC may re-announce itself for ~30 s right after P1/P2 while the receiver boots.) |
| X2 | TV turned off with its remote, or another device sends Standby | on | standby | The PC keeps running. Current choice: CEC never sleeps the PC. |
| X3 | TV turned on, PC off or asleep | unchanged | as the TV decides | The PC can't wake from CEC; use the controller. |
| X4 | Nothing happens, PC off or asleep | unchanged | standby | Idle means idle: no device (including the CEC adapter itself) wakes the TV. |

## Controller

| # | Event | Expected |
|---|---|---|
| K1 | Resume from sleep | Controller reconnects within a few seconds of pressing its button, and stays connected. Never needs the dongle replugged or the controller re-paired. |
| K2 | Controller turned on while the PC is on | Connects, and C1 applies. |

## Bringing up a new host

Claude Code can do most of this: see "Setting up a new host" in `CLAUDE.md`.

1. Copy `hosts/scootscoot/` to `hosts/<hostname>/`, then
   `tools/inventory > hosts/<hostname>/inventory.md`.
2. CEC adapter: make sure nothing in its stored settings lets it act on its own (X4).
   For a Pulse-Eight, the installer does this (`tools/pulse8-config --disable`).
3. Fill in `hosts/<hostname>/host.conf`: the PC's physical address, and a logical
   address the TV and receiver actually accept (scootscoot: Playback was full, so
   Record).
4. Find what each box needs to wake and to pick the PC's input, and note it in its
   `av/<brand>-<device>.md`. It differs by brand: the Marantz only wakes on a System
   Audio Mode Request; the LG needed a firmware update before it obeyed Standby.
5. Run `./install.sh`, then walk every row above and record the result in the host's
   README.

# PXN-2113 Pro DCS Bridge

**Version 1.0 Experimental RC**

[English](README.md) | [Português Brasileiro](README-PT-BR.md)

An unofficial telemetry-based vibration bridge for the PXN-2113 Pro in DCS World. It enables the joystick's built-in vibration motor and synchronizes it with events from the player's own aircraft.

> [!WARNING]
> This is experimental community software. It is not affiliated with PXN or Eagle Dynamics and may present failures or incompatibilities after updates to DCS, Windows or the PXN application.

## Features

- Graduated positive-G vibration from 4 G to 9 G.
- Runway surface feedback during taxi, takeoff and landing.
- Short pulses for touchdown and aircraft impacts.
- Cannon vibration confirmed through actual ammunition consumption.
- Configurable Master Volume from 0% to 100%.
- Automatic stop when leaving the mission or losing telemetry.
- Multiplayer support when the server enables `Allow Player Export`.
- Safe installer and uninstaller that preserve other `Export.lua` integrations.

Effect priority:

```text
cannon > impact/runway > positive G > silence
```

This project controls vibration motors only. It does not provide or replace true force feedback.

## Requirements

- Windows 10 or Windows 11.
- DCS World.
- PXN-2113 Pro (`VID 11FF / PID 0837`).
- Official PXNJoystick application/driver installed.

## Important: disable the DLL that causes the DCS crash

Close DCS and navigate to:

```text
C:\Program Files\PXNJoystick
```

Enable file name extensions in Windows Explorer and rename:

```text
EZFRD64.dll
```

to:

```text
EZFRD64.dll.bak
```

Do not delete the file and **do not rename `EZFRD.dll`**, which is the separate 32-bit DLL used by the official PXN application. Make sure the final name is not `EZFRD64.dll.bak.dll`.

If a PXN application update recreates `EZFRD64.dll`, repeat this procedure before opening DCS with the Bridge installed.

## Installation

1. Download and extract the latest ZIP from [Releases](../../releases).
2. Close DCS.
3. Run `INSTALAR.bat`.
4. If prompted, select the `Saved Games\DCS...` folder you actually use.
5. Run `CONFIGURAR.bat` and choose a Master Volume from 0 to 100.
6. Run `INICIAR-PONTE.bat`.
7. Open DCS and enter a mission.

The installer backs up an existing `Export.lua`, removes the legacy v9 hook when present and adds a protected block without deleting Tacview, SRS, DCS-BIOS or other integrations.

The telemetry module must be installed while DCS is closed. Once installed, `INICIAR-PONTE.bat` may be started before DCS, from the main menu or during a mission.

## Vibration configuration

Use only `CONFIGURAR.bat` to change vibration strength. Restart the Bridge after changing the value.

> [!CAUTION]
> Do not change vibration in the official PXN application while the Bridge is running. Both applications may send commands to the motor at the same time and produce unpredictable vibration.

If vibration becomes continuous or behaves unexpectedly, leave the mission and press `Ctrl+C` in the Bridge window. Reconnect the joystick if the motor does not stop.

## Multiplayer

The Bridge works fully in single-player. Multiplayer operation depends on the server:

- `Allow Player Export` enabled: the Bridge should work normally.
- Ownship telemetry disabled: packets may arrive, but vibration effects will be unavailable.
- Client export scripts prohibited: the server may prevent spawning or fail its integrity policy.

When useful telemetry is unavailable, the Bridge reports:

```text
TELEMETRIA INDISPONIVEL OU BLOQUEADA PELO SERVIDOR.
```

The Bridge respects server restrictions and does not attempt to bypass them. Check the server rules before using external tools in competitive events.

## Uninstallation

1. Close DCS and the Bridge.
2. Run `DESINSTALAR.bat`.
3. Select the same DCS Saved Games folder used during installation.

The uninstaller creates a backup, removes only the marked PXN block from `Export.lua` and deletes `Scripts\PXN-DCS`. Other integrations are preserved.

To restore the original PXN integration, close DCS and manually rename `EZFRD64.dll.bak` back to `EZFRD64.dll`.

## Tested aircraft

- MiG-29A
- Su-27
- A-10A

Additional aircraft may work when DCS provides the required ownship telemetry.

## Known limitations

- No true force feedback or physical axis resistance.
- No stall effect because the tested DCS stall flag was unreliable.
- Multiplayer depends on server export permissions.
- Only the PXN-2113 Pro is officially supported in this release.

## Support the project

Support is optional and may help with future versions, additional aircraft testing, a graphical interface and a simpler executable.

**Support link via PIX: 178cbc31-9630-4757-8bec-66cb4378b40e**

Bug reports, aircraft tests and community feedback are also valuable.

## License and author

Copyright © 2026 **Matheus Souza Pinheiro**.

Released under the [MIT License](LICENSE.txt).


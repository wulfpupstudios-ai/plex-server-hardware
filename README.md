# Plex Server Hardware

Hardware, storage, and maintenance documentation for a Plex Media Server on a mini PC. The server's live inventory is generated locally so the public repository can be shared without publishing machine-specific records.

## Inventory the server

On a Windows Plex host, run the following from the repository root in PowerShell:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Export-PlexInventory.ps1
```

The script writes `out/inventory.local.json`. It reads the Windows OS, system model, CPU, memory, display adapters, physical disks, mounted drive letters, and the Plex version and claim status. It uses the local Plex identity endpoint and needs no Plex token. The [inventory template](config/inventory.template.json) shows the format.

From another computer, use Plex-only mode to verify the server over the LAN. Replace `plex-host` with the server's LAN hostname or address.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Export-PlexInventory.ps1 -PlexOnly -PlexUri 'http://plex-host:32400'
```

Plex-only mode leaves OS, hardware, and storage uncollected. The [storage and restart checklist](docs/storage-and-restart.md) explains what to record before hardware work and what to verify afterward.

The project structure was inspired by [KyleGowen/plex-server-hardware](https://github.com/KyleGowen/plex-server-hardware).

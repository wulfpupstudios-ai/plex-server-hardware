# Storage and restart checklist

## Before working on storage

1. Export the current inventory on the Plex host.
2. In Plex, record each library's folder paths in a local note. Include network shares or externally mounted storage if the server uses them.
3. Record the backup location for Plex's application data and confirm that the latest backup can be read.
4. Identify each drive by its role and capacity before moving it. If Windows offers to initialize or format a drive you expect to contain media, stop and identify the drive first.

## After a restart or storage change

1. Confirm that the expected volumes and shares are mounted at the paths Plex uses and that the server account can read them.
2. Export a new inventory and check Plex reachability. Open Plex, confirm that each expected library is present, and play a known item from each storage location.
3. Resolve missing or renamed paths before running a library scan or emptying Plex trash.
4. Record any changed drive mappings or backup paths in local notes.

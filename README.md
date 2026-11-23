# VL53L9 Raspberry Pi CM5 Bring-Up Records

## Canonical machine identities

| Project role | Canonical hostname | Hardware class |
| --- | --- | --- |
| Primary development and hardware bring-up | `TWC-RPiCM5-KC01` | Raspberry Pi Compute Module 5 |
| Backup development and bounded capture | `TWC-RPi5-KC01` | Raspberry Pi 5 Model B |

`TWC-PRi5-KC01` is an invalid typo.

The primary CM5 was renamed from the conflicting `TWC-RPi5-KC01` hostname on
2026-11-23. The backup Pi 5 retains `TWC-RPi5-KC01`.

New bring-up records must include hostname, project role, hardware model, boot
ID, kernel version, repository commit, and UTC timestamp. Do not commit
`/etc/machine-id`.


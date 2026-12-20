# BrickFrontier
Godot 4.3+ strict typed GDScript. Forward+ default, Mobile fallback. Work inside the repository.
Iris Xe / i5 12th gen / 16 GB target 1080p60, <500 draws, <3 GB at 16 chunks.
Stud 1, plate .4, COURSE 1.2, Grid.UNIT (1,.4,1), CHUNK 12 PAGE 48 GROUND 11 datum 13.2.
CITY (60,-840,1800,1680) EDGE 120 GRID (0,0,15,14) CAPE (-48,-48,108,96) NOVA (-5,13.38,4.2) ORBIT 800.
Keep frontier.sav + frontier.bak, schema_version 2, Archive.FORMAT 1. F5 save F9 load F7 shuttle H weather F10 reserved.
Lead owns contracts, docs, CI, globals, tools and tests. A owns terrain, roads and transit. B owns kit, materials, organic and caches.
C1 owns downtown/midtown data. C2 owns other hero data and recipes. D owns collapse, city editing and debris. E integrates src gameplay.
Minimal hunks only. Never reprint unchanged files. Preserve other workers' changes.
Parallel workers NEVER run tests/run.gd or foundry_audit.gd; only Lead runs full verification once with failure-only output.
Workers may run one filtered parse check. Report paths, API changes, status and blockers in ten lines or less.
Do not compile Windows binaries locally. The cloud pipeline (.github/workflows/build_windows_exe.yml)
automatically builds and uploads BrickFrontier.exe on push.

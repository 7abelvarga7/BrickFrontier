---
name: godot-verify
description: Use for BrickFrontier godot verify.
---
Worker parse once with godot --headless --path . --check-only -s <file> 2>&1 | grep -E "ERROR|SCRIPT ERROR|Parse Error|FAIL" | head -20. Lead runs godot --headless --path . --quit then -s tests/run.gd then -s tools/foundry_audit.gd -- brick_city once. Check exit status before filtering.

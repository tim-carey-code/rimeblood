# M0 raw results

| File | What |
|---|---|
| [gpu_owner_2026-11-28.txt](gpu_owner_2026-11-28.txt) | **The owner's GPU bench run**, as he pasted it: 2026-11-28 14:04:44 on his desktop, NVIDIA GeForce RTX 2070 (Vulkan API 1.4.357), Intel Core Ultra 7 270K Plus, Arch Linux, Godot 4.7.2, Forward+, 1920x1080, V-Sync off, 8 s per config. Run from `m0/engine-spike` at commit 0b6eb1d (before the review fixes). Confirmed as the owner's run by the coordinator. |
| [gpu_owner_2026-11-28.json](gpu_owner_2026-11-28.json) | The same run's JSON (`user://bench_gpu.json`, written by that run; its table matches the pasted text except trailing spaces). That commit's summary had no display server, driver version or refresh rate; later runs record them. |
| [cpu_run1.jsonl](cpu_run1.jsonl), [cpu_run2.jsonl](cpu_run2.jsonl) | Two full CPU bench suites (24 runs each) at 0b6eb1d, headless, this machine |
| [cpu_extra.jsonl](cpu_extra.jsonl) | CPU comparisons at 150 enemies: unmerged meshes, the 7-bone Kenney rig |
| [cpu_after_review.jsonl](cpu_after_review.jsonl) | CPU check after the review fixes: 150 enemies, presets a, b and c, two runs each, interleaved with the next file |
| [cpu_before_review_same_load.jsonl](cpu_before_review_same_load.jsonl) | The same runs at 0b6eb1d (before the fixes) under the same machine load, for the A/B |

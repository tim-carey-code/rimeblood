# Playtests

Each milestone ends with something for the owner to run. Newest first.

## M0: what to run

M0 is a technical test, not a game: one grey arena, placeholder skeletons, one burst. It answers whether
Godot can hold a dense fight on your machine. Results so far: [M0_RESULTS.md](M0_RESULTS.md).

Branch: `m0/engine-spike` (check it out first: `git -C ~/Projects/rimeblood fetch && git -C ~/Projects/rimeblood checkout m0/engine-spike`).

1. **Walk around.** Open `~/Projects/rimeblood` in Godot 4.7.2 and press **F5**. 150 skeletons chase you
   (crowd mode b, the default).
   - Move: left stick or WASD, or click / hold the left mouse button on the ground.
   - Face: right stick, or the mouse.
   - Blood burst: A, right trigger, right mouse button, Q or Space (hold to keep casting).
   - **F2** (or Back) cycles the crowd mode (a, a_tree, b, c, c_only, off); **F3** hides the counter.
   - Tell us: does the camera angle feel right, does click-to-move feel right, and do you see any
     difference between near skeletons and far ones in mode c?
2. **Run the GPU bench once and paste the summary back.** *Done 2026-11-28 14:04 (RTX 2070: 150 enemies about
   280 fps, 1% low 164 to 177; kept in `docs/m0/gpu_owner_2026-11-28.txt`).* To run it again (for example after
   M2's look test), in a terminal:
   ```
   cd ~/Projects/rimeblood && tools/bench/run_gpu_bench.sh
   ```
   It imports assets first, then one window opens (no sound) and runs by itself for about 2 minutes; don't touch it. When it closes, copy
   everything between `===== copy from here =====` and `===== to here =====` into the chat.
   Optional stretch goal: `tools/bench/run_gpu_bench.sh --1440` runs it at 2560x1440.

# Arkavidia Beta — Gameplay, Rupiah Economy & Choices Build

Isolated gameplay prototype cloned in `c:\Users\nxhec\OneDrive\Documents\Arkavidia_beta` (`config/name="arkavidia_beta"`), leaving the original `arkavidia` folder untouched.

## What's New in Beta

### 1. Dompet Raka (`Rp`) & HUD
- Tracked globally in `GameState.money` (`Rp 35.000` starting cash, real salaries/rewards in Stage 1, 2, 3, and 5) and displayed in `QuestHUD` (`MoneyLabel` + active `BuffLabel` + `+Rp`/`-Rp` toasts).
- Purchased consumables (`kopi_instan`, `koin_pancing`, `perban_tangan`, `kopi_traktiran`), story items (`payung_lipat`, `hadiah_laura`), room upgrades, bonds (`laura_bond`, `coworker_bond`), and `ibu_kos_paid_early` / Stage 4 flags persist across chapter transitions (`reset_run_state(false)`).

### 2. New Minigames (Replacing the Repeated Timing Bar + Adding Side-Jobs)
1. **Sortir Berkas / Inbox Chaos** (`ui/minigames/office_sort_minigame.gd`):
   - Replaces player desk timing bars across Stage 3 & Stage 5, plus optional **Shift Lembur Kantor** from `PintuKantor`.
   - Sort incoming documents into `[A] ARSIP`, `[S] TOLAK / SPAM`, or `[D] KIRIM BOS` to build combos & earn `Rp`. Task cards and bin buttons share matching background colors (plus next-card color swatch) for instant visual sorting; `[Q]` Hyper-Focus slows timers.
2. **Kasir Shift Malam & Minimarket Shop** (`ui/shop/minimarket_overlay.gd`):
   - `PintuMinimarket` opens a full shop (`bg_stage2_minimarket.png` storefront banner), Kos upgrades tab, and the 40-second **Kasir Shift Malam** change-making minigame (`[1]`–`[6]` bills, `[Backspace]` reset, `[Space]` submit).
   - Required mission items (`Paket Makan Malam — Rp 15.000`) appear highlighted directly inside the normal `Belanja Item` list instead of a separate header button, and Raka stops any purchase that would dip below his active mission budget with a save-up dialogue.
3. **Shift Barista (`CafeBaristaMinigame`) & Rhythm Coffee Carry QTE** (`ui/minigames/cafe_barista_minigame.gd`, `levels/stage_4/stage4_cafe_scene.gd`):
   - Side-job behind `PintuKafe` during Stage 4-2 free-time / `beta_free_roam` assembling coffee & toast orders (`[1]`/`[2]`/`[3]` + `[Space]`).
   - In Stage 4-3 Café Date, Laura and Raka sit at the **left table** (`x = 186 / 292`) for a longer carry walk from `CafeRegister` (`x = 536`). Raka walks slowly carrying the coffee tray while rhythm skillchecks trigger every `1.0–1.5s` (`W`, `A`, `S`, `D`, `E`, `Q`, `R`, `SPACE` — click the shown button or press the key). Zero missed skillchecks awards `+Rp 20.000` & `+1 Bond`.
4. **Patroli Taman — Cari Copet** (`levels/stage_1/park_scene.gd`):
   - `PatrolBoard` starts a 25-second chase spotting and catching a suspect sneaking behind the Y-sorted park benches (`y = 266 < 277`) for `+Rp 35.000`.

### 3. Meaningful Spending & Non-Linear Choices
- **Minimarket Items (`core/economy/shop_catalog.gd`):**
  - `Kopi Instan (Rp 15.000)`: Drink to get `-35%` Dash/Hyper-Focus cooldown & `+20%` calmer minigames.
  - `Koin Pancingan (Rp 20.000)`: Press `[C]` in Stage 2 Alley to distract nearby thugs into `SEARCH` (`?`) for stealth paths.
  - `Perban & Sarung (Rp 30.000)`: Grants `2 HP` + hurt i-frames in Stage 2 Alley combat.
  - `Kopi Traktiran (Rp 30.000)`: Share with Dimas & Rina in Stage 3 (L3/L5) or Stage 5 Calm to cut workload, earn `+2 Bond`, and unlock a Boss bonus.
  - `Payung & Baju Ganti (Rp 45.000)`: After the Stage 4 Cycle 3 puddle stumble, choose to skip the rewind and arrive clean at the café!
  - `Gantungan Kupu-Kupu (Rp 55.000)`: Special gift choice for Laura in Stage 4 Café (`+2 Bond`).
- **Kos Upgrades & Early Rent (`node_2d.gd`):**
  - `Lampu Belajar (Rp 45.000)`, `Jam Weker Retro (Rp 40.000)`, `Cermin & Pomade (Rp 35.000)` visibly appear in Raka's bedroom and give passive gameplay buffs.
  - `CatatanKos` lets Raka pay rent early (`Rp 100.000`) for a gift `Kopi Instan` and epilogue recognition.
- **Stage 5 Dynamic Epilogue:** Displays custom ending titles, stats (`Rp`, bonds, shifts, upgrades), and journey badges (`Sewa Kos Lunas`, `Rapi Tanpa Rewind`, `Hadiah Spesial Laura`, `Barista Andal`, `Rekan Kompak`, `Kamar Kos Nyaman`, `Pekerja Keras`).

### 4. Quick Testing via `[P]` DevTools
Press `[P]` anytime to jump directly to the new Beta presets or grant `+Rp 100k`:
- `BETA - Street Hub (Shop/Kasir/Barista)`
- `BETA - Park Patrol (Cari Copet)`
- `BETA - Alley (Koin Stealth + Perban)`
- `BETA - Cafe Date (Gift + Cash)`
- `BETA - Stage 1-6 Minimarket Reserve (Rp 30k)`

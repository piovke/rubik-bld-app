# BLD Trainer (Old Pochmann + Speffz)

Android/Flutter trainer for blindfolded 3x3x3 Rubik's Cube solving using the **Old Pochmann** method with **Speffz** lettering.

- **Orientation:** White on top (`U`), Green in front (`F`)
- **Edge buffer:** `UR` (`B`/`M`) → target `UL` (`D`)
- **Corner buffer:** `LBU` (`E`/`A`/`R`) → target `DFR` (`V`)
- **Parity:** `Ra`-perm when both edge and corner memo counts are odd
- **Language:** English (default) & Polish toggle in Settings
- **Storage:** 100% offline local JSON

## Modules

1. **Speffz Reflex** — rotatable 3D piece (`Colors → Letter`), `Cube → Letter`, and `Letter → Cube` with adaptive weighting (default), all stickers, or `B & D` faces.
2. **Setup Trainer** — practice allowed setup moves (`L`/`Lw`/`Dw`/`D` for edges, `D`/`F`/`R` for corners) with live 3D preview and validation.
3. **Cycle Tracing** — full 3D cube tracing with finger markers (including tappable buffer pieces marked with an amber ring), `11/7` non-buffer budget counter, scramble display, cycle-break priority by shortest setup, and detailed DNF diagnosis.
4. **Letter Pairs & Memory** — A–X dictionary (`SA–SX` drill groups) and Flash Recall with `0 / 15 / 30 s` delay.
5. **Mental BLD** — full blindfolded memo and recall simulation with timer and residual cube inspection.
6. **Cheatsheet** — interactive Speffz map, the 3 Old Pochmann algorithms (`T-perm`, modified `Y-perm`, `Ra-perm`), budget rules, and full setup tables.

## Settings

Accessible from the gear icon next to the light/dark theme toggle on the home screen:
- Switch language (`English` / `Polski`)
- Clear solve & drill statistics
- Clear letter-pair words

## Development

```bash
flutter test
flutter build apk --release --target-platform android-arm64
```

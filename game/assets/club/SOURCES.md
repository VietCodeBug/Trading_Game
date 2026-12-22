# Second Chance · Playable pieces

The ten illustrated symbols, Miu the calico sailor, paw stamps, night-market backdrop, enamel shader and moving props are original project artwork. The fruit and animal decals are shared by the controls and the meshes.

The animated face and reactions live in `game/ui/club_mascot.gd`. They read the table phase and score, take no input and never draw random values. Keep the expression anchors in sync with the 160 × 140 viewBox of `miu.svg`.

Rebuild `pieces.glb` with Blender 4.3 from the repository root.

```sh
blender -b -t 2 --python-exit-code 1 -P art_source/club_games.py
godot --headless --import
```

The kit contains separate parts in local coordinates. The active table assembles them in `game/ui/club_stage.gd`. The roulette track begins at green zero and proceeds clockwise in the order of `Game.TRACK`. Each drum repeats the four icons twice. The interior and exterior building remain in `../harbor/second_chance.glb`.

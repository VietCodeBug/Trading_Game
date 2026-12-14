# Marina • Second Chance

Standalone art and motion prototype for the High or Low table. Open `index.html` in a modern browser. Select **Reaction Studio**, then **Palm wave**. Arrow keys step between takes. The gallery uses mock results and pauses the live game.

## Hand work

- `Arms/hand_profile.png` contains the tabletop rest, lifted fingers and pointing shapes.
- `Arms/hand_turn.png` contains the open palm, knuckles and contact poses.
- `Arms/hand_sweep.png` provides three views of a wrist turn for the wave.
- In `marina.js`, `cels` records the source rectangles and pivots. `gesture` drives the elbow, wrist path and hand selection. `drawFreeHand` draws the sleeve, forearm and cuff in torso space. Change the resting pose in `relaxed`.
- Original layered artwork and Banana sheets supplied with the project. Additional hand cels are AI-generated reference art. Original sheets still handle the cup sequence in Hybrid mode. Explode and Pivots show the original source layers.

## Maintenance

The app uses no third-party runtime. For local HTTP testing, run `python -m http.server 8000` from this directory. The two JSON manifests are used over HTTP. After changing either manifest, refresh the offline mirror with `node sync-offline.cjs`. Source-only sheet metadata refers to the original art archive. Only assets required by the running preview are included here.

This branch stages the art separately from the game build. No engine integration or campaign changes.

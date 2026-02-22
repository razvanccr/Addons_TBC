CastBar_TBC

A small demo addon that implements a Dragonflight-like cast bar adapted for TBC.

Installation:
- The `CastBar_TBC` folder should be placed in your `Interface\AddOns` directory (already created in this workspace).
- In-game run `/reload` to load the addon.

Usage:
- `/cbt test` - start a demo cast bar to preview the look.
- `/cbt show` - show the cast bar frame (empty until a real cast occurs).
- `/cbt hide` - hide the cast bar frame.

Behavior:
- The bar listens for player casting and channel events and updates accordingly.
- It shows an icon, cast name, remaining time, spark, and a shield icon for uninterruptible casts.

Next steps you may want:
- Add saved variables for position/scale and a draggable mover.
- Match exact Dragonflight visuals (fonts, textures, latency bar).
- Add configuration options accessible from an options panel.

Gradient Textures for NamePlates TBC
====================================

These PNG textures are used to create subtle gradient effects on the nameplates,
giving them a more polished, retail-like appearance.

Current textures:
- fade-bottom.png: Gradient that fades from darker at top to lighter at bottom
- fade-top.png: Gradient that fades from lighter at top to darker at bottom
- fade-left.png: Horizontal gradient from left to right

The gradient overlay is applied with blend mode "BLEND" and reduced alpha
for a subtle effect that adds depth without overwhelming the solid color base.

To modify the gradient intensity, adjust the SetVertexColor alpha value
in Blizzard_NamePlates.lua (search for "gradient overlay").

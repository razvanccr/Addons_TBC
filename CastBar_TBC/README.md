# CastBar TBC (DragonflightUI Style)

A completely standalone castbar addon featuring the beautiful DragonflightUI design for WoW Classic.

## Features

✨ **Beautiful Design** - Uses DragonflightUI's modern castbar styling
⚡ **Completely Standalone** - No dependencies on DragonflightUI addon
🎯 **Player Castbar** - Shows your casting and channeling spells
🎯 **Target Castbar** - Shows your target's casting and channeling spells
📊 **Channel Ticks** - Displays ticks for channeled spells (Mind Flay, Drain Life, Blizzard, etc.)
🛡️ **Interruptible Indicator** - Shield icon when spells cannot be interrupted
🎨 **Desaturation Effect** - Castbar desaturates for non-interruptible spells
🖼️ **Spell Icons** - Shows the spell icon (enabled on target castbar by default)
⏱️ **Cast Time Display** - Shows remaining/total cast time
🎮 **Multiple States** - Different textures for casting, channeling, crafting, and interrupted states

## Installation

1. Copy the `CastBar_TBC` folder to your `Interface\AddOns` directory
2. Restart WoW or type `/reload` in-game
3. The castbars will appear automatically when you cast spells

## Included Textures

All necessary DragonflightUI textures are included in the `Textures` folder:
- Castbar backgrounds and borders
- Spark effect
- Shield icon
- Icon masks and borders
- State-specific textures (standard, channeling, crafting, interrupted)

## Channel Tick Support

The addon automatically displays ticks for the following channeled spells:

**Warlock:**
- Rain of Fire (4 ticks)
- Drain Mana (5 ticks)
- Drain Life (5 ticks)
- Drain Soul (5 ticks)
- Health Funnel (10 ticks)
- Hellfire (15 ticks)

**Priest:**
- Mind Flay (3 ticks)
- Penance [SoD] (2 ticks)
- Mind Sear [SoD] (2 ticks)

**Hunter:**
- Volley (6 ticks)

**Druid:**
- Tranquility (4 ticks)
- Hurricane (10 ticks)

**Mage:**
- Arcane Missiles (3-5 ticks depending on rank)
- Blizzard (8 ticks)
- Regeneration [SoD] (3 ticks)
- Mass Regeneration [SoD] (3 ticks)

## Customization

The castbars can be customized by editing the XML file:

### Player Castbar (`CastBarTBC_Player`)
- **Default Position:** Center-bottom of screen (x=0, y=245)
- **Default Size:** 256x16
- **Icon:** Hidden by default

### Target Castbar (`CastBarTBC_Target`)
- **Default Position:** Below target frame (x=5, y=-20)
- **Default Size:** 150x10
- **Icon:** Shown by default

To customize, edit `CastBar_TBC.xml` and adjust the `<Size>` and `<Anchor>` values.

## Technical Details

- **Interface Version:** 11508 (WoW Classic Anniversary)
- **Architecture:** Mixin-based design pattern
- **Texture Path:** `Interface\AddOns\CastBar_TBC\Textures\`
- **No External Dependencies:** All code and textures are self-contained

## Default Castbars

The addon automatically hides the default Blizzard castbars:
- Player castbar (CastingBarFrame / PlayerCastingBarFrame)
- Target castbar (TargetFrameSpellBar)

## Credits

- **Castbar Design:** Based on DragonflightUI by Karl-Heinz Schneider
- **Textures:** From DragonflightUI (included with permission for standalone use)
- **Implementation:** Standalone version with full mixin architecture

## Known Limitations

- Focus castbar not implemented (can be added if TBC/Wrath)
- Configuration UI not included (edit XML for customization)
- Tradeskill cast bar counting not implemented

## Future Enhancements

Potential features for future versions:
- In-game configuration UI
- Movable frames with drag-and-drop
- Focus target castbar (for TBC/Wrath)
- Saved variables for settings
- More customization options

## Version History

### v3.0
- Complete rewrite as standalone addon
- All DragonflightUI textures included locally
- Full mixin implementation from DragonflightUI
- No external dependencies
- Channel tick support
- Interrupt indicator with shield icon

## License

This addon uses textures from DragonflightUI. Please respect the original author's work.

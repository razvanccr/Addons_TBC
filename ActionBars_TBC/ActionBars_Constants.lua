-- ActionBars TBC - Constants
-- Dragonflight-style action bar constants

-- Addon-local namespace
ActionBarsTBC = ActionBarsTBC or {}

-- Texture paths (shipped with the addon)
local TEX_PATH = "Interface\\AddOns\\ActionBars_TBC\\Textures\\"

ActionBarsTBC.Textures = {
    ACTIONBAR = TEX_PATH .. "uiactionbar",
    ACTIONBAR_2X = TEX_PATH .. "uiactionbar2x",
    MASK_NEW = TEX_PATH .. "maskNew",
    MASK_NEW_ALPHA = TEX_PATH .. "maskNewAlpha",
    BIG_BAG = TEX_PATH .. "bigbag",
    BIG_BAG_HIGHLIGHT = TEX_PATH .. "bigbagHighlight",
    BAG_MASK = TEX_PATH .. "bagmask",
    BAG_SLOTS = TEX_PATH .. "bagslots2x",
    BAG_CUTOUT = TEX_PATH .. "bagslotCutout",
    KEYRING_ICON = TEX_PATH .. "KeyRing-Bag-Icon",
    XP_BG = TEX_PATH .. "XP\\Background",
    XP_MAIN = TEX_PATH .. "XP\\Main",
    XP_RESTED = TEX_PATH .. "XP\\Rested",
    XP_RESTED_BG = TEX_PATH .. "XP\\RestedBackground",
    XP_OVERLAY = TEX_PATH .. "XP\\Overlay",
    XP_BAR_2X = TEX_PATH .. "uiexperiencebar2x",
    REP_BASE = TEX_PATH .. "Reputation\\Rep",
    REP_RED = TEX_PATH .. "Reputation\\RepRed",
    REP_ORANGE = TEX_PATH .. "Reputation\\RepOrange",
    REP_YELLOW = TEX_PATH .. "Reputation\\RepYellow",
    REP_GREEN = TEX_PATH .. "Reputation\\RepGreen",
    REP_BLUE = TEX_PATH .. "Reputation\\RepBlue",
}

-- Default configuration
ActionBarsTBC.CONFIG = {
    -- Button styling
    BUTTON_SIZE = 45,
    BUTTON_SCALE = 0.7,
    BUTTON_PADDING = 1,
    BUTTON_SPACING = 1,

    -- Bar layout
    BAR1_BUTTONS = 12,
    BAR2_BUTTONS = 12,
    BAR3_BUTTONS = 12,
    SIDE_BAR_ROWS = 3,
    SIDE_BAR_BUTTONS = 12,

    -- XP/Rep bar
    STATUS_BAR_WIDTH = 389,
    STATUS_BAR_HEIGHT = 14,

    -- Features
    HIDE_GRYPHONS = true,
    HIDE_DEFAULT_ART = true,
    STYLE_BAGS = true,
    STYLE_MICRO_MENU = true,
    SHOW_XP_BAR = true,
    SHOW_REP_BAR = true,

    -- Range indicator colors
    RANGE_OOR_COLOR = { r = 1.0, g = 0.5, b = 0.5 },
    RANGE_OOR_DESATURATE = true,
    RANGE_OOM_COLOR = { r = 0.5, g = 0.5, b = 1.0 },
    RANGE_OOM_DESATURATE = false,
    RANGE_NOT_USABLE_COLOR = { r = 0.4, g = 0.4, b = 0.4 },
    RANGE_NOT_USABLE_DESATURATE = false,
}

-- Shared utility: persistently anchor a frame, re-applying on any Blizzard SetPoint call
function ActionBarsTBC.LockFramePosition(frame, ...)
    local args = { ... }
    frame:ClearAllPoints()
    frame:SetPoint(unpack(args))

    local locked = false
    hooksecurefunc(frame, "SetPoint", function(self)
        if locked then return end
        locked = true
        self:ClearAllPoints()
        self:SetPoint(unpack(args))
        locked = false
    end)
end

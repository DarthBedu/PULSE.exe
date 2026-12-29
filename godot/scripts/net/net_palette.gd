extends RefCounted
class_name NetPalette

## Single source of truth for PULSE's Warm Dusk Tokyo 32-Color Master Palette
## and per-district lighting/material constants (see .agents/rules/net-art-rules.md).

# Outline & Deep Shadow
const OUTLINE := Color("#1B1E36")
const SHADOW_MID := Color("#2B2A42")
const SHADOW_LIGHT := Color("#3D3B56")

# Warm Dusk Stone (Central Plaza — calm low-saturation mid-dark stone)
const IVORY_DARK := Color("#4A4454")
const IVORY_MID := Color("#5E5768")
const IVORY_LIGHT := Color("#736B7D")
const CREAM_HI := Color("#91889A")

# Muted Dusk Terracotta (Market Street)
const TERRA_DARK := Color("#6B3D38")
const TERRA_MID := Color("#8A5147")
const TERRA_LIGHT := Color("#A8685B")

# Warm Walnut-Cedar (2F Terrace)
const CEDAR_DARK := Color("#4A3229")
const CEDAR_MID := Color("#6B4938")
const CEDAR_LIGHT := Color("#8C634A")

# Twilight Slate-Indigo (Transit Lanes & Curbs)
const COBALT_DARK := Color("#31374D")
const COBALT_MID := Color("#444C66")
const COBALT_LIGHT := Color("#5E6885")

# Dusk Teal (Crystal & Holograms)
const TEAL_DARK := Color("#1E6B75")
const TEAL_MID := Color("#339EA6")
const TEAL_LIGHT := Color("#7CE0DB")

# Dusty Sage-Olive (Park Foliage & Task Hall)
const GREEN_DARK := Color("#334A3D")
const GREEN_MID := Color("#486653")
const GREEN_LIGHT := Color("#6B8C70")

# Warm Lantern Amber (Shop Glow, Awnings & Player Ring)
const GOLD_DARK := Color("#9E6324")
const GOLD_MID := Color("#D99338")
const GOLD_LIGHT := Color("#FFD078")

# Dusty Coral Rose (Cafe & Arcade)
const CORAL_DARK := Color("#7D3549")
const CORAL_MID := Color("#B55469")
const CORAL_LIGHT := Color("#E38C9C")

# Charcoal Undercroft Slate (B1)
const SLATE_DARK := Color("#262836")
const SLATE_MID := Color("#383C4F")
const SLATE_LIGHT := Color("#535970")

# Alert Crimson
const CRIMSON := Color("#C9324E")

# Framed World Dialogue / UI Plate Colors
const BUBBLE_BG := Color(0.095, 0.102, 0.145, 0.93)
const BUBBLE_TEXT := Color(0.95, 0.94, 0.96, 1.0)
const PLAYER_RING_GOLD := Color(1.0, 0.80, 0.34, 1.0)
const PLAYER_DASH_TEAL := Color(0.42, 0.92, 0.90, 1.0)

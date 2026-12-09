class_name DesignTokens
extends RefCounted
## JELLY DASH Design Tokens — the single source of truth for colour, type,
## spacing, radii, touch sizes, depth and motion. UI code must use these
## constants instead of literal values. Sizes are logical px at a 1280x720 base
## (the viewport stretches with the screen, so they scale proportionally).

# ---------------------------------------------------------------- brand colours
const JELLY_PINK := Color("#ff5fa2")
const JELLY_PINK_DARK := Color("#d93a80")
const JELLY_PINK_LIGHT := Color("#ffb3d4")
const CANDY_PURPLE := Color("#9466ff")
const CANDY_PURPLE_DARK := Color("#6a3fd6")
const SKY_BLUE := Color("#4fc3ff")
const SKY_BLUE_DARK := Color("#1f95d6")
const MINT_GREEN := Color("#4ddba6")
const MINT_GREEN_DARK := Color("#1fae7b")
const LEMON_YELLOW := Color("#ffd23f")
const LEMON_YELLOW_DARK := Color("#e59a00")
const CREAM_WHITE := Color("#fff8ec")
const CREAM_DARK := Color("#ecd9bd")

# ---------------------------------------------------------------- neutrals
const INK := Color("#3a2357")          # primary text — deep plum, never pure black
const INK_SOFT := Color("#7a6390")     # secondary text
const WHITE := Color("#ffffff")
const SCRIM := Color(0.17, 0.08, 0.28, 0.55)
const SHADOW := Color(0.23, 0.12, 0.36, 0.28)
const COIN_GOLD := Color("#ffc832")
const COIN_GOLD_LIGHT := Color("#fff0a8")
const COIN_RIM := Color("#e08a00")
const DANGER := Color("#ff5a5a")

# ---------------------------------------------------------------- typography
const FONT_HEADING_PATH := "res://assets/fonts/Baloo2-Variable.ttf"
const FONT_BODY_PATH := "res://assets/fonts/Nunito-Variable.ttf"
const WEIGHT_HEADING := 800
const WEIGHT_BODY := 700
const WEIGHT_BODY_STRONG := 800
const FONT_LOGO := 118
const FONT_TITLE := 64
const FONT_H1 := 46
const FONT_H2 := 36
const FONT_BUTTON := 38
const FONT_BODY := 26
const FONT_CAPTION := 21
const FONT_SCORE := 64
const OUTLINE_HEAVY := 14
const OUTLINE_MEDIUM := 10
const OUTLINE_LIGHT := 6

# ---------------------------------------------------------------- spacing
const SPACE_XS := 4
const SPACE_S := 8
const SPACE_M := 16
const SPACE_L := 24
const SPACE_XL := 32
const SPACE_XXL := 48
const SAFE_MARGIN := 24              # minimum distance of UI from screen edge

# ---------------------------------------------------------------- radii
const RADIUS_S := 14
const RADIUS_M := 24
const RADIUS_L := 36
const RADIUS_PILL := 999

# ---------------------------------------------------------------- touch & sizes
const TOUCH_MIN := 96                # ≈48 dp on a 360 dp-tall phone
const BUTTON_H_LARGE := 118
const BUTTON_H_MEDIUM := 96
const ICON_BUTTON := 96
const BUTTON_DEPTH := 8              # candy "3D" bottom edge
const CARD_WIDTH := 640

# ---------------------------------------------------------------- motion
const MOTION_FAST := 0.12
const MOTION_BASE := 0.22
const MOTION_SLOW := 0.42
const PRESS_SCALE := 0.92

# ---------------------------------------------------------------- button variants
## variant -> [face, edge/outline, label colour, label outline colour]
const BUTTON_VARIANTS := {
	"primary": [JELLY_PINK, JELLY_PINK_DARK, WHITE, Color("#b82a6a")],
	"secondary": [CANDY_PURPLE, CANDY_PURPLE_DARK, WHITE, Color("#5329b3")],
	"sky": [SKY_BLUE, SKY_BLUE_DARK, WHITE, Color("#1478b3")],
	"mint": [MINT_GREEN, MINT_GREEN_DARK, WHITE, Color("#148a60")],
	"accent": [LEMON_YELLOW, LEMON_YELLOW_DARK, WHITE, Color("#c27a00")],
	"neutral": [CREAM_WHITE, CREAM_DARK, INK, Color(0, 0, 0, 0)],
}

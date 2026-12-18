class_name GameData
extends RefCounted

# =============================================================================
# SETLATRO - COMPLETE GAME DATA CATALOG
# Balatro's full roguelike deckbuilder suite adapted for the card game Set!
# =============================================================================

const RARITY_COMMON = "Common"
const RARITY_UNCOMMON = "Uncommon"
const RARITY_RARE = "Rare"
const RARITY_LEGENDARY = "Legendary"

const RARITY_COLORS = {
	"Common": Color(0.18, 0.56, 0.96),
	"Uncommon": Color(0.22, 0.76, 0.45),
	"Rare": Color(0.95, 0.30, 0.30),
	"Legendary": Color(0.72, 0.36, 0.98),
}

const SHAPES = ["Diamond", "Oval", "Squiggle"]
const COLORS = ["Red", "Green", "Purple"]
const SHADINGS = ["Solid", "Striped", "Open"]

const SET_INK_COLORS = [
	Color(0.90, 0.22, 0.21), # Red
	Color(0.13, 0.63, 0.33), # Green
	Color(0.49, 0.23, 0.93), # Purple
]

const ENHANCEMENTS = {
	"none": {"name": "Base", "desc": "Standard Set card.", "color": Color(0.97, 0.96, 0.93)},
	"bonus": {"name": "Bonus", "desc": "+30 extra Chips when scored.", "color": Color(0.26, 0.68, 1.0)},
	"mult": {"name": "Mult", "desc": "+4 Mult when scored.", "color": Color(0.96, 0.32, 0.32)},
	"wild": {"name": "Wild", "desc": "Counts as any Shape, Color, Shading, or Count to complete a Set.", "color": Color(0.86, 0.55, 0.96)},
	"glass": {"name": "Glass", "desc": "X2 Mult when scored. 1 in 4 chance to shatter.", "color": Color(0.76, 0.92, 1.0)},
	"steel": {"name": "Steel", "desc": "X1.5 Mult while held on board.", "color": Color(0.68, 0.74, 0.80)},
	"stone": {"name": "Stone", "desc": "+50 Chips. Can be added as a 4th/5th rider card to any valid Set.", "color": Color(0.54, 0.54, 0.58)},
	"gold": {"name": "Gold", "desc": "Earn $3 if held on board at end of round.", "color": Color(0.98, 0.80, 0.22)},
	"lucky": {"name": "Lucky", "desc": "1 in 4 chance +20 Mult; 1 in 10 chance +$20.", "color": Color(0.32, 0.85, 0.48)},
}

const EDITIONS = {
	"none": {"name": "Base", "desc": "", "cost_add": 0},
	"foil": {"name": "Foil", "desc": "+50 Chips", "cost_add": 2},
	"holo": {"name": "Holographic", "desc": "+10 Mult", "cost_add": 3},
	"poly": {"name": "Polychrome", "desc": "X1.5 Mult", "cost_add": 5},
	"negative": {"name": "Negative", "desc": "+1 Joker/Consumable slot (or +25 Chips on Set cards)", "cost_add": 5},
}

const SEALS = {
	"none": {"name": "", "desc": "", "color": Color(0, 0, 0, 0)},
	"red": {"name": "Red Seal", "desc": "Retrigger this card 1 additional time.", "color": Color(0.95, 0.22, 0.25)},
	"blue": {"name": "Blue Seal", "desc": "Creates the Planet card for last played Set if held on board at round end.", "color": Color(0.22, 0.58, 0.98)},
	"gold": {"name": "Gold Seal", "desc": "Earn $3 when this card is scored.", "color": Color(0.98, 0.78, 0.16)},
	"purple": {"name": "Purple Seal", "desc": "Creates a random Tarot card when discarded.", "color": Color(0.68, 0.30, 0.95)},
}

# =============================================================================
# 10 SET HAND TYPES (Levelable via Planet Cards!)
# =============================================================================
const HAND_TYPES = [
	{
		"id": "clone_set", "name": "Clone Set", "planet": "planet_x", "secret": true,
		"base_chips": 160, "base_mult": 16, "lvl_chips": 50, "lvl_mult": 4,
		"desc": "3 identical Set cards (all 4 attributes match)."
	},
	{
		"id": "grand_trio", "name": "Grand Trio", "planet": "ceres", "secret": true,
		"base_chips": 120, "base_mult": 12, "lvl_chips": 40, "lvl_mult": 3,
		"desc": "3 Same / 1 Diff Set where all 3 cards have Count 3."
	},
	{
		"id": "pure_chaos", "name": "Pure Chaos", "planet": "neptune", "secret": false,
		"base_chips": 100, "base_mult": 8, "lvl_chips": 35, "lvl_mult": 3,
		"desc": "4 Different: Count, Shape, Color, and Shading are all different!"
	},
	{
		"id": "chromatic_trio", "name": "Chromatic Trio", "planet": "saturn", "secret": false,
		"base_chips": 70, "base_mult": 6, "lvl_chips": 30, "lvl_mult": 3,
		"desc": "3 Different Set where all 3 cards share the same Color."
	},
	{
		"id": "morph_trio", "name": "Morph Trio", "planet": "jupiter", "secret": false,
		"base_chips": 60, "base_mult": 5, "lvl_chips": 25, "lvl_mult": 2,
		"desc": "3 Different Set where all 3 cards share the same Shape."
	},
	{
		"id": "shade_trio", "name": "Shade Trio", "planet": "venus", "secret": false,
		"base_chips": 55, "base_mult": 5, "lvl_chips": 25, "lvl_mult": 2,
		"desc": "3 Different Set where all 3 cards share the same Shading."
	},
	{
		"id": "count_trio", "name": "Count Trio", "planet": "earth", "secret": false,
		"base_chips": 50, "base_mult": 4, "lvl_chips": 20, "lvl_mult": 2,
		"desc": "3 Different Set where all 3 cards share the same Count."
	},
	{
		"id": "dual_match", "name": "Dual Match", "planet": "mars", "secret": false,
		"base_chips": 35, "base_mult": 4, "lvl_chips": 20, "lvl_mult": 2,
		"desc": "2 Same / 2 Different Set (two attributes match, two differ)."
	},
	{
		"id": "triple_match", "name": "Triple Match", "planet": "mercury", "secret": false,
		"base_chips": 20, "base_mult": 2, "lvl_chips": 15, "lvl_mult": 1,
		"desc": "3 Same / 1 Different Set (three attributes match, one differs)."
	},
	{
		"id": "broken_set", "name": "Fuzzy Set", "planet": "pluto", "secret": true,
		"base_chips": 10, "base_mult": 1, "lvl_chips": 10, "lvl_mult": 1,
		"desc": "3 cards with 1 mismatched attribute (requires Fuzzy Logic)."
	},
]

# =============================================================================
# 12 SELECTABLE DECKS
# =============================================================================
const DECKS = [
	{
		"id": "red", "name": "Red Deck", "color": Color(0.84, 0.22, 0.24), "accent": Color(1.0, 0.50, 0.44),
		"desc": "+1 Discard every round."
	},
	{
		"id": "blue", "name": "Blue Deck", "color": Color(0.16, 0.48, 0.88), "accent": Color(0.45, 0.78, 1.0),
		"desc": "+1 Hand every round."
	},
	{
		"id": "yellow", "name": "Yellow Deck", "color": Color(0.90, 0.68, 0.14), "accent": Color(1.0, 0.90, 0.42),
		"desc": "Start run with an extra $10."
	},
	{
		"id": "green", "name": "Green Deck", "color": Color(0.16, 0.64, 0.38), "accent": Color(0.44, 0.92, 0.64),
		"desc": "No interest. Earn $2 per remaining Hand and $1 per remaining Discard."
	},
	{
		"id": "black", "name": "Black Deck", "color": Color(0.16, 0.18, 0.22), "accent": Color(0.55, 0.62, 0.72),
		"desc": "+1 Joker slot, but -1 Hand every round."
	},
	{
		"id": "magic", "name": "Magic Deck", "color": Color(0.54, 0.24, 0.84), "accent": Color(0.82, 0.56, 1.0),
		"desc": "Start with Crystal Ball voucher and 2 copies of The Fool."
	},
	{
		"id": "nebula", "name": "Nebula Deck", "color": Color(0.20, 0.28, 0.68), "accent": Color(0.48, 0.66, 1.0),
		"desc": "Start with Telescope voucher, but -1 Consumable slot."
	},
	{
		"id": "ghost", "name": "Ghost Deck", "color": Color(0.28, 0.64, 0.72), "accent": Color(0.64, 0.96, 1.0),
		"desc": "Spectral cards may appear in the Shop. Start with Hex."
	},
	{
		"id": "abandoned", "name": "Abandoned Deck", "color": Color(0.48, 0.34, 0.22), "accent": Color(0.84, 0.68, 0.46),
		"desc": "54-card deck with no Count-3 cards (only Count 1 & Count 2)."
	},
	{
		"id": "chromatic", "name": "Chromatic Deck", "color": Color(0.76, 0.22, 0.58), "accent": Color(1.0, 0.55, 0.86),
		"desc": "Only Red & Purple cards, plus 9 Wild cards in starting deck."
	},
	{
		"id": "plasma", "name": "Plasma Deck", "color": Color(0.26, 0.72, 0.96), "accent": Color(0.96, 0.42, 0.76),
		"desc": "Balance Chips and Mult before multiplying. 2X Base Blind size."
	},
	{
		"id": "painted", "name": "Painted Deck", "color": Color(0.88, 0.44, 0.18), "accent": Color(1.0, 0.76, 0.42),
		"desc": "+3 Board Size, but -1 Joker slot."
	},
	{
		"id": "anaglyph", "name": "Anaglyph Deck", "color": Color(0.14, 0.56, 0.62), "accent": Color(0.98, 0.34, 0.44),
		"desc": "Gain a random Skip Tag after defeating each Boss Blind."
	},
	{
		"id": "gilded", "name": "Gilded Deck", "color": Color(0.84, 0.62, 0.12), "accent": Color(1.0, 0.90, 0.46),
		"desc": "Start with 6 Gold cards and $8 max interest ($13 with Seed Money), but Blinds are 1.15X larger."
	},
]

# =============================================================================
# 8 STAKES
# =============================================================================
const STAKES = [
	{"id": "white", "name": "White Stake", "color": Color(0.92, 0.92, 0.90), "desc": "Base difficulty."},
	{"id": "red", "name": "Red Stake", "color": Color(0.92, 0.26, 0.26), "desc": "Small Blind gives no reward money."},
	{"id": "green", "name": "Green Stake", "color": Color(0.22, 0.78, 0.42), "desc": "Required score scales faster for each Ante."},
	{"id": "black", "name": "Black Stake", "color": Color(0.22, 0.24, 0.28), "desc": "Shop Jokers can be Eternal (cannot be sold or destroyed)."},
	{"id": "blue", "name": "Blue Stake", "color": Color(0.20, 0.56, 0.96), "desc": "-1 Discard every round."},
	{"id": "purple", "name": "Purple Stake", "color": Color(0.66, 0.30, 0.96), "desc": "Required score scales even faster for each Ante."},
	{"id": "orange", "name": "Orange Stake", "color": Color(0.96, 0.54, 0.16), "desc": "Shop Jokers can be Perishable (debuffed after 5 rounds)."},
	{"id": "gold", "name": "Gold Stake", "color": Color(0.98, 0.78, 0.18), "desc": "Shop Jokers can be Rental (cost $3 at end of round)."},
]

# =============================================================================
# 56 JOKERS
# =============================================================================
const JOKERS = [
	# --- Common ---
	{"id": "joker", "name": "Joker", "rarity": "Common", "cost": 2, "desc": "+4 Mult."},
	{"id": "crimson_joker", "name": "Crimson Joker", "rarity": "Common", "cost": 5, "desc": "Scored Red cards give +3 Mult."},
	{"id": "emerald_joker", "name": "Emerald Joker", "rarity": "Common", "cost": 5, "desc": "Scored Green cards give +3 Mult."},
	{"id": "violet_joker", "name": "Violet Joker", "rarity": "Common", "cost": 5, "desc": "Scored Purple cards give +3 Mult."},
	{"id": "diamond_baron", "name": "Diamond Baron", "rarity": "Common", "cost": 5, "desc": "Scored Diamond cards give +40 Chips."},
	{"id": "oval_orbit", "name": "Oval Orbit", "rarity": "Common", "cost": 5, "desc": "Scored Oval cards give +40 Chips."},
	{"id": "squiggle_dance", "name": "Squiggle Dance", "rarity": "Common", "cost": 5, "desc": "Scored Squiggle cards give +40 Chips."},
	{"id": "solid_gold", "name": "Solid State", "rarity": "Common", "cost": 5, "desc": "Scored Solid cards give +4 Mult."},
	{"id": "zebra_stripes", "name": "Zebra Stripes", "rarity": "Common", "cost": 5, "desc": "Scored Striped cards give +4 Mult."},
	{"id": "hollow_echo", "name": "Hollow Echo", "rarity": "Common", "cost": 5, "desc": "Scored Open cards give +4 Mult."},
	{"id": "rule_of_one", "name": "Rule of One", "rarity": "Common", "cost": 4, "desc": "Scored Count-1 cards give +50 Chips."},
	{"id": "double_vision", "name": "Double Vision", "rarity": "Common", "cost": 4, "desc": "Scored Count-2 cards give +5 Mult."},
	{"id": "trinity", "name": "Trinity", "rarity": "Common", "cost": 5, "desc": "Scored Count-3 cards give +6 Mult."},
	{"id": "minimalist", "name": "Minimalist", "rarity": "Common", "cost": 4, "desc": "+15 Mult if played Set is Triple Match."},
	{"id": "symmetry", "name": "Symmetry", "rarity": "Common", "cost": 5, "desc": "+60 Chips and +12 Mult if played Set is Dual Match."},
	{"id": "golden_joker", "name": "Golden Joker", "rarity": "Common", "cost": 6, "desc": "Earn $4 at end of round."},
	{"id": "egg", "name": "Egg", "rarity": "Common", "cost": 4, "desc": "Gains $3 of sell value at end of round."},
	{"id": "chaos_clown", "name": "Chaos the Clown", "rarity": "Common", "cost": 4, "desc": "1 free Reroll per Shop."},
	{"id": "juggler", "name": "Juggler", "rarity": "Common", "cost": 4, "desc": "+3 Board Size."},
	{"id": "drunkard", "name": "Drunkard", "rarity": "Common", "cost": 4, "desc": "+1 Discard each round."},
	{"id": "hanging_chad", "name": "Hanging Chad", "rarity": "Common", "cost": 4, "desc": "Retrigger first scored card 2 additional times."},
	{"id": "photograph", "name": "Photograph", "rarity": "Common", "cost": 5, "desc": "First played Count-3 card gives X2 Mult when scored."},
	{"id": "green_joker", "name": "Green Joker", "rarity": "Common", "cost": 5, "desc": "+1 Mult per Hand played, -1 Mult per Discard."},
	{"id": "supernova", "name": "Supernova", "rarity": "Common", "cost": 5, "desc": "Adds +Mult equal to times this Set type was played this run."},
	{"id": "red_card", "name": "Red Card", "rarity": "Common", "cost": 5, "desc": "Gains +3 Mult whenever any Booster Pack is skipped."},
	{"id": "runner", "name": "Runner", "rarity": "Common", "cost": 5, "desc": "Gains +15 Chips whenever a 4-Different Set is played."},
	{"id": "splash", "name": "Splash", "rarity": "Common", "cost": 4, "desc": "Select up to 2 extra non-Set rider cards; all selected cards score!"},
	{"id": "credit_card", "name": "Credit Card", "rarity": "Common", "cost": 1, "desc": "Go up to -$20 in debt when shopping or rerolling!"},
	{"id": "popcorn", "name": "Popcorn", "rarity": "Common", "cost": 5, "desc": "+20 Mult, loses -4 Mult per round played."},
	{"id": "abstract", "name": "Abstract Joker", "rarity": "Common", "cost": 4, "desc": "+3 Mult for each Joker card."},

	# --- Uncommon ---
	{"id": "fuzzy_logic", "name": "Fuzzy Logic", "rarity": "Uncommon", "cost": 6, "desc": "Allows playing 3 cards with 1 mismatched attribute as a Fuzzy Set."},
	{"id": "smeared_ink", "name": "Smeared Ink", "rarity": "Uncommon", "cost": 7, "desc": "Striped and Open shadings count as the same shading for Sets."},
	{"id": "prism_lens", "name": "Prism Lens", "rarity": "Uncommon", "cost": 6, "desc": "Wild cards give X1.5 Mult when scored."},
	{"id": "spectrum_master", "name": "Spectrum Master", "rarity": "Uncommon", "cost": 6, "desc": "X2 Mult if played Set is 3-Different or 4-Different."},
	{"id": "monochrome", "name": "Monochrome", "rarity": "Uncommon", "cost": 6, "desc": "X2.5 Mult if played Set is Chromatic Trio."},
	{"id": "hack", "name": "Hack", "rarity": "Uncommon", "cost": 6, "desc": "Retrigger all played Count-1 cards."},
	{"id": "sock_buskin", "name": "Sock and Buskin", "rarity": "Uncommon", "cost": 6, "desc": "Retrigger all played Count-3 cards."},
	{"id": "dusk", "name": "Dusk", "rarity": "Uncommon", "cost": 5, "desc": "Retrigger all played cards on final Hand of round."},
	{"id": "mime", "name": "Mime", "rarity": "Uncommon", "cost": 5, "desc": "Retrigger all held-on-board Steel, Gold, and Blue Seal abilities."},
	{"id": "acrobat", "name": "Acrobat", "rarity": "Uncommon", "cost": 6, "desc": "X3 Mult on final Hand of round."},
	{"id": "card_sharp", "name": "Card Sharp", "rarity": "Uncommon", "cost": 6, "desc": "X3 Mult if played Set type has already been played this round."},
	{"id": "constellation", "name": "Constellation", "rarity": "Uncommon", "cost": 6, "desc": "Gains X0.1 Mult every time a Planet card is used."},
	{"id": "hologram", "name": "Hologram", "rarity": "Uncommon", "cost": 7, "desc": "Gains X0.25 Mult every time a Set card is added to your deck."},
	{"id": "lucky_cat", "name": "Lucky Cat", "rarity": "Uncommon", "cost": 6, "desc": "Gains X0.25 Mult each time a Lucky card successfully triggers."},
	{"id": "glass_joker", "name": "Glass Joker", "rarity": "Uncommon", "cost": 6, "desc": "Gains X0.75 Mult for every Glass card that shatters."},
	{"id": "steel_joker", "name": "Steel Joker", "rarity": "Uncommon", "cost": 7, "desc": "Gives X0.2 Mult for each Steel card in your full deck."},
	{"id": "vampire", "name": "Vampire", "rarity": "Uncommon", "cost": 7, "desc": "Gains X0.1 Mult per scoring Enhanced card, removes its Enhancement."},
	{"id": "flash_card", "name": "Flash Card", "rarity": "Uncommon", "cost": 5, "desc": "Gains +2 Mult per Reroll in the Shop."},
	{"id": "rocket", "name": "Rocket", "rarity": "Uncommon", "cost": 6, "desc": "Earn $1 at end of round. Payout increases by $2 when Boss Blind is defeated."},
	{"id": "to_the_moon", "name": "To the Moon", "rarity": "Uncommon", "cost": 5, "desc": "Earn an extra $1 of interest for every $5 you have at end of round."},
	{"id": "burglar", "name": "Burglar", "rarity": "Uncommon", "cost": 6, "desc": "When Blind is selected, gain +3 Hands and lose all Discards."},
	{"id": "oops_all_6s", "name": "Oops! All 6s", "rarity": "Uncommon", "cost": 4, "desc": "Doubles all listed probabilities (e.g. 1 in 4 becomes 2 in 4)."},
	{"id": "loyalty_card", "name": "Loyalty Card", "rarity": "Uncommon", "cost": 5, "desc": "X4 Mult every 5th Hand played."},
	{"id": "ramen", "name": "Ramen", "rarity": "Uncommon", "cost": 6, "desc": "X2 Mult. Loses -X0.05 Mult for every card discarded."},

	# --- Rare ---
	{"id": "chaos_theory", "name": "Chaos Theory", "rarity": "Rare", "cost": 8, "desc": "X3 Mult if played Set is Pure Chaos (4 Different)."},
	{"id": "clone_lab", "name": "Clone Lab", "rarity": "Rare", "cost": 8, "desc": "X4 Mult if played Set is Clone Set."},
	{"id": "blueprint", "name": "Blueprint", "rarity": "Rare", "cost": 10, "desc": "Copies ability of Joker to the right."},
	{"id": "brainstorm", "name": "Brainstorm", "rarity": "Rare", "cost": 10, "desc": "Copies the ability of leftmost Joker."},
	{"id": "wee_joker", "name": "Wee Joker", "rarity": "Rare", "cost": 8, "desc": "Gains +12 Chips when each Count-1 card is scored."},
	{"id": "dna", "name": "DNA", "rarity": "Rare", "cost": 8, "desc": "On first Hand of round, adds a permanent copy of the leftmost scored card to deck."},
	{"id": "vagabond", "name": "Vagabond", "rarity": "Rare", "cost": 8, "desc": "Creates a Tarot card if Hand is played with $4 or less."},
	{"id": "campfire", "name": "Campfire", "rarity": "Rare", "cost": 8, "desc": "Gains +X0.25 Mult per card/Joker sold (resets after Boss Blind)."},
	{"id": "invisible_joker", "name": "Invisible Joker", "rarity": "Rare", "cost": 8, "desc": "After 2 rounds, sell this card to duplicate a random other Joker."},

	# --- Legendary ---
	{"id": "chicot", "name": "Chicot", "rarity": "Legendary", "cost": 20, "desc": "Disables effect of every Boss Blind."},
	{"id": "triboulet", "name": "Triboulet", "rarity": "Legendary", "cost": 20, "desc": "Played Count-3 Solid cards each give X2 Mult when scored."},
	{"id": "canio", "name": "Canio", "rarity": "Legendary", "cost": 20, "desc": "Gains X1 Mult when any Set card is destroyed."},
	{"id": "yorick", "name": "Yorick", "rarity": "Legendary", "cost": 20, "desc": "Gains X1 Mult every 15 cards discarded."},
	{"id": "perkeo", "name": "Perkeo", "rarity": "Legendary", "cost": 20, "desc": "Creates a Negative copy of 1 random Consumable when leaving the Shop."},
	{"id": "fortuna", "name": "Fortuna", "rarity": "Legendary", "cost": 20, "desc": "Gains +X0.2 Mult whenever buying a shop item/voucher/pack, and Rerolls cost $2 less."},
]

# =============================================================================
# 22 TAROT CARDS
# =============================================================================
const TAROTS = [
	{"id": "fool", "name": "The Fool", "type": "tarot", "cost": 3, "min_sel": 0, "max_sel": 0, "desc": "Creates the last Tarot or Planet card used this run."},
	{"id": "magician", "name": "The Magician", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 2, "desc": "Enhances up to 2 selected cards to Lucky Cards."},
	{"id": "high_priestess", "name": "High Priestess", "type": "tarot", "cost": 3, "min_sel": 0, "max_sel": 0, "desc": "Creates up to 2 random Planet cards."},
	{"id": "empress", "name": "The Empress", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 2, "desc": "Enhances up to 2 selected cards to Mult Cards."},
	{"id": "emperor", "name": "The Emperor", "type": "tarot", "cost": 3, "min_sel": 0, "max_sel": 0, "desc": "Creates up to 2 random Tarot cards."},
	{"id": "hierophant", "name": "The Hierophant", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 2, "desc": "Enhances up to 2 selected cards to Bonus Cards."},
	{"id": "lovers", "name": "The Lovers", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 1, "desc": "Enhances 1 selected card into a Wild Card."},
	{"id": "chariot", "name": "The Chariot", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 1, "desc": "Enhances 1 selected card into a Steel Card."},
	{"id": "justice", "name": "Justice", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 1, "desc": "Enhances 1 selected card into a Glass Card."},
	{"id": "hermit", "name": "The Hermit", "type": "tarot", "cost": 3, "min_sel": 0, "max_sel": 0, "desc": "Doubles money (Max of $20)."},
	{"id": "wheel", "name": "Wheel of Fortune", "type": "tarot", "cost": 3, "min_sel": 0, "max_sel": 0, "desc": "1 in 4 chance to add Foil, Holo, or Polychrome to a random Joker."},
	{"id": "strength", "name": "Strength", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 2, "desc": "Cycles Count (1 -> 2 -> 3 -> 1) on up to 2 selected cards."},
	{"id": "hanged_man", "name": "The Hanged Man", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 2, "desc": "Destroys up to 2 selected cards."},
	{"id": "death", "name": "Death", "type": "tarot", "cost": 3, "min_sel": 2, "max_sel": 2, "desc": "Select 2 cards: converts the left card into an exact copy of the right card."},
	{"id": "temperance", "name": "Temperance", "type": "tarot", "cost": 3, "min_sel": 0, "max_sel": 0, "desc": "Gives the total sell value of all current Jokers (Max of $50)."},
	{"id": "devil", "name": "The Devil", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 1, "desc": "Enhances 1 selected card into a Gold Card."},
	{"id": "tower", "name": "The Tower", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 1, "desc": "Enhances 1 selected card into a Stone Card."},
	{"id": "crimson", "name": "The Crimson", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 3, "desc": "Converts up to 3 selected cards to Red."},
	{"id": "emerald", "name": "The Emerald", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 3, "desc": "Converts up to 3 selected cards to Green."},
	{"id": "amethyst", "name": "The Amethyst", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 3, "desc": "Converts up to 3 selected cards to Purple."},
	{"id": "prism", "name": "The Prism", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 2, "desc": "Cycles Shape (Diamond -> Oval -> Squiggle) on up to 2 selected cards."},
	{"id": "judgement", "name": "Judgement", "type": "tarot", "cost": 3, "min_sel": 0, "max_sel": 0, "desc": "Creates a random Joker card (if room)."},
	{"id": "alchemist", "name": "The Alchemist", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 1, "desc": "Adds +25 permanent Bonus Chips to 1 selected card."},
	{"id": "mirror", "name": "The Mirror", "type": "tarot", "cost": 3, "min_sel": 1, "max_sel": 1, "desc": "Creates 1 exact copy of 1 selected card in your deck."},
	{"id": "jester_tarot", "name": "The Jester", "type": "tarot", "cost": 3, "min_sel": 0, "max_sel": 0, "desc": "Creates a random Common or Uncommon Joker (if room) and grants +$3."},
]

# =============================================================================
# 10 PLANET CARDS
# =============================================================================
const PLANETS = [
	{"id": "planet_x", "name": "Planet X", "type": "planet", "hand_id": "clone_set", "cost": 3, "desc": "Levels up Clone Set (+50 Chips, +4 Mult)."},
	{"id": "ceres", "name": "Ceres", "type": "planet", "hand_id": "grand_trio", "cost": 3, "desc": "Levels up Grand Trio (+40 Chips, +3 Mult)."},
	{"id": "neptune", "name": "Neptune", "type": "planet", "hand_id": "pure_chaos", "cost": 3, "desc": "Levels up Pure Chaos (+35 Chips, +3 Mult)."},
	{"id": "saturn", "name": "Saturn", "type": "planet", "hand_id": "chromatic_trio", "cost": 3, "desc": "Levels up Chromatic Trio (+30 Chips, +3 Mult)."},
	{"id": "jupiter", "name": "Jupiter", "type": "planet", "hand_id": "morph_trio", "cost": 3, "desc": "Levels up Morph Trio (+25 Chips, +2 Mult)."},
	{"id": "venus", "name": "Venus", "type": "planet", "hand_id": "shade_trio", "cost": 3, "desc": "Levels up Shade Trio (+25 Chips, +2 Mult)."},
	{"id": "earth", "name": "Earth", "type": "planet", "hand_id": "count_trio", "cost": 3, "desc": "Levels up Count Trio (+20 Chips, +2 Mult)."},
	{"id": "mars", "name": "Mars", "type": "planet", "hand_id": "dual_match", "cost": 3, "desc": "Levels up Dual Match (+20 Chips, +2 Mult)."},
	{"id": "mercury", "name": "Mercury", "type": "planet", "hand_id": "triple_match", "cost": 3, "desc": "Levels up Triple Match (+15 Chips, +1 Mult)."},
	{"id": "pluto", "name": "Pluto", "type": "planet", "hand_id": "broken_set", "cost": 3, "desc": "Levels up Fuzzy Set (+10 Chips, +1 Mult)."},
]

# =============================================================================
# 15 SPECTRAL CARDS
# =============================================================================
const SPECTRALS = [
	{"id": "familiar", "name": "Familiar", "type": "spectral", "cost": 4, "min_sel": 0, "max_sel": 0, "desc": "Destroy 1 random card on board, add 3 random Enhanced Count-3 cards."},
	{"id": "aura", "name": "Aura", "type": "spectral", "cost": 4, "min_sel": 1, "max_sel": 1, "desc": "Add Foil, Holographic, or Polychrome to 1 selected card."},
	{"id": "wraith", "name": "Wraith", "type": "spectral", "cost": 4, "min_sel": 0, "max_sel": 0, "desc": "Creates a random Rare Joker, sets money to $0."},
	{"id": "sigil", "name": "Sigil", "type": "spectral", "cost": 4, "min_sel": 0, "max_sel": 0, "desc": "Converts 4 random cards on board to a single random Color."},
	{"id": "ouija", "name": "Ouija", "type": "spectral", "cost": 4, "min_sel": 0, "max_sel": 0, "desc": "Converts 4 random cards on board to a single random Shape. -1 Board Size."},
	{"id": "ectoplasm", "name": "Ectoplasm", "type": "spectral", "cost": 4, "min_sel": 0, "max_sel": 0, "desc": "Add Negative to a random Joker, -1 Board Size."},
	{"id": "immolate", "name": "Immolate", "type": "spectral", "cost": 4, "min_sel": 0, "max_sel": 0, "desc": "Destroys 5 random cards on board, gain $20."},
	{"id": "ankh", "name": "Ankh", "type": "spectral", "cost": 4, "min_sel": 0, "max_sel": 0, "desc": "Create a copy of a random Joker, destroy all other Jokers."},
	{"id": "deja_vu", "name": "Deja Vu", "type": "spectral", "cost": 4, "min_sel": 1, "max_sel": 1, "desc": "Add a Red Seal to 1 selected card."},
	{"id": "hex", "name": "Hex", "type": "spectral", "cost": 4, "min_sel": 0, "max_sel": 0, "desc": "Add Polychrome to a random Joker, destroy all other Jokers."},
	{"id": "trance", "name": "Trance", "type": "spectral", "cost": 4, "min_sel": 1, "max_sel": 1, "desc": "Add a Blue Seal to 1 selected card."},
	{"id": "medium", "name": "Medium", "type": "spectral", "cost": 4, "min_sel": 1, "max_sel": 1, "desc": "Add a Purple Seal to 1 selected card."},
	{"id": "talisman", "name": "Talisman", "type": "spectral", "cost": 4, "min_sel": 1, "max_sel": 1, "desc": "Add a Gold Seal to 1 selected card."},
	{"id": "cryptid", "name": "Cryptid", "type": "spectral", "cost": 4, "min_sel": 1, "max_sel": 1, "desc": "Create 2 exact copies of 1 selected card in your deck."},
	{"id": "black_hole", "name": "Black Hole", "type": "spectral", "cost": 6, "min_sel": 0, "max_sel": 0, "desc": "Upgrade every Set Hand Type by 1 level!"},
	{"id": "soul", "name": "The Soul", "type": "spectral", "cost": 6, "min_sel": 0, "max_sel": 0, "desc": "Creates a Legendary Joker!"},
	{"id": "incantation", "name": "Incantation", "type": "spectral", "cost": 4, "min_sel": 0, "max_sel": 0, "desc": "Destroys 1 random card and adds 3 random Enhanced Set cards to your deck."},
]

# =============================================================================
# 16 VOUCHERS (8 T1 + 8 T2)
# =============================================================================
const VOUCHERS = [
	{"id": "overstock", "name": "Overstock", "cost": 10, "req": "", "desc": "+1 card slot available in Shop."},
	{"id": "overstock_plus", "name": "Overstock Plus", "cost": 10, "req": "overstock", "desc": "+1 additional card slot in Shop."},
	{"id": "clearance_sale", "name": "Clearance Sale", "cost": 10, "req": "", "desc": "All cards and packs in Shop are 25% off."},
	{"id": "liquidation", "name": "Liquidation", "cost": 10, "req": "clearance_sale", "desc": "All cards and packs in Shop are 50% off."},
	{"id": "hone", "name": "Hone", "cost": 10, "req": "", "desc": "Foil, Holo, and Polychrome appear 2X more often."},
	{"id": "glow_up", "name": "Glow Up", "cost": 10, "req": "hone", "desc": "Foil, Holo, and Polychrome appear 4X more often."},
	{"id": "reroll_surplus", "name": "Reroll Surplus", "cost": 10, "req": "", "desc": "Rerolls cost $2 less."},
	{"id": "reroll_glut", "name": "Reroll Glut", "cost": 10, "req": "reroll_surplus", "desc": "Rerolls cost an additional $2 less."},
	{"id": "crystal_ball", "name": "Crystal Ball", "cost": 10, "req": "", "desc": "+1 Consumable slot."},
	{"id": "omen_globe", "name": "Omen Globe", "cost": 10, "req": "crystal_ball", "desc": "Spectral cards may appear in Arcana Packs."},
	{"id": "telescope", "name": "Telescope", "cost": 10, "req": "", "desc": "Celestial Packs always contain the Planet for your most played Set."},
	{"id": "observatory", "name": "Observatory", "cost": 10, "req": "telescope", "desc": "Held Planet cards give X1.5 Mult for their matching Set type."},
	{"id": "grabber", "name": "Grabber", "cost": 10, "req": "", "desc": "Permanently gain +1 Hand per round."},
	{"id": "nacho_tong", "name": "Nacho Tong", "cost": 10, "req": "grabber", "desc": "Permanently gain an additional +1 Hand per round."},
	{"id": "wasteful", "name": "Wasteful", "cost": 10, "req": "", "desc": "Permanently gain +1 Discard per round."},
	{"id": "recyclomancy", "name": "Recyclomancy", "cost": 10, "req": "wasteful", "desc": "Permanently gain an additional +1 Discard per round."},
	{"id": "paint_brush", "name": "Paint Brush", "cost": 10, "req": "", "desc": "+2 Board Size."},
	{"id": "palette", "name": "Palette", "cost": 10, "req": "paint_brush", "desc": "+2 additional Board Size."},
	{"id": "seed_money", "name": "Seed Money", "cost": 10, "req": "", "desc": "Raise the cap on interest earned per round to $10."},
	{"id": "money_tree", "name": "Money Tree", "cost": 10, "req": "seed_money", "desc": "Raise the cap on interest earned per round to $20."},
	{"id": "blank", "name": "Blank", "cost": 10, "req": "", "desc": "Does nothing...?"},
	{"id": "antimatter", "name": "Antimatter", "cost": 10, "req": "blank", "desc": "+1 Joker Slot!"},
	{"id": "directors_cut", "name": "Director's Cut", "cost": 10, "req": "", "desc": "Reroll Boss Blind 1 time per Ante for $10."},
	{"id": "retcon", "name": "Retcon", "cost": 10, "req": "directors_cut", "desc": "Reroll Boss Blind unlimited times for $10."},
]

# =============================================================================
# BOOSTER PACKS
# =============================================================================
const BOOSTER_PACKS = [
	{"id": "arcana_norm", "name": "Arcana Pack", "kind": "arcana", "choices": 3, "picks": 1, "cost": 4, "desc": "Choose 1 of up to 3 Tarot cards to use immediately."},
	{"id": "arcana_jumbo", "name": "Jumbo Arcana", "kind": "arcana", "choices": 5, "picks": 1, "cost": 6, "desc": "Choose 1 of up to 5 Tarot cards to use immediately."},
	{"id": "celestial_norm", "name": "Celestial Pack", "kind": "celestial", "choices": 3, "picks": 1, "cost": 4, "desc": "Choose 1 of up to 3 Planet cards to use immediately."},
	{"id": "celestial_jumbo", "name": "Jumbo Celestial", "kind": "celestial", "choices": 5, "picks": 1, "cost": 6, "desc": "Choose 1 of up to 5 Planet cards to use immediately."},
	{"id": "standard_norm", "name": "Standard Pack", "kind": "standard", "choices": 3, "picks": 1, "cost": 4, "desc": "Choose 1 of up to 3 Set cards to add to your deck."},
	{"id": "standard_mega", "name": "Mega Standard", "kind": "standard", "choices": 5, "picks": 2, "cost": 8, "desc": "Choose 2 of up to 5 Set cards to add to your deck."},
	{"id": "buffoon_norm", "name": "Buffoon Pack", "kind": "buffoon", "choices": 2, "picks": 1, "cost": 4, "desc": "Choose 1 of up to 2 Joker cards."},
	{"id": "buffoon_mega", "name": "Mega Buffoon", "kind": "buffoon", "choices": 4, "picks": 2, "cost": 8, "desc": "Choose 2 of up to 4 Joker cards."},
	{"id": "spectral_norm", "name": "Spectral Pack", "kind": "spectral", "choices": 2, "picks": 1, "cost": 4, "desc": "Choose 1 of up to 2 Spectral cards to use immediately."},
]

# =============================================================================
# 22 BOSS BLINDS
# =============================================================================
const BOSS_BLINDS = [
	{"id": "the_hook", "name": "The Hook", "mult": 2.0, "finisher": false, "desc": "Discards 2 random cards from board after each Hand played."},
	{"id": "the_ox", "name": "The Ox", "mult": 2.0, "finisher": false, "desc": "Playing your most-played Set type sets money to $0."},
	{"id": "the_house", "name": "The House", "mult": 2.0, "finisher": false, "desc": "First 4 cards dealt are drawn face-down."},
	{"id": "the_wall", "name": "The Wall", "mult": 4.0, "finisher": false, "desc": "Extra large Blind (4X base score)."},
	{"id": "the_wheel", "name": "The Wheel", "mult": 2.0, "finisher": false, "desc": "1 in 4 cards get drawn face-down."},
	{"id": "the_arm", "name": "The Arm", "mult": 2.0, "finisher": false, "desc": "Decrease level of played Set type by 1 (min 1)."},
	{"id": "the_crimson_curse", "name": "The Crimson", "mult": 2.0, "finisher": false, "desc": "All Red cards are debuffed."},
	{"id": "the_emerald_curse", "name": "The Emerald", "mult": 2.0, "finisher": false, "desc": "All Green cards are debuffed."},
	{"id": "the_violet_curse", "name": "The Violet", "mult": 2.0, "finisher": false, "desc": "All Purple cards are debuffed."},
	{"id": "the_shard", "name": "The Shard", "mult": 2.0, "finisher": false, "desc": "All Diamond cards are debuffed."},
	{"id": "the_stripe", "name": "The Stripe", "mult": 2.0, "finisher": false, "desc": "All Striped cards are debuffed."},
	{"id": "the_water", "name": "The Water", "mult": 2.0, "finisher": false, "desc": "Start with 0 Discards."},
	{"id": "the_manacle", "name": "The Manacle", "mult": 2.0, "finisher": false, "desc": "-2 Board Size."},
	{"id": "the_eye", "name": "The Eye", "mult": 2.0, "finisher": false, "desc": "No repeat Set Hand Types this round."},
	{"id": "the_mouth", "name": "The Mouth", "mult": 2.0, "finisher": false, "desc": "Play only 1 Set Hand Type this round."},
	{"id": "the_flint", "name": "The Flint", "mult": 2.0, "finisher": false, "desc": "Base Chips and Mult are halved."},
	{"id": "the_needle", "name": "The Needle", "mult": 1.0, "finisher": false, "desc": "Play only 1 Hand."},
	{"id": "the_tooth", "name": "The Tooth", "mult": 2.0, "finisher": false, "desc": "Lose $1 per card played."},

	# Ante 8 Finisher Boss Blinds
	{"id": "amber_acorn", "name": "Amber Acorn", "mult": 2.5, "finisher": true, "desc": "Flips and shuffles all Joker cards."},
	{"id": "verdant_leaf", "name": "Verdant Leaf", "mult": 2.5, "finisher": true, "desc": "All Set cards debuffed until 1 Joker is sold."},
	{"id": "violet_vessel", "name": "Violet Vessel", "mult": 6.0, "finisher": true, "desc": "Very large Blind (6X base score)."},
	{"id": "crimson_heart", "name": "Crimson Heart", "mult": 2.5, "finisher": true, "desc": "One random Joker disabled every Hand."},
]

# =============================================================================
# 16 SKIP TAGS
# =============================================================================
const SKIP_TAGS = [
	{"id": "uncommon", "name": "Uncommon Tag", "color": Color(0.22, 0.76, 0.45), "desc": "Next shop has a free Uncommon Joker."},
	{"id": "rare", "name": "Rare Tag", "color": Color(0.95, 0.30, 0.30), "desc": "Next shop has a free Rare Joker."},
	{"id": "foil", "name": "Foil Tag", "color": Color(0.32, 0.76, 0.98), "desc": "Next base shop Joker becomes Foil and free."},
	{"id": "holo", "name": "Holo Tag", "color": Color(0.96, 0.38, 0.72), "desc": "Next base shop Joker becomes Holographic and free."},
	{"id": "poly", "name": "Polychrome Tag", "color": Color(0.84, 0.42, 0.98), "desc": "Next base shop Joker becomes Polychrome and free."},
	{"id": "negative", "name": "Negative Tag", "color": Color(0.45, 0.25, 0.75), "desc": "Next base shop Joker becomes Negative and free."},
	{"id": "investment", "name": "Investment Tag", "color": Color(0.98, 0.76, 0.16), "desc": "Gain $25 after defeating the Boss Blind."},
	{"id": "economy", "name": "Economy Tag", "color": Color(0.96, 0.68, 0.18), "desc": "Doubles your money (Max +$40)."},
	{"id": "coupon", "name": "Coupon Tag", "color": Color(0.28, 0.62, 0.96), "desc": "Initial cards and packs in next shop are $0."},
	{"id": "d6", "name": "D6 Tag", "color": Color(0.36, 0.80, 0.56), "desc": "Rerolls in next shop start at $0."},
	{"id": "juggle", "name": "Juggle Tag", "color": Color(0.92, 0.52, 0.22), "desc": "+3 Board Size next round."},
	{"id": "charm", "name": "Charm Tag", "color": Color(0.68, 0.34, 0.96), "desc": "Gain 2 random Tarot cards."},
	{"id": "meteor", "name": "Meteor Tag", "color": Color(0.24, 0.58, 0.98), "desc": "Gain 2 random Planet cards."},
	{"id": "buffoon", "name": "Buffoon Tag", "color": Color(0.95, 0.32, 0.32), "desc": "Gain a free random Joker (if room)."},
	{"id": "ethereal", "name": "Ethereal Tag", "color": Color(0.36, 0.84, 0.92), "desc": "Gain a random Spectral card."},
	{"id": "orbital", "name": "Orbital Tag", "color": Color(0.46, 0.56, 0.98), "desc": "Upgrades a random Set Hand Type by 3 levels."},
]

const ANTE_BASE_SCORES = [0, 300, 800, 2000, 5000, 11000, 22000, 40000, 65000]

static func get_ante_base_score(ante: int, stake_idx: int) -> int:
	var base := 300.0
	if ante <= 8 and ante >= 1:
		base = float(ANTE_BASE_SCORES[ante])
	else:
		base = 65000.0 * pow(2.15, float(ante - 8))
	if stake_idx >= 2: # Green Stake
		base *= 1.25
	if stake_idx >= 5: # Purple Stake
		base *= 1.35
	return int(round(base / 10.0) * 10.0)

static func get_joker(id: String) -> Dictionary:
	for j in JOKERS:
		if j["id"] == id:
			return j
	return {}

static func get_tarot(id: String) -> Dictionary:
	for t in TAROTS:
		if t["id"] == id:
			return t
	return {}

static func get_planet(id: String) -> Dictionary:
	for p in PLANETS:
		if p["id"] == id:
			return p
	return {}

static func get_spectral(id: String) -> Dictionary:
	for s in SPECTRALS:
		if s["id"] == id:
			return s
	return {}

static func get_consumable(id: String) -> Dictionary:
	var t := get_tarot(id)
	if not t.is_empty():
		return t
	var p := get_planet(id)
	if not p.is_empty():
		return p
	return get_spectral(id)

static func get_voucher(id: String) -> Dictionary:
	for v in VOUCHERS:
		if v["id"] == id:
			return v
	return {}

static func get_pack(id: String) -> Dictionary:
	for pk in BOOSTER_PACKS:
		if pk["id"] == id:
			return pk
	return {}

static func get_boss(id: String) -> Dictionary:
	for b in BOSS_BLINDS:
		if b["id"] == id:
			return b
	return {}

static func get_tag(id: String) -> Dictionary:
	for tg in SKIP_TAGS:
		if tg["id"] == id:
			return tg
	return {}

static func get_hand_def(id: String) -> Dictionary:
	for h in HAND_TYPES:
		if h["id"] == id:
			return h
	return HAND_TYPES[HAND_TYPES.size() - 1]

static func get_deck(id: String) -> Dictionary:
	for d in DECKS:
		if d["id"] == id:
			return d
	return DECKS[0]

static func get_stake_def(idx: int) -> Dictionary:
	return STAKES[clampi(idx, 0, STAKES.size() - 1)]

static func get_highest_beaten_stake(deck_wins: Dictionary, did: String) -> int:
	var arr: Array = deck_wins.get(did, [])
	var best := -1
	for item in arr:
		if typeof(item) == TYPE_STRING:
			for i in range(STAKES.size()):
				if STAKES[i]["id"] == item and i > best:
					best = i
		else:
			var idx := int(item)
			if idx > best:
				best = idx
	return best

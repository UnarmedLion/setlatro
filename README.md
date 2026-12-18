# Setlatro

A Balatro-inspired roguelike Set deckbuilder built for Android in Godot 4.7 (GL Compatibility).

## Features
- **81-card Set Deck** with 4 attributes (Count 1–3, Diamond/Oval/Squiggle, Red/Green/Purple, Solid/Striped/Open)
- **10 Levelable Set Hand Types** (Clone Set, Grand Trio, Pure Chaos, Chromatic Trio, Morph Trio, Shade Trio, Count Trio, Dual Match, Triple Match, Fuzzy Set)
- **56 Jokers** (Common, Uncommon, Rare, Legendary) including rule-benders like *Fuzzy Logic*, *Smeared Ink*, *Prism Lens*, and *Splash*
- **22 Tarots, 10 Planets, 16 Spectrals, 24 Vouchers, 9 Booster Packs, 22 Boss Blinds, 16 Skip Tags**
- **12 Selectable Decks & 8 Stakes** plus **Endless Mode** after Ante 8
- Procedural Balatro swirl/CRT/edition shaders, procedural PCM audio + Android haptics, and persistent save/profile

## Build Android APK
```bash
python setlatro/build_apk.py
```
Outputs signed `setlatro/Setlatro-Android.apk`.

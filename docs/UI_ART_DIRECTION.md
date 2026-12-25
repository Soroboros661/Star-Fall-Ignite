# UI art direction and acceptance criteria

The user explicitly requires detailed, animated, non-basic UI. Existing Godot default controls are temporary prototypes, not acceptable final presentation.

## Visual language
Original science-fantasy interface combining ornate metallic filigree, layered translucent panels, astral motifs, luminous accents, textured surfaces, strong typography and region-specific variations. Maintain legibility and visual hierarchy. No copying reference games' interfaces.

## Screens
Title and save selection, HUD, inventory and equipment, character inspection with animated portraits and outfit previews, party formation, combat command and targeting UI, dialogue and relationship screens, map and journal, farming and property management, merchant and crafting, settings. Include rarity frames, item illustrations, stat comparisons, contextual tooltips, relationship indicators and clear focus states.

## Motion
Use reusable Godot Tween/AnimationPlayer transitions: staggered panel reveals, selection highlights, focus movement, tab transitions, animated gauges, damage and healing feedback, reward reveals, subtle ambient particles and portrait reactions. Proposed durations 120–300ms for ordinary navigation, longer for major reveals; allow skipping and reduced motion. Never delay essential input or obscure combat information.

## Mobile and controller
Responsive landscape layouts, safe areas, readable text, large touch targets, complete controller focus navigation, input-specific prompts, scalable effects and UI size. Offline operation. Target smooth 60 FPS on capable devices with reduced effects tier.

## Acceptance
Replace placeholder default controls before production release. Validate every screen with touch and controller, multiple aspect ratios, reduced motion, and real Android performance. Original UI assets and actual animation implementation remain pending.

# Changelog

[简体中文](CHANGELOG.md) · [English README](docs/readme/README.en.md)

[Release notes for 1.10.0 and later](https://github.com/SiRanOvO/TinkerlandsJustEnoughItems/releases)

## 1.9.7

[1.9.7 release notes](https://github.com/SiRanOvO/TinkerlandsJustEnoughItems/releases/tag/v1.9.7)

## 1.9.6

[1.9.6 release notes](https://github.com/SiRanOvO/TinkerlandsJustEnoughItems/releases/tag/v1.9.6)

## 1.9.5

- Index ordinary item names directly while preserving reforge and monster-name expansion. Skip redundant classification and description allocations without changing search results, first-frame content, or cache formats.

## 1.9.4 (local candidate)

- Validate bundled relationship ordinals when building the ZIP, then bind them in place after block verification. Bound each batch by link count; first-frame content, user cache formats, and cache validation are unchanged.

## 1.9.3 (local candidate)

- Put the requested recipe, use, or acquisition method first. Align the station with the recipe flow and keep tags and descriptions underneath.
- Keep the existing source groups and scrolling, with verified drop rates next to the relevant source. Use separate selection and hover cues in the sidebar without changing search, ingredient links, or Escape behavior.
- Reduce peak private memory during a cold world load while keeping recipes, uses, and acquisitions available on the first detail frame.

## 1.9.2 (local candidate)

- Skip irrelevant rows in exclusion queries, including mixed OR searches. Ordering, exact ID matching, manual hiding, and external search results are unchanged.
- Reuse the current settings geometry. When the inventory is closed and no pause or gesture needs to be handed back, skip the native modal scan.
- Reuse parsed catalog links and search-build scratch space, and bound cold-build allocations. Existing caches remain readable, and the first detail frame still shows the complete recipe or sources.

## 1.9.1

- Similar packaged catalog indexes share a full base block and store only byte differences. Existing index combinations and user cache formats are preserved.
- Added verified ModList, PointShop, and SiRan’s QoL catalog snapshots. Title-screen and first-world signatures are checked separately; unrecognized data still uses the complete live build.

## 1.9.0

- **Added verified sources for items that previously had neither a recipe nor an acquisition entry.** For example, the Day and Night Island Librarians sell Dictionary #10 and #20 respectively, and the Royal Jelly Offering can be collected by interacting with its cradle on Hive Island's second underground level.
- **Added more source types:** max-amity gifts and trades, island checklist rewards, regional monster drops, world interactions, fishing junk, and failed cooking results. Craftable items can also show alternative sources, and Summoner trades list the soul needed to unlock them.
- Item descriptions now appear directly in the details panel. Equipment without a native description shows the applicable verified base stats.
- Moved unobtainable world stations and prerelease items to the developer catalog. Removed the three legacy colored woods from catalog search and stopped listing the retired Mystic Map recipe. Native items and ingredient lists are unchanged.

## 1.8.0

- Updated for the stable release of Tinkerlands with faster first-time search and lower memory use. In a cold-start test, the Copper Helmet was searchable about 0.7 seconds after entering the world, and its full recipe appeared on the first frame after clicking.
- Hover over items in your backpack, hotbar, or a chest and press R for recipes or U for uses. Details show searchable tags and known drop rates. The item list has an adjustable column count.
- In single-player, search for a dish with the Cooking Pot open and click + to fill its ingredient slots from your backpack. With a compatible Storage crafting unit open, + selects the displayed recipe there.

## 1.7.5

- Wrap item-list and recipe pages. Close JEI settings with the native inventory shortcut, or with the native inventory button while the world is running.
- Improve recipe and source readability: align ingredient names and quantities, enlarge the Transmutation Cube grid, counts, and frame, and fix acquisition labels.
- Collapse acquisition groups by default, without counts, page controls, or a scrollbar. Source-only panels open centered with room for details; recipe panels show the collapsed group below the recipe and scroll without growing taller.
- Add verified scripted sources, including 26 Summoner shop items unlocked by using boss souls. Existing recipes and drops remain; items without a verified source show an explicit notice.
- Use the native recipe blueprint badge. Generated vanilla blueprints with no verified acquisition appear only in developer mode.
- Use Simplified Chinese mod text and fonts in both Chinese game locales while retaining native names.

## 1.7.4

- Fix text measurement with dynamic native fonts, preventing blank or flickering settings panels and queued Scribble font errors after leaving a world.
- Keep the backdrop under the left item list only while the world runs. Preserve the original brightness elsewhere and retain native auto-pause shading.

## 1.7.3

- Reuse acquisition groups and reduce repeated layout and text measurements to make open detail panels cheaper to draw.
- Fixed the sidebar draw order in the live game. While the world runs, the backing dims terrain, chests, furniture, and torches behind the item list. The native health and mana bars and JEI icons remain clear. During auto-pause, the game's own dimming covers both sides evenly.
- Item details and settings use a deeper purple sampled from the cooking panel frame.

## 1.7.2

- The backing covers the full left column and uses the same color and opacity with auto-pause on or off. The game's health, mana, and stamina indicators draw above it.
- Reuse the current page of item icons to reduce per-frame rendering work while the inventory is open.

## 1.7.1

- Item details and settings now open centered above the inventory with a dark frame, full gold corners, and light text in the game's native font. Press Esc to close either panel.
- The item list keeps a dark backing when auto-pause is off and uses slightly smaller icons for clearer spacing.

## 1.7.0

- Redesigned item details and settings with native wooden frames and item slots. Transmutation recipes use the game's cube artwork. The sidebar has larger icons and keeps its backing when auto-pause is off.
- Settings now show auto-pause, key bindings, and developer mode. Crafting quantities follow ingredient names, and transmutation results show their names on hover.
- The catalog deduplicates native IDs, marks recipe blueprints with a scroll, and hides explicitly labeled work-in-progress items from the regular list. Duplicate sources for the same chest type are merged.
- Borderless window preparation for input methods now happens during startup, avoiding a window mode change on the first inventory opening.
- Finished the frame edges and removed heavy outlines from labels on light panels. Long English titles and ingredient names wrap onto additional lines.

## 1.6.0

- Added individual recipe blueprints. You can look up how to obtain a blueprint and which recipe it unlocks. Cheat mode creates the blueprint using the game's recipe ID. Dictionary 10 and Dictionary 20 now appear in the regular item list.
- Added Chinese and English item tags and exact item ID search in developer mode. Reforge scrolls now show their specific affixes.
- The `Ctrl+O` visibility toggle now remembers its state. With both developer and cheat modes enabled, you can obtain hidden items that the game can generate.
- Fixed a movement issue when the cursor was over JEI and an auto-pause issue after opening the game's Codex.

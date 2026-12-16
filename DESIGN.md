# Design notes

## Pillars

1. **Explore a familiar place that slowly turns unfamiliar.** The rooms stay small and readable; changes in props, sound, and light carry the horror.
2. **Every item answers a story question.** The player collects only objects tied to memory, family, and the ritual.
3. **The player can always understand the next useful action.** The upper-left objective, journal, and contextual F prompt reinforce each other.

## Play loop

Look around → notice a changed or interactable object → inspect it with F → add an item or clue → update the objective and journal → use an item or return to a room → reveal a new story detail.

## Menus and controls

- Title: continue, new game, sound toggle, save and return, about/open-source information, quit.
- Pause: Esc returns to the title menu after saving; Continue restores the last room, player view, objective, clues, and inventory.
- F: interact with the object under the center reticle.
- Tab: open the six-slot inventory; select an item to inspect it or hold it for use.
- N: open the journal.
- Esc: close a modal first, then pause.

## Short-story sequence

- **Front hall:** find the brass key under the offering table; inspect the guardian's note.
- **Old bedroom:** unlock the side room, find the red thread, then return after reading the family names in the mirror.
- **Main shrine:** find the family letter, return to the guardian and say the mother's name, then knock three times.
- **Offering ritual:** tie the three bowls with the red thread; offer eldest, second child, and youngest in that order.
- **Ending:** the door opens as the rain stops; the paper figures have turned around.

## Open-source boundary

The code is MIT licensed. Original and third-party asset licenses are recorded separately in `ASSET_LICENSES.md`. The user-provided character art, if any, is not included in a public build unless redistribution permission is confirmed.

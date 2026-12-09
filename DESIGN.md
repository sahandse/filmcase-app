# Filmcase Design System

## Direction
Persian-first cinematic catalogue, not a generic dashboard. Artwork is the visual priority. Use the existing Filmcase mobile screenshots as the primary reference, with a separate remote-first TV layout. Avoid decorative gradients, excessive pills, nested cards, gratuitous shadows and invented statistics. Keep meaningful gradients only behind artwork or playback controls.

## Tokens
| Role | Mobile | TV |
| --- | --- | --- |
| Canvas | #0C0C0C | #181818 catalog |
| Surface | #171717 | #222222 |
| Border | #292929 | #30343E |
| Primary | #FF8A00 | #4855A3 |
| Focus outline | #FF8A00 | #5664B5 |
| Main text | #F4F4F6 | #F4F4F6 |
| Secondary text | #AAAAAA | #B8B8C2 |
| Rating | #F5C518 | #F5C518 |
| On orange | #000000 | n/a |

Use orange for primary actions and selected state, not every icon. Rating gold is reserved for ratings. Use labels/icons alongside color. Maintain contrast of 4.5:1 for ordinary text and 3:1 for large text and meaningful control outlines.
Font: bundled Vazirmatn, no remote font dependency. RTL by default; numeric timeline, verification codes and email may use LTR. Display 26/800, page title 20/800, section 17/700, body 14/400, metadata 12/500. Body line height around 1.6 for Persian prose. Respect text scaling; avoid fixed text heights.

## Geometry and behavior
Spacing scale 4, 8, 12, 16, 20, 24, 32 logical px. Mobile edge inset 16. Card radius 16–18; inputs 14–18; artwork radius 12–16. Primary buttons minimum 48 logical px high; interactive targets at least 48 by 48. TV focus has explicit visible outline and scroll-to-visible; remote arrows and select must work without touch. Reduce animation when system requests reduced motion. Prefer short 120–200ms feedback. No unnecessary autoplay or ornamental animation.

## Screen rules
- Home: compact featured hero with readable gradient, real content rails, continue watching only when data exists; cinema links and minimal navigation. Do not duplicate the same artwork unnecessarily.
- Catalogue/search: two portrait columns on phones, more on wide layouts; 2:3 poster with rating/year only if known; real metadata badges; lazy grids. Filters must be discoverable and clearable. Local filters must identify loaded-page scope.
- Details: backdrop, title and original title, primary play action, secondary download only when permitted, useful real metadata, readable synopsis. No placeholder related titles.
- Episodes: selectable seasons and versions, count episodes rather than stream links; accessible play/download actions. Batch download confirms quality and uses existing queue.
- Player: black canvas, controls on demand, captions above controls, clear focus and progress. Keep TV controls separate.
- Library/profile/settings: flat grouped rows; show meaningful empty and error states with recovery. Do not display sensitive URLs or raw IDs.
- TV: right-side rail, landscape hero, horizontal poster rows; use logical constraints rather than physical resolution. No download action; retain easy login and its actual API.
- Advertising: one eligible home slot only, labeled, never interrupt playback or family mode. No changes to eligibility, safety or account policies from design work.

## Acceptance checklist
Read PRODUCT.md and this file before changes. Inspect existing Flutter source before editing; build on shared components and avoid extra runtime packages for design. Compare real screenshots at 320, 360, 393, 600 logical widths and landscape; TV at compact and wide logical sizes. Test large text, RTL, focus traversal, empty/loading/error, keyboard, image failure and reduced motion. Run flutter analyze and flutter test; a green build is not visual approval. No demo data in production. Do not claim device screenshots or benchmarks that were not captured.
Known gaps: device screenshots, accessibility measurements and backend runtime verification are pending. Web/admin are separate codebases; this repository only implements Flutter.

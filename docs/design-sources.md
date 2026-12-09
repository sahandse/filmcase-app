# Design references and review workflow

The project uses original Filmcase tokens and components. These upstream repositories are development references, not runtime dependencies. No upstream skill is installed by this commit.

## Sources
- https://github.com/voltagent/awesome-design-md — design system reference collection.
- https://github.com/VoltAgent/design-md — role-based tokens, component rules, responsive behavior and known gaps.
- https://github.com/MarcBender-git/awesome-design — additional design system references.
- https://github.com/Digiflex-solution/awesome-design-md — additional website design references.
- https://github.com/ifuryst/design.md — design documentation extraction and previews; use its website analysis process for future web work, not as a native app dependency.
- https://github.com/nextlevelbuilder/ui-ux-pro-max-skill and https://uupm.cc — Flutter-specific design guidance, accessibility, layout and performance.
- https://github.com/leonxlnx/taste-skill and https://tasteskill.dev — art direction, reference-led design and avoiding generic layouts; adapt web-oriented checks to native screenshots.
- https://github.com/pbakaus/impeccable — product/design context, native critique and audit.
- https://github.com/shocknawe/ui-lab — reference library and iterative prototype selection; web-oriented, use the method rather than HTML output for Flutter.
- https://github.com/maxbogo/awesome-ai-tools-for-ui — discovery directory, evaluate new tools individually.

## Process
1. Define the user task and platform from PRODUCT.md.
2. Compare the user's reference screenshots against existing code/screenshots. Record source and permission for any additional reference asset.
3. Choose a coherent layout, not a collage of competing themes. Prototype alternative layouts only when needed.
4. Implement using DESIGN.md and Flutter theme/shared components. Keep real data, privacy, accessibility and parental controls intact.
5. Review visual hierarchy, spacing, contrast, RTL, text scaling, touch targets, remote focus, states and performance. Rank blockers P0, major usability P1, ordinary issues P2, polish P3.
6. Run automated tests and capture device screenshots before claiming visual parity. Document untested states.
7. Update DESIGN.md only when a deliberate design decision changes.

Third-party tool installation is optional and separate from the app build. Review upstream license, version and scripts before installing into a coding environment. Never bundle tools or their sample assets in the APK.

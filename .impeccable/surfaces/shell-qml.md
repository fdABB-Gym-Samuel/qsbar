---
version: 1
slug: "shell-qml"
primary_target: "shell.qml"
related_targets: ["modules/Bar.qml","modules/DashboardGrid.qml"]
---

# Surface: bar, dashboard and popups (whole shell)

Scope: every surface of qsbar (top bar, empty-workspace dashboard, detail popups) and the shared components plugins use. Mode: operate. Audience and job: PRODUCT.md. Constraints: colours come only from the theme's palette slots (filled from the wallpaper by the user's system); dashboard on empty workspace and the plugin system remain; plugin API may break.

## Direction contract

- **THESIS:** The shell is a station departure board: every reading sits in fixed flap cells on ruled rows, and the only colour that speaks is the state colour. It refuses the category default of rounded pastel pills each wearing its own accent.
- **OWN-WORLD:** Matte board frame (palette base) holding flap cells (palette crust) with a hairline seam and the letter in palette text; condensed caps (Barlow Condensed) letterspaced for labels, flap figures for values; rules in surface0; state: attention = palette yellow (row letters and a lit lamp), alarm = palette red, off = surface2 printed in place. Icons from the Nerd Font, dim until a state lights them.
- **STORY:** The user glances at the bar and reads every value in the same cell grammar; anything needing them is the one amber item. On an empty workspace the bar morphs into the board: a big flap clock and one ruled row per item, lamp, name, flaps, meter, status. Clicking any cell or row opens its popup with standard controls (buttons, slider, device list) in board type.
- **FIRST VIEWPORT:** Bar: 36px board strip at the top edge with margins, clock flaps centred, item cells right, plugin cells left. Dashboard: a single framed board (~600x470) centred: clock flaps 4 cells high-scale with date/week right, then rows CPU, MEMORY, NETWORK, BLUETOOTH, VOLUME, MICROPHONE, BATTERY; plugin tiles take grid regions inside the same frame.
- **FORM:** Challenger fused with product: catalog world signals-instruments-split-flap-concourse (competitive challenger, chosen by user over the assigned direction); seed:97425c54118c292e. Signature move: values change by a flap flip, only on change, per changed character.
- **FINISH:** "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"

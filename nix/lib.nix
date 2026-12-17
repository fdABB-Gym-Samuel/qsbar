# Pure Nix side of the bar's configuration: defaults, validation and the
# runtime JSON the bar reads (CATPPUCCIN_BAR_CONFIG). Tested by nix/tests.nix.
{ lib }:
let
  defaults = lib.importJSON ../defaults.json;

  builtinKinds = lib.mapAttrs (_: v: { bar = v ? bar; tile = v ? tile; })
    (lib.importJSON ../builtins.json);

  pluginMeta = pkg:
    pkg.passthru.catppuccinBarPlugin or (throw
      "catppuccin-bar: package ${pkg.name or "<unnamed>"} is not a bar plugin (no passthru.catppuccinBarPlugin)");

  pick = a: b: if a == null then b else a;

  # "anki/streak" -> { id = "anki"; name = "streak"; slash = true; }
  splitRef = ref:
    let parts = lib.splitString "/" ref;
    in {
      id = builtins.head parts;
      name = if builtins.length parts > 1 then lib.concatStringsSep "/" (builtins.tail parts) else "default";
      slash = builtins.length parts > 1;
    };

  # Cells ("col,row") covered by a geometry.
  cells = g:
    if g.w < 1 || g.h < 1 then [ ]
    else lib.concatMap (c: map (r: "${toString c},${toString r}") (lib.range g.row (g.row + g.h - 1)))
      (lib.range g.col (g.col + g.w - 1));

  overlaps = a: b: lib.intersectLists (cells a) (cells b) != [ ];

  inBounds = d: g: g.col >= 0 && g.row >= 0 && g.col + g.w <= d.columns && g.row + g.h <= d.rows;

  # The geometry a tile takes while its ifHidden tile is hidden.
  altGeometry = tile:
    let a = tile.ifHidden; in {
      col = pick (a.col or null) tile.col;
      row = pick (a.row or null) tile.row;
      w = pick (a.w or null) tile.w;
      h = pick (a.h or null) tile.h;
    };

  hasIfHidden = tile: (tile.ifHidden or null) != null;

  dupes = xs: lib.unique (lib.filter (x: lib.count (y: y == x) xs > 1) xs);

  # Index pairs (i < j) of a list.
  pairs = xs:
    let n = builtins.length xs; in
    lib.concatMap (i: map (j: { a = builtins.elemAt xs i; b = builtins.elemAt xs j; }) (lib.range (i + 1) (n - 1)))
      (lib.range 0 (n - 1));

  validate = args@{ bar, dashboard, plugins, ... }:
    let
      metas = map (p: pluginMeta p.package) plugins;
      ids = map (m: m.id) metas;
      metaById = id: lib.findFirst (m: m.id == id) null metas;

      pluginErrors =
        map (id: ''catppuccin-bar: plugin id "${id}" is invalid (use lowercase letters, digits and "-")'')
          (lib.filter (id: builtins.match "[a-z0-9-]+" id == null) ids)
        ++ map (id: ''catppuccin-bar: duplicate plugin id "${id}"'') (dupes ids)
        ++ map (id: ''catppuccin-bar: plugin id "${id}" collides with built-in "${id}"'')
          (lib.filter (id: builtinKinds ? ${id}) (lib.unique ids));

      # Problems with one reference used as `kind` ("bar" | "tile"), or null.
      refError = where: kind: ref:
        let
          r = splitRef ref;
          kindName = if kind == "bar" then "bar item" else "tile";
          isBuiltin = !r.slash && builtinKinds ? ${r.id};
          meta = metaById r.id;
          table = if kind == "bar" then meta.barItems or { } else meta.tiles or { };
        in
        if isBuiltin then
          (if builtinKinds.${r.id}.${kind} then null
          else ''catppuccin-bar: ${where}: "${ref}" has no ${kindName}'')
        else if meta == null then
          ''catppuccin-bar: ${where}: unknown item "${ref}" (not a built-in or a configured plugin)''
        else if table ? ${r.name} then null
        else ''catppuccin-bar: ${where}: "${ref}" has no ${kindName}'';

      sectionErrors = lib.concatMap
        (section:
          let refs = bar.${section} or [ ]; where = "bar.${section}"; in
          lib.filter (e: e != null) (map (refError where "bar") refs)
          ++ map (ref: ''catppuccin-bar: ${where}: "${ref}" appears twice'') (dupes refs))
        [ "left" "center" "right" ];

      tiles = dashboard.tiles or [ ];
      tileIds = map (t: t.id) tiles;
      sane = t: t.w >= 1 && t.h >= 1 && inBounds dashboard t;

      tileErrors =
        lib.filter (e: e != null) (map (t: refError "dashboard" "tile" t.id) tiles)
        ++ map (id: ''catppuccin-bar: dashboard: tile "${id}" appears twice'') (dupes tileIds)
        ++ lib.concatMap
          (t:
            if t.w < 1 || t.h < 1 then [ ''catppuccin-bar: dashboard: tile "${t.id}" has a zero or negative span (w = ${toString t.w}, h = ${toString t.h})'' ]
            else if !(inBounds dashboard t) then [ ''catppuccin-bar: dashboard: tile "${t.id}" is out of bounds (col ${toString t.col} + w ${toString t.w} > ${toString dashboard.columns} columns, or row ${toString t.row} + h ${toString t.h} > ${toString dashboard.rows} rows)'' ]
            else [ ])
          tiles
        ++ map (p: ''catppuccin-bar: dashboard: tiles "${p.a.id}" and "${p.b.id}" overlap'')
          (lib.filter (p: sane p.a && sane p.b && overlaps p.a p.b) (pairs tiles));

      ifHiddenErrors = lib.concatMap
        (t:
          let
            target = t.ifHidden.tile;
            g = altGeometry t;
            others = lib.filter (o: o.id != t.id && o.id != target && sane o) tiles;
            pre = ''catppuccin-bar: dashboard: tile "${t.id}": ifHidden'';
          in
          if !(builtins.elem target tileIds) then [ ''${pre} names "${target}", which is not in the dashboard'' ]
          else if g.w < 1 || g.h < 1 || !(inBounds dashboard g) then [ "${pre} geometry is out of bounds" ]
          else map (o: ''${pre} geometry overlaps "${o.id}"'') (lib.filter (overlaps g) others))
        (lib.filter hasIfHidden tiles);

      # A shared panel is framed by its members' bounding box: nothing else may sit inside.
      panelNames = lib.unique (lib.filter (n: n != null) (map (t: t.panel or null) tiles));
      panelErrors = lib.concatMap
        (name:
          let
            members = lib.filter (t: (t.panel or null) == name) tiles;
            box = rec {
              col = lib.foldl' lib.min 1000000 (map (t: t.col) members);
              row = lib.foldl' lib.min 1000000 (map (t: t.row) members);
              w = lib.foldl' lib.max 0 (map (t: t.col + t.w) members) - col;
              h = lib.foldl' lib.max 0 (map (t: t.row + t.h) members) - row;
            };
            intruders = lib.filter (o: (o.panel or null) != name && sane o && overlaps box o) tiles;
          in
          map (o: ''catppuccin-bar: dashboard: tile "${o.id}" sits inside panel "${name}" (from col ${toString box.col}, row ${toString box.row}, ${toString box.w}x${toString box.h}) but is not in it'') intruders)
        panelNames;
    in
    pluginErrors ++ sectionErrors ++ tileErrors ++ ifHiddenErrors ++ panelErrors ++ themeErrors (args.theme or { });

  # Problems with a `theme` attrset ({ colors = { <name> = "#rrggbb"; … }; font = "…"; }).
  themeErrors = theme:
    let
      known = builtins.attrNames defaults.theme.colors;
      colors = theme.colors or { };
      isColor = v: builtins.isString v && builtins.match "#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?" v != null;
      names = builtins.attrNames colors;
    in
    map (n: ''catppuccin-bar: theme.colors: unknown colour "${n}" (known: ${lib.concatStringsSep " " known})'')
      (lib.filter (n: !(builtins.elem n known)) names)
    ++ map (n: ''catppuccin-bar: theme.colors.${n} = "${toString colors.${n}}" is not a colour (use "#rrggbb" or "#rrggbbaa")'')
      (lib.filter (n: builtins.elem n known && !(isColor colors.${n})) names)
    ++ lib.optional ((theme.font or null) != null && !(builtins.isString theme.font))
      "catppuccin-bar: theme.font must be a font family name";

  mkRuntimeConfig = args@{ bar, dashboard, plugins, ... }: {
    inherit bar dashboard;
    theme = lib.filterAttrs (_: v: v != null) (args.theme or { });
    plugins = map
      (p:
        let
          m = pluginMeta p.package;
          base = "${p.package}/lib/qt-6/qml/${m.qmlModule}";
          abs = lib.mapAttrs (_: f: "${base}/${f}");
        in
        {
          inherit (m) id;
          settings = p.settings or { };
          barItems = abs (m.barItems or { });
          tiles = abs (m.tiles or { });
          root = if (m.root or null) == null then null else "${base}/${m.root}";
        })
      plugins;
  };
in
{
  inherit defaults builtinKinds pluginMeta validate mkRuntimeConfig;
}

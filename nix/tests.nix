# Tests for nix/lib.nix, run by `checks.<system>.nix-lib`.
# Returns lib.runTests' list of failures (empty = all pass).
{ lib, barLib }:
let
  inherit (barLib) defaults validate mkRuntimeConfig;

  fakePlugin = id: meta: {
    name = "fake-${id}";
    outPath = "/nix/store/fake-${id}";
    passthru.catppuccinBarPlugin = { inherit id; qmlModule = "Mod"; } // meta;
  };

  cfg = overrides: lib.recursiveUpdate
    { inherit (defaults) bar dashboard; plugins = [ ]; }
    overrides;

  withTiles = tiles: cfg { dashboard.tiles = tiles; };

  # Exactly one error, containing every given substring.
  oneError = substrings: errors:
    builtins.length errors == 1
    && lib.all (s: lib.hasInfix s (builtins.head errors)) substrings;

  t = id: col: row: w: h: { inherit id col row w h; };
in
lib.runTests {
  testDefaultsValid = {
    expr = validate (cfg { });
    expected = [ ];
  };

  testOverlap = {
    expr = oneError [ "overlap" "cpu" "memory" ]
      (validate (withTiles [ (t "cpu" 0 0 2 2) (t "memory" 1 1 2 2) ]));
    expected = true;
  };

  testOutOfBounds = {
    expr = oneError [ "out of bounds" "cpu" ]
      (validate (withTiles [ (t "cpu" 10 0 4 1) ]));
    expected = true;
  };

  testZeroSpan = {
    expr = oneError [ "span" "cpu" ]
      (validate (withTiles [ (t "cpu" 0 0 0 1) ]));
    expected = true;
  };

  testUnknownRef = {
    expr = oneError [ ''unknown item "nope"'' ]
      (validate (cfg { bar.right = [ "nope" ]; }));
    expected = true;
  };

  testWrongKind = {
    expr = oneError [ "has no tile" "anki" ]
      (validate (cfg {
        plugins = [{ package = fakePlugin "anki" { barItems.default = "Pill.qml"; }; settings = { }; }];
        dashboard.tiles = [ (t "anki" 0 0 1 1) ];
      }));
    expected = true;
  };

  testDuplicatePluginId = {
    expr = oneError [ ''duplicate plugin id "x"'' ]
      (validate (cfg {
        plugins = [
          { package = fakePlugin "x" { }; settings = { }; }
          { package = fakePlugin "x" { }; settings = { }; }
        ];
      }));
    expected = true;
  };

  testPluginShadowsBuiltin = {
    expr = oneError [ "collides with built-in" "cpu" ]
      (validate (cfg { plugins = [{ package = fakePlugin "cpu" { }; settings = { }; }]; }));
    expected = true;
  };

  testBadPluginId = {
    expr = oneError [ "plugin id" "Bad_Id" ]
      (validate (cfg { plugins = [{ package = fakePlugin "Bad_Id" { }; settings = { }; }]; }));
    expected = true;
  };

  testDuplicateRefInSection = {
    expr = oneError [ "twice" "cpu" ]
      (validate (cfg { bar.right = [ "cpu" "cpu" ]; }));
    expected = true;
  };

  testDuplicateTile = {
    expr = builtins.any (lib.hasInfix "twice")
      (validate (withTiles [ (t "cpu" 0 0 1 1) (t "cpu" 2 2 1 1) ]));
    expected = true;
  };

  testIfHiddenUnknown = {
    expr = oneError [ "ifHidden" "nope" ]
      (validate (withTiles [ ((t "cpu" 0 0 1 1) // { ifHidden = { tile = "nope"; w = 2; }; }) ]));
    expected = true;
  };

  testIfHiddenOverlap = {
    expr = oneError [ "ifHidden" "network" ]
      (validate (withTiles [
        ((t "cpu" 0 0 2 1) // { ifHidden = { tile = "memory"; w = 6; }; })
        (t "memory" 2 0 2 1)
        (t "network" 4 0 2 1)
      ]));
    expected = true;
  };

  testIfHiddenOutOfBounds = {
    expr = oneError [ "ifHidden" "out of bounds" ]
      (validate (withTiles [
        ((t "cpu" 0 0 2 1) // { ifHidden = { tile = "memory"; w = 20; }; })
        (t "memory" 2 0 2 1)
      ]));
    expected = true;
  };

  testPanelOk = {
    expr = validate (withTiles [
      ((t "cpu" 0 0 4 1) // { panel = "sys"; })
      ((t "memory" 0 1 4 1) // { panel = "sys"; })
      (t "clock" 0 2 4 1)
    ]);
    expected = [ ];
  };

  testPanelIntruder = {
    expr = oneError [ "\"clock\" sits inside panel \"sys\"" ]
      (validate (withTiles [
        ((t "cpu" 0 0 2 1) // { panel = "sys"; })
        ((t "memory" 2 1 2 1) // { panel = "sys"; })
        (t "clock" 0 1 2 1)
      ]));
    expected = true;
  };

  testIfHiddenOk = {
    expr = validate (withTiles [
      ((t "volume" 0 7 6 3) // { ifHidden = { tile = "battery"; w = 12; }; })
      (t "battery" 6 7 6 3)
    ]);
    expected = [ ];
  };

  testRuntimeConfigPaths = {
    expr =
      let
        rc = mkRuntimeConfig (cfg {
          plugins = [{
            package = fakePlugin "anki" { barItems.default = "Pill.qml"; root = "Root.qml"; };
            settings = { decks = [ "A" ]; };
          }];
        });
        p = builtins.head rc.plugins;
      in
      {
        inherit (p) id settings tiles;
        bar = p.barItems.default;
        root = p.root;
        hasDashboard = rc ? dashboard && rc ? bar;
      };
    expected = {
      id = "anki";
      settings = { decks = [ "A" ]; };
      tiles = { };
      bar = "/nix/store/fake-anki/lib/qt-6/qml/Mod/Pill.qml";
      root = "/nix/store/fake-anki/lib/qt-6/qml/Mod/Root.qml";
      hasDashboard = true;
    };
  };

  testThemeOk = {
    expr = validate (cfg { theme = { colors.base = "#000000"; colors.text = "#ffffffcc"; font = "Iosevka"; }; });
    expected = [ ];
  };

  testThemeBadColor = {
    expr = oneError [ "theme.colors.base" "#12345" ] (validate (cfg { theme.colors.base = "#12345"; }));
    expected = true;
  };

  testThemeUnknownColor = {
    expr = oneError [ "theme.colors" "purple" ] (validate (cfg { theme.colors.purple = "#123456"; }));
    expected = true;
  };

  testRuntimeConfigTheme = {
    expr = (mkRuntimeConfig (cfg { theme.colors.base = "#000000"; })).theme.colors.base;
    expected = "#000000";
  };

  testRuntimeConfigNoRoot = {
    expr = (builtins.head (mkRuntimeConfig (cfg {
      plugins = [{ package = fakePlugin "p" { }; settings = { }; }];
    })).plugins).root;
    expected = null;
  };
}

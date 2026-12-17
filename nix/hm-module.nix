# Home Manager module: programs.catppuccinBar.
# Turns the layout and plugin options into a JSON file (nix/lib.nix
# mkRuntimeConfig) and wraps the bar so it reads it.
{ self, barLib }:
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.catppuccinBar;
  inherit (lib) mkOption types;
  d = barLib.defaults;

  refList = default: description: mkOption {
    type = types.listOf types.str;
    inherit default description;
  };

  geometry = {
    col = mkOption { type = types.ints.unsigned; description = "Left column (0-based)."; };
    row = mkOption { type = types.ints.unsigned; description = "Top row (0-based)."; };
    w = mkOption { type = types.int; description = "Width in columns."; };
    h = mkOption { type = types.int; description = "Height in rows."; };
  };

  optionalGeometry = lib.mapAttrs
    (_: o: mkOption { type = types.nullOr o.type; default = null; description = "${o.description} Omit to keep the tile's own."; })
    geometry;

  tileType = types.submodule {
    options = geometry // {
      id = mkOption {
        type = types.str;
        description = ''A built-in ("clock", "cpu", …), a plugin id, or "<plugin>/<name>".'';
      };
      panel = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Tiles with the same panel name share one frame (they must form a rectangle no other tile is inside); without one a tile gets its own.";
      };
      ifHidden = mkOption {
        type = types.nullOr (types.submodule {
          options = optionalGeometry // {
            tile = mkOption { type = types.str; description = "The tile whose hiding triggers this geometry."; };
          };
        });
        default = null;
        description = "Geometry to use while another tile is hidden (e.g. take over its space).";
      };
    };
  };

  pluginType = types.submodule {
    options = {
      package = mkOption {
        type = types.package;
        description = "A plugin package (one with passthru.catppuccinBarPlugin, e.g. built with catppuccin-bar.lib.mkPlugin).";
      };
      settings = mkOption {
        type = types.attrsOf types.anything;
        default = { };
        description = "Passed to the plugin's components as `settings` (as JSON).";
      };
    };
  };

  layout = { inherit (cfg) bar dashboard plugins theme; };

  # The config lives at a fixed path (not a store path), so a home-manager switch can
  # change it under the running bar, which watches it and reloads.
  configPath = "${config.xdg.configHome}/catppuccin-bar/config.json";

  runtimeConfig = pkgs.writeText "catppuccin-bar.json" (builtins.toJSON (barLib.mkRuntimeConfig layout));

  metas = map (p: barLib.pluginMeta p.package) cfg.plugins;

  # Qt modules plugins need: a name ("qtmultimedia") comes from the nixpkgs the bar's Quickshell is built
  # with (one Qt in the process: a module from another Qt build can't load, or crashes the bar); a package
  # is used as given.
  barQt = self.inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.qt6;
  qtModules = lib.unique (map (q: if builtins.isString q then barQt.${q} else q)
    (lib.concatMap (m: m.qtModules or [ ]) metas));

  finalPackage = pkgs.symlinkJoin {
    name = "catppuccin-bar-configured";
    paths = [ cfg.package ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/catppuccin-bar \
        --set CATPPUCCIN_BAR_CONFIG ${configPath} \
        ${lib.concatMapStringsSep " " (p: "--prefix QML_IMPORT_PATH : ${p.package}/lib/qt-6/qml --prefix QML2_IMPORT_PATH : ${p.package}/lib/qt-6/qml") cfg.plugins} \
        ${lib.concatMapStringsSep " " (q: "--prefix QML_IMPORT_PATH : ${q}/lib/qt-6/qml --prefix QML2_IMPORT_PATH : ${q}/lib/qt-6/qml --prefix QT_PLUGIN_PATH : ${q}/lib/qt-6/plugins")
          qtModules} \
        --prefix PATH : ${lib.makeBinPath (lib.concatMap (m: m.runtimeInputs or [ ]) metas)}
    '';
    meta.mainProgram = "catppuccin-bar";
  };
in
{
  options.programs.catppuccinBar = {
    enable = lib.mkEnableOption "the Catppuccin Quickshell bar";

    package = mkOption {
      type = types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      defaultText = lib.literalExpression "catppuccin-bar.packages.\${system}.default";
      description = "The bar package to run (before layout and plugins are applied).";
    };

    finalPackage = mkOption {
      type = types.package;
      readOnly = true;
      default = finalPackage;
      defaultText = lib.literalMD "`package` wrapped with the layout and plugins";
      description = "The bar as installed: `package` wrapped with your layout and plugins.";
    };

    installFonts = mkOption {
      type = types.bool;
      default = true;
      description = "Install the bar's fonts (Barlow Condensed for text, Symbols Nerd Font for icons) and enable fontconfig.";
    };

    systemd.enable = lib.mkEnableOption "running the bar as a systemd user service bound to graphical-session.target";

    bar = {
      left = refList d.bar.left "Items on the left of the top bar, in order.";
      center = refList d.bar.center "Items in the center of the top bar, in order.";
      right = refList d.bar.right "Items on the right of the top bar, in order.";
    };

    dashboard = {
      width = mkOption { type = types.ints.positive; default = d.dashboard.width; description = "Dashboard width in pixels."; };
      height = mkOption { type = types.ints.positive; default = d.dashboard.height; description = "Dashboard height in pixels."; };
      columns = mkOption { type = types.ints.positive; default = d.dashboard.columns; description = "Grid columns."; };
      rows = mkOption { type = types.ints.positive; default = d.dashboard.rows; description = "Grid rows."; };
      gap = mkOption { type = types.ints.unsigned; default = d.dashboard.gap; description = "Pixels between panels."; };
      margin = mkOption { type = types.ints.unsigned; default = d.dashboard.margin; description = "Pixels between the dashboard and the screen edges it is pinned to."; };
      position = {
        horizontal = mkOption { type = types.enum [ "left" "center" "right" ]; default = d.dashboard.position.horizontal; description = "Where the dashboard sits across the screen."; };
        vertical = mkOption { type = types.enum [ "top" "center" "bottom" ]; default = d.dashboard.position.vertical; description = "Where the dashboard sits down the screen."; };
      };
      tiles = mkOption {
        type = types.listOf tileType;
        default = d.dashboard.tiles;
        description = "Dashboard tiles and where they sit on the grid.";
      };
    };

    theme = {
      colors = mkOption {
        type = types.attrsOf types.str;
        default = { };
        example = { base = "#1e1e2e"; mauve = "#cba6f7"; };
        description = ''
          Colour overrides by palette name (crust mantle base surface0-2 overlay0 text
          subtext0-1 rosewater flamingo pink mauve red maroon peach yellow green teal sky
          sapphire blue lavender), as "#rrggbb" or "#rrggbbaa". Unset names keep
          Catppuccin Mocha. Changes apply to the running bar on switch.
        '';
      };
      font = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Font family for text (icons always use Symbols Nerd Font). Default: Barlow Condensed.";
      };
    };

    plugins = mkOption {
      type = types.listOf pluginType;
      default = [ ];
      description = "Plugins that can provide bar items, dashboard tiles and a root object.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = map (message: { assertion = false; inherit message; }) (barLib.validate layout);

    xdg.configFile."catppuccin-bar/config.json".source = runtimeConfig;

    # After a switch, tell a running bar to re-read its config (like kitty's SIGUSR1).
    home.activation.catppuccinBarReload = {
      after = [ "linkGeneration" ];
      before = [ ];
      data = ''
        ${cfg.finalPackage}/bin/catppuccin-bar ipc call bar reload >/dev/null 2>&1 || true
      '';
    };

    home.packages = [ cfg.finalPackage ]
      ++ lib.optionals cfg.installFonts (self.lib.fontPackages pkgs);

    fonts.fontconfig.enable = lib.mkIf cfg.installFonts true;

    systemd.user.services.catppuccin-bar = lib.mkIf cfg.systemd.enable {
      Unit = {
        Description = "Catppuccin Quickshell bar";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = lib.getExe cfg.finalPackage;
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}

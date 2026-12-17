{
  description = "A good-looking Catppuccin Mocha bar for Quickshell (Hyprland)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f {
        inherit system;
        pkgs = import nixpkgs { inherit system; };
      });
      # Layout defaults, validation and runtime-config generation (pure Nix).
      barLib = import ./nix/lib.nix { lib = nixpkgs.lib; };
    in
    {
      # ---- Library: for the home-manager module and for plugin authors ----
      lib = barLib // {
        # The fonts the bar draws with: Barlow Condensed (text), Symbols Nerd Font (icons).
        fontPackages = pkgs: [ pkgs.barlow pkgs.nerd-fonts.symbols-only ];

        # Build a bar plugin from a directory holding a QML module (with qmldir).
        #   catppuccin-bar.lib.mkPlugin pkgs { pname; src; id; qmlModule;
        #     barItems ? {}; tiles ? {}; root ? null; runtimeInputs ? []; qtModules ? []; }
        # qtModules: Qt modules the plugin's QML imports that Quickshell isn't built with, by name
        # ("qtmultimedia": taken from the bar's own nixpkgs, so it matches Quickshell's Qt) or as packages;
        # the bar adds their QML modules and Qt plugins to its paths.
        mkPlugin = pkgs: { pname, version ? "0.1.0", src, id, qmlModule
                         , barItems ? { }, tiles ? { }, root ? null, runtimeInputs ? [ ], qtModules ? [ ] }:
          pkgs.stdenvNoCC.mkDerivation {
            inherit pname version src;
            dontBuild = true;
            installPhase = ''
              runHook preInstall
              mkdir -p $out/lib/qt-6/qml/${qmlModule}
              cp -r ./. $out/lib/qt-6/qml/${qmlModule}/
              runHook postInstall
            '';
            passthru.catppuccinBarPlugin = { inherit id qmlModule barItems tiles root runtimeInputs qtModules; };
          };
      };

      # ---- Runnable package: wraps `qs` to launch this config from the store ----
      packages = forAllSystems ({ pkgs, system }:
        let
          # Bundle the fonts so `nix run` finds them even when they aren't installed
          # on the host: Barlow Condensed for text, Symbols Nerd Font for icons.
          fontsConf = pkgs.makeFontsConf {
            fontDirectories = self.lib.fontPackages pkgs;
          };
        in
        {
        default = pkgs.stdenvNoCC.mkDerivation {
          pname = "catppuccin-bar";
          version = "0.2.0";
          src = ./.;
          dontBuild = true;
          nativeBuildInputs = [ pkgs.makeWrapper ];

          installPhase = ''
            runHook preInstall
            mkdir -p $out/share/catppuccin-bar $out/bin
            cp -r ./. $out/share/catppuccin-bar/
            # The shared theme/widgets as an importable QML module (`import CatppuccinBar`),
            # for the bar itself and for plugins.
            mkdir -p $out/lib/qt-6/qml
            ln -s $out/share/catppuccin-bar/CatppuccinBar $out/lib/qt-6/qml/CatppuccinBar
            # Quickshell honours QML_IMPORT_PATH and QML2_IMPORT_PATH, and Qt searches
            # QML2_IMPORT_PATH first: a session that sets it (NixOS/home-manager
            # profiles do) would load an installed, older CatppuccinBar over this one.
            # So both get this package's modules in front.
            makeWrapper ${pkgs.quickshell}/bin/qs $out/bin/catppuccin-bar \
              --add-flags "-p $out/share/catppuccin-bar" \
              --prefix QML_IMPORT_PATH : $out/lib/qt-6/qml \
              --prefix QML2_IMPORT_PATH : $out/lib/qt-6/qml \
              --set-default FONTCONFIG_FILE ${fontsConf} \
              --prefix PATH : ${pkgs.lib.makeBinPath [
                pkgs.coreutils
                pkgs.gawk
                pkgs.iproute2
                pkgs.wirelesstools
                pkgs.networkmanager
              ]}
            runHook postInstall
          '';

          meta = {
            description = "Catppuccin Mocha Quickshell bar";
            mainProgram = "catppuccin-bar";
            platforms = nixpkgs.lib.platforms.linux;
          };
        };

        # Example plugin (examples/hello-plugin): a pill, a tile and an IPC root.
        hello-plugin = self.lib.mkPlugin pkgs {
          pname = "catppuccin-bar-hello-plugin";
          src = ./examples/hello-plugin;
          id = "hello";
          qmlModule = "HelloBar";
          barItems.default = "HelloPill.qml";
          tiles.default = "HelloTile.qml";
          root = "HelloRoot.qml";
        };
      });

      # ---- `nix run` ----
      apps = forAllSystems ({ system, ... }: {
        default = {
          type = "app";
          program = "${self.packages.${system}.default}/bin/catppuccin-bar";
        };
      });

      # ---- `nix develop`: live-edit with `qs -p .` ----
      devShells = forAllSystems ({ pkgs, ... }: {
        default = pkgs.mkShell {
          # Headless screenshots draw with exactly the fonts the package bundles.
          FONTCONFIG_FILE = pkgs.makeFontsConf { fontDirectories = self.lib.fontPackages pkgs; };
          packages = [
            pkgs.quickshell
            pkgs.qt6.qtdeclarative           # qmllint / qmlformat / qml
            pkgs.barlow
            pkgs.nerd-fonts.symbols-only
            pkgs.iproute2
            pkgs.wirelesstools
            pkgs.networkmanager
            # tests: headless smoke screenshots (scripts/smoke.sh) + layout.mjs tests
            pkgs.sway
            pkgs.grim
            pkgs.imagemagick
            pkgs.libfaketime
            pkgs.nodejs
          ];
          shellHook = ''
            # `import CatppuccinBar` resolves to the working tree.
            export QML_IMPORT_PATH="$PWD''${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"
            export QML2_IMPORT_PATH="$PWD''${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}"
            echo "quickshell dev shell — run the bar live with:  qs -p ."
            echo "lint QML with:  qmllint -I ${pkgs.quickshell}/lib/qt-6/qml -I . shell.qml modules/*.qml CatppuccinBar/*.qml"
          '';
        };
      });

      # ---- `nix flake check` ----
      checks = forAllSystems ({ pkgs, system }: {
        # The home-manager module, evaluated with stub home-manager options.
        hm-eval =
          let
            lib = nixpkgs.lib;
            stubs = {
              options = {
                home.packages = lib.mkOption { type = lib.types.listOf lib.types.package; default = [ ]; };
                fonts.fontconfig.enable = lib.mkOption { type = lib.types.bool; default = false; };
                systemd.user.services = lib.mkOption { type = lib.types.attrsOf lib.types.anything; default = { }; };
                assertions = lib.mkOption { type = lib.types.listOf lib.types.anything; default = [ ]; };
                xdg.configHome = lib.mkOption { type = lib.types.str; default = "/home/test/.config"; };
                xdg.configFile = lib.mkOption { type = lib.types.attrsOf lib.types.anything; default = { }; };
                home.activation = lib.mkOption { type = lib.types.attrsOf lib.types.anything; default = { }; };
              };
            };
            evalHm = barCfg: (lib.evalModules {
              modules = [
                self.homeManagerModules.default
                stubs
                { _module.args.pkgs = pkgs; programs.catppuccinBar = { enable = true; } // barCfg; }
              ];
            }).config;

            hello = self.packages.${system}.hello-plugin;
            # a plugin needing a Qt module the bar's Quickshell doesn't have (e.g. QtMultimedia)
            fakeQt = pkgs.runCommand "fake-qt-module" { } "mkdir -p $out/lib/qt-6/qml $out/lib/qt-6/plugins";
            withQt = self.lib.mkPlugin pkgs {
              pname = "qt-plugin"; src = ./examples/hello-plugin; id = "qtneeds"; qmlModule = "HelloBar";
              qtModules = [ fakeQt "qtmultimedia" ];
            };
            good = evalHm {
              bar.right = [ "cpu" "hello" ];
              plugins = [{ package = hello; settings.greeting = "Hej"; } { package = withQt; }];
              theme = { colors.base = "#000000"; font = "Iosevka"; };
            };
            badTheme = evalHm { theme.colors.base = "red"; };
            bad = evalHm {
              dashboard.tiles = [
                { id = "cpu"; col = 0; row = 0; w = 2; h = 2; }
                { id = "memory"; col = 1; row = 1; w = 2; h = 2; }
              ];
            };
            failing = cfg: map (a: a.message) (lib.filter (a: !a.assertion) cfg.assertions);
            final = good.programs.catppuccinBar.finalPackage;
          in
          assert failing good == [ ];
          assert lib.any (lib.hasInfix "overlap") (failing bad);
          assert builtins.elem final good.home.packages;
          assert lib.any (lib.hasInfix "theme.colors.base") (failing badTheme);
          assert lib.hasInfix "catppuccinBar" (builtins.concatStringsSep " " (builtins.attrNames good.home.activation));
          pkgs.runCommand "catppuccin-bar-hm-eval" { } ''
            set -e
            wrapper=${final}/bin/catppuccin-bar
            grep -q CATPPUCCIN_BAR_CONFIG $wrapper
            grep -q '${hello}/lib/qt-6/qml' $wrapper
            grep -q 'QML_IMPORT_PATH.*${fakeQt}/lib/qt-6/qml' $wrapper
            grep -q 'QT_PLUGIN_PATH.*${fakeQt}/lib/qt-6/plugins' $wrapper
            grep -q 'QT_PLUGIN_PATH.*${pkgs.qt6.qtmultimedia}/lib/qt-6/plugins' $wrapper   # the bar's own Qt
            grep -q '/home/test/.config/catppuccin-bar/config.json' $wrapper
            config=${good.xdg.configFile."catppuccin-bar/config.json".source}
            grep -q '"base":"#000000"' $config
            grep -q '"font":"Iosevka"' $config
            grep -q 'ipc call bar reload' ${pkgs.writeText "activation" good.home.activation.catppuccinBarReload.data}
            grep -q '"greeting":"Hej"' $config
            grep -q '${hello}/lib/qt-6/qml/HelloBar/HelloPill.qml' $config
            touch $out
          '';

        # Validation + runtime config generation (nix/lib.nix), see nix/tests.nix.
        nix-lib =
          let failures = import ./nix/tests.nix { lib = nixpkgs.lib; inherit barLib; };
          in pkgs.runCommand "catppuccin-bar-nix-lib-tests" { } (
            if failures == [ ] then "touch $out"
            else ''
              echo ${nixpkgs.lib.escapeShellArg (builtins.toJSON failures)}
              exit 1
            ''
          );

        # Pure layout logic (CatppuccinBar/layout.mjs).
        layout = pkgs.runCommand "catppuccin-bar-layout-tests" {
          nativeBuildInputs = [ pkgs.nodejs ];
        } ''
          cd ${./.}
          node --test 'tests/*.test.mjs'
          touch $out
        '';

        # Fails if any QML file has an unresolved import.
        qmllint = pkgs.runCommand "catppuccin-bar-qmllint" {
          nativeBuildInputs = [ pkgs.qt6.qtdeclarative ];
        } ''
          cd ${./.}
          qmllint -I ${pkgs.quickshell}/lib/qt-6/qml -I ${pkgs.qt6.qtdeclarative}/lib/qt-6/qml -I . \
            --import warning \
            shell.qml modules/*.qml builtins/*.qml CatppuccinBar/*.qml examples/hello-plugin/*.qml > $TMPDIR/lint.txt 2>&1 || true
          if grep -E 'Failed to import' $TMPDIR/lint.txt; then
            echo "qmllint: unresolved imports"; exit 1
          fi
          touch $out
        '';
      });

      formatter = forAllSystems ({ pkgs, ... }: pkgs.nixpkgs-fmt);

      # ---- Home Manager module (the main way to use this on a system) ----
      homeModules.default = self.homeManagerModules.default;
      homeManagerModules.default = import ./nix/hm-module.nix { inherit self barLib; };

      # ---- NixOS module (system-wide install of the binary + font) ----
      nixosModules.default = { config, lib, pkgs, ... }:
        let
          cfg = config.programs.catppuccinBar;
        in
        {
          options.programs.catppuccinBar.enable =
            lib.mkEnableOption "the Catppuccin Quickshell bar (system-wide package + font)";

          config = lib.mkIf cfg.enable {
            environment.systemPackages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.default ];
            fonts.packages = self.lib.fontPackages pkgs;
          };
        };
    };
}

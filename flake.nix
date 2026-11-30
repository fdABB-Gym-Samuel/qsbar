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
    in
    {
      # ---- Runnable package: wraps `qs` to launch this config from the store ----
      packages = forAllSystems ({ pkgs, system }:
        let
          # Bundle the Nerd Font so `nix run` finds the glyphs even when the font
          # isn't installed on the host. Without this, fontconfig can't resolve
          # "JetBrainsMono Nerd Font" and Qt substitutes a fallback that renders
          # the icon codepoints at the wrong (smaller) size.
          fontsConf = pkgs.makeFontsConf {
            fontDirectories = [ pkgs.nerd-fonts.jetbrains-mono ];
          };
        in
        {
        default = pkgs.stdenvNoCC.mkDerivation {
          pname = "catppuccin-bar";
          version = "0.1.0";
          src = ./.;
          dontBuild = true;
          nativeBuildInputs = [ pkgs.makeWrapper ];

          installPhase = ''
            runHook preInstall
            mkdir -p $out/share/catppuccin-bar $out/bin
            cp -r ./. $out/share/catppuccin-bar/
            makeWrapper ${pkgs.quickshell}/bin/qs $out/bin/catppuccin-bar \
              --add-flags "-p $out/share/catppuccin-bar" \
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
          packages = [
            pkgs.quickshell
            pkgs.qt6.qtdeclarative           # qmllint / qmlformat / qml
            pkgs.nerd-fonts.jetbrains-mono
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
            echo "quickshell dev shell — run the bar live with:  qs -p ."
            echo "lint QML with:  qmllint -I ${pkgs.quickshell}/lib/qt-6/qml *.qml modules/*.qml"
          '';
        };
      });

      formatter = forAllSystems ({ pkgs, ... }: pkgs.nixpkgs-fmt);

      # ---- Home Manager module (the main way to use this on a system) ----
      homeModules.default = self.homeManagerModules.default;
      homeManagerModules.default = { config, lib, pkgs, ... }:
        let
          cfg = config.programs.catppuccinBar;
        in
        {
          options.programs.catppuccinBar = {
            enable = lib.mkEnableOption "the Catppuccin Quickshell bar";

            package = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
              defaultText = lib.literalExpression "catppuccin-bar.packages.\${system}.default";
              description = "The bar package to run.";
            };

            installFonts = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Install JetBrainsMono Nerd Font (required for the glyphs) and enable fontconfig.";
            };

            systemd.enable = lib.mkEnableOption "running the bar as a systemd user service bound to graphical-session.target";
          };

          config = lib.mkIf cfg.enable {
            home.packages = [ cfg.package ]
              ++ lib.optional cfg.installFonts pkgs.nerd-fonts.jetbrains-mono;

            fonts.fontconfig.enable = lib.mkIf cfg.installFonts true;

            systemd.user.services.catppuccin-bar = lib.mkIf cfg.systemd.enable {
              Unit = {
                Description = "Catppuccin Quickshell bar";
                PartOf = [ "graphical-session.target" ];
                After = [ "graphical-session.target" ];
              };
              Service = {
                ExecStart = lib.getExe cfg.package;
                Restart = "on-failure";
                RestartSec = 2;
              };
              Install.WantedBy = [ "graphical-session.target" ];
            };
          };
        };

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
            fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
          };
        };
    };
}

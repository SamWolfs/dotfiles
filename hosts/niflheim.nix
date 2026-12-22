{
  config,
  extendedLib,
  mattpocock-skills,
  pkgs,
  nixpkgs,
  ...
}:

with extendedLib;
let
  cfg = config.home;
  lib = extendedLib;
in
{
  imports = [
    ../modules/home.nix
    ../modules/agents
    ../modules/desktop
    ../modules/editors
    ../modules/dev
    ../modules/hosts
    ../modules/services
    ../modules/shell
    ../modules/themes
  ];

  home.username = "besam";
  home.homeDirectory = "/home/besam";

  nixpkgs.config.allowUnfreePredicate = _: true;

  home.packages = with pkgs; [
    # calibre
    maelstrom-clj

    # Core
    # azure-cli
    devenv
    # dive
    firefox
    gh
    git
    google-cloud-sdk
    imagemagick
    # jujutsu
    (mkWrapper pkgs.obsidian ''
        wrapProgram $out/bin/obsidian \
          --add-flags "--no-sandbox"
    '')
    pass
    protobuf
    # tmux
    tree
    totp-cli
    xst
    picom
    pavucontrol

    # Misc
    iosevka
    nerd-fonts.jetbrains-mono
    haskellPackages.greenclip
    # ffmpeg
    gimp
    # spotify
    # vlc
    wakatime-cli
    xclip
    xdg-ninja
    yt-dlp

    # DevOps
    actionlint
    apko

    # Languages
    luajit
    nixfmt
    # (python3.withPackages
    #   (python-pkgs: [ python-pkgs.python-dotenv python-pkgs.pyyaml python-pkgs.google-generativeai python-pkgs.google ]))

    # Language Tools
    (pkgs.symlinkJoin {
      name = "antigravity-wrapped";
      paths = [ pkgs.antigravity ]; # Or reference your local package variant
      buildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        # Wrap the executable to always include --no-sandbox
        wrapProgram $out/bin/antigravity-ide \
          --add-flags "--no-sandbox"
      '';
    })
    awscli2
    bashly
    bazel_7
    bazel-buildtools
    clang-tools
    httptoolkit
    markdownlint-cli
    openapi-generator-cli
    prometheus
    redli
    # semgrep

    # ssl
    srtp
    openssl
  ];

  modules.desktop = {
    apps = {
      rofi.enable = true;
    };
    i3.enable = true;
    terminal.kitty.enable = true;
  };

  modules.dev = {
    elixir.enable = true;
    golang = {
      enable = true;
      tooling.enable = true;
    };
    json = {
      enable = true;
      yaml.enable = true;
    };
    node.enable = true;
    shell.enable = true;
  };

  modules.editors = {
    emacs = {
      enable = true;
      user = {
        fullName = "Sam Wolfs";
        mailAddress = "be.samwolfs@gmail.com";
      };
    };
  };

  modules.services = {
    dunst.enable = true;
  };

  # Agent skills shared by Claude Code, Devin CLI and agy.
  modules.agents.skills = {
    enable = true;
    prefix = "sw-";
    plugins = [ mattpocock-skills ];
  };

  modules.shell = {
    direnv.enable = true;
    zsh.enable = true;
  };

  modules.host.name = "niflheim";
  modules.theme.active = "catppuccin";

  fonts.fontconfig.enable = true;

  home.stateVersion = "23.11";

  home.sessionVariables = {
    # FIXME: Uncommenting breaks Nix
    # LIBCLANG_PATH = "${pkgs.libclang.lib}/lib";
    # LD_LIBRARY_PATH = lib.makeLibraryPath [
    #   "/usr/local/lib"
    #   pkgs.openssl
    #   pkgs.srtp
    # ];
  };

  programs.home-manager.enable = true;
}

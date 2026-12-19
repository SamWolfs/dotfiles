{
  config,
  extendedLib,
  options,
  pkgs,
  ...
}:

# Agent skills shared between Claude Code, Devin CLI and Antigravity CLI (agy).
#
# Every skill is installed once into $XDG_CONFIG_HOME/agents/skills/<name>.
# No tool can be pointed at that directory, so each skill is additionally
# symlinked into the tool-specific locations listed in `linkDirs`:
#
# - ~/.claude/skills: Claude Code, and Devin CLI (which also scans it). Adding
#   ".config/devin/skills" as well would make Devin list every skill twice
#   (as /claude:<name> and /devin:<name>).
# - ~/.gemini/config/skills: agy's global skills directory. agy also reads the
#   cross-tool ~/.agents/skills, but it's unclear whether Devin does too, so the
#   agy-native location avoids duplicates.

with extendedLib;
let
  cfg = config.modules.agents.skills;

  # Skills from `dirs`: every subdirectory containing a SKILL.md.
  dirSkills =
    dir:
    filterAttrs (name: _: builtins.pathExists (dir + "/${name}/SKILL.md")) (
      mapAttrs (name: _: dir + "/${name}") (
        filterAttrs (_: type: type == "directory") (builtins.readDir dir)
      )
    );

  # Skills listed in a Claude plugin's manifest (.claude-plugin/plugin.json).
  pluginSkills =
    src:
    let
      manifest = builtins.fromJSON (builtins.readFile "${src}/.claude-plugin/plugin.json");
    in
    listToAttrs (map (rel: nameValuePair (baseNameOf rel) "${src}/${rel}") manifest.skills);

  rawSkills =
    foldl' (acc: src: acc // pluginSkills src) { } cfg.plugins
    // foldl' (acc: dir: acc // dirSkills dir) { } cfg.dirs
    // cfg.extra;

  # Prefixing renames both the directory (Devin uses that) and the `name:` field in the SKILL.md
  # frontmatter (Claude Code uses that when present).
  withPrefix =
    name: src:
    pkgs.runCommandLocal "agent-skill-${cfg.prefix}${name}" { } ''
      cp -r ${src} $out
      chmod -R u+w $out
      awk -v name=${escapeShellArg "${cfg.prefix}${name}"} '
        /^---[[:space:]]*$/ { fm++ }
        fm == 1 && /^name:/ { print "name: " name; next }
        { print }
      ' ${src}/SKILL.md > $out/SKILL.md
    '';

  skills =
    if cfg.prefix == "" then
      rawSkills
    else
      mapAttrs' (name: src: nameValuePair "${cfg.prefix}${name}" (withPrefix name src)) rawSkills;
  storeDir = "${config.home.configDir}/agents/skills";
in
{
  options.modules.agents.skills = with types; {
    enable = mkBoolOpt false;

    dirs = mkOption {
      type = listOf path;
      default = [ ];
      example = literalExpression "[ ./skills ]";
      description = "Directories whose subdirectories (each containing a SKILL.md) are installed as skills.";
    };

    extra = mkOption {
      type = attrsOf path;
      default = { };
      example = literalExpression ''{ pdf = "''${anthropic-skills}/skills/pdf"; }'';
      description = "Additional skills (name -> directory containing SKILL.md), e.g. from flake inputs.";
    };

    prefix = mkOption {
      type = str;
      default = "";
      example = "sw-";
      description = ''
        Prefix for every skill installed by this module (e.g. "sw-" turns `tdd` into `/sw-tdd`), so they
        don't clash with built-in or plugin skills.
      '';
    };

    plugins = mkOption {
      type = listOf path;
      default = [ ];
      example = literalExpression "[ mattpocock-skills ]";
      description = ''
        Claude plugin sources whose `skills` (from .claude-plugin/plugin.json) are installed as plain
        skills, so non-Claude agents can use them too. Skills from `dirs` and `extra` win on name clashes.
      '';
    };

    linkDirs = mkOption {
      type = listOf str;
      default = [
        ".claude/skills"
        ".gemini/config/skills"
      ];
      description = "Directories (relative to $HOME) into which each skill is symlinked.";
    };
  };

  config = mkIf cfg.enable {
    home.configFile = mapAttrs' (
      name: src:
      nameValuePair "agents/skills/${name}" {
        source = src;
        recursive = true;
      }
    ) skills;

    home.file = mkMerge (
      map (
        dir:
        mapAttrs' (
          name: _:
          nameValuePair "${dir}/${name}" {
            source = config.lib.file.mkOutOfStoreSymlink "${storeDir}/${name}";
          }
        ) skills
      ) cfg.linkDirs
    );
  };
}

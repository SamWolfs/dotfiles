{
  config,
  lib,
  pkgs,
  ...
}:

# MCP servers shared between Claude Code, Devin CLI and Antigravity CLI (agy).
#
# Servers are declared once in `modules.agents.mcp.servers`, an alias for home-manager's
# `programs.mcp.servers` (which writes the XDG file $XDG_CONFIG_HOME/mcp/mcp.json). No agent reads
# that file, so each one gets its own copy:
#
# - Claude Code: `programs.claude-code.enableMcpIntegration` ships the servers as a generated
#   personal plugin. Its tools are namespaced `mcp__plugin_hm_<server>__<tool>`.
# - agy: `programs.antigravity-cli.enableMcpIntegration` writes ~/.gemini/config/mcp_config.json.
# - Devin CLI: has no home-manager module, so the servers are merged into
#   $XDG_CONFIG_HOME/devin/mcp_config.json during activation.
#
# The Claude Code and agy integrations only take effect when `programs.claude-code` /
# `programs.antigravity-cli` are enabled. agy and Devin files are merged rather than symlinked, so
# `agy`/`devin mcp add` keep working. As a result, removing a server here does not remove it
# from those two files.

let
  cfg = config.modules.agents.mcp;
  jsonFormat = pkgs.formats.json { };

  # Devin uses `transport` (stdio | sse | http) where home-manager uses `type`.
  devinServer =
    name: server:
    let
      s = lib.hm.mcp.transformMcpServer {
        inherit server;
        exclude = [ "enabled" ];
        extraTransforms = [
          lib.hm.mcp.addType
          (lib.hm.mcp.wrapEnvFilesCommand { inherit pkgs name; })
        ];
      };
    in
    removeAttrs s [ "type" ] // { transport = s.type; };

  devinServers = lib.mapAttrs devinServer (
    lib.filterAttrs (_: s: lib.hm.mcp.resolveEnabled s != false) config.programs.mcp.servers
  );
in
{
  imports = [
    (lib.mkAliasOptionModule [ "modules" "agents" "mcp" "servers" ] [ "programs" "mcp" "servers" ])
  ];

  options.modules.agents.mcp.enable = lib.mkEnableOption "MCP servers shared between agents";

  config = lib.mkIf cfg.enable {
    programs.mcp.enable = true;

    programs.claude-code.enableMcpIntegration = lib.mkDefault true;

    programs.antigravity-cli = {
      enableMcpIntegration = lib.mkDefault true;
      mutableSettings = lib.mkDefault true;
    };

    home.activation.devinMcpServers = lib.mkIf (devinServers != { }) (
      lib.hm.dag.entryAfter [ "linkGeneration" ] (
        lib.hm.generators.mkImpureConfigMerger {
          inherit pkgs;
          format = "json";
          empty = "{}";
          jqOperation = "$dynamic * $static";
          path = "${config.xdg.configHome}/devin/mcp_config.json";
          staticSettings = jsonFormat.generate "devin-mcp-config.json" { mcpServers = devinServers; };
          mode = "600";
        }
      )
    );
  };
}

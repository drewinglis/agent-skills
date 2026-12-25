# Links the skills of chosen plugins into ~/.agents/skills, where agents that
# follow the Agent Skills layout (Pi among them) find them:
#
#   programs.agentSkills.plugins = [ "dstack" ];
skillsByPlugin:
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.agentSkills;
  skillsOf = plugin: lib.mapAttrsToList (name: path: { inherit name path; }) skillsByPlugin.${plugin};
  skills = lib.concatMap skillsOf cfg.plugins;
in
{
  options.programs.agentSkills.plugins = lib.mkOption {
    type = lib.types.listOf (lib.types.enum (lib.attrNames skillsByPlugin));
    default = [ ];
    description = "Plugins whose skills to link into ~/.agents/skills.";
  };

  config = lib.mkIf (cfg.plugins != [ ]) {
    assertions = [
      {
        assertion = lib.allUnique (map (skill: skill.name) skills);
        message = "programs.agentSkills: two of the chosen plugins have a skill of the same name.";
      }
    ];

    home.file.".agents/skills".source = pkgs.linkFarm "agent-skills" skills;
  };
}

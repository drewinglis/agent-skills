# Links the skills of chosen plugins into ~/.agents/skills, where agents that
# follow the Agent Skills layout (Pi among them) find them:
#
#   programs.agentSkills.plugins = [ "dstack" ];
self:
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.agentSkills;
  dirs = path: lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir path));
  skillsOf = plugin:
    map (name: { inherit name; path = "${self}/plugins/${plugin}/skills/${name}"; })
      (dirs "${self}/plugins/${plugin}/skills");
  skills = lib.concatMap skillsOf cfg.plugins;
in
{
  options.programs.agentSkills.plugins = lib.mkOption {
    type = lib.types.listOf (lib.types.enum (dirs "${self}/plugins"));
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

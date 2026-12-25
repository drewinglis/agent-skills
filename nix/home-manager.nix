# Links the skills of chosen plugins into ~/.agents/skills, where agents that
# follow the Agent Skills layout (Pi among them) find them:
#
#   programs.agentSkills.plugins = [ "dstack" ];
#
# Another repo with the same plugins/<plugin>/skills/<skill> layout can offer its
# plugins too, with a module that adds the repo to programs.agentSkills.sources.
self:
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.agentSkills;
  skillsIn = source:
    lib.mapAttrs (_: lib.mapAttrsToList (name: path: { inherit name path; })) (import ./skills.nix source);
  skillsByPlugin = lib.zipAttrsWith (_: lib.concatLists) (map skillsIn cfg.sources);
  skills = lib.concatMap (plugin: skillsByPlugin.${plugin}) cfg.plugins;
in
{
  options.programs.agentSkills = {
    sources = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      description = "Paths of the repos whose plugins can be chosen.";
    };

    plugins = lib.mkOption {
      type = lib.types.listOf (lib.types.enum (lib.attrNames skillsByPlugin));
      default = [ ];
      description = "Plugins whose skills to link into ~/.agents/skills.";
    };
  };

  config = lib.mkMerge [
    { programs.agentSkills.sources = [ "${self}" ]; }

    (lib.mkIf (cfg.plugins != [ ]) {
      assertions = [
        {
          assertion = lib.allUnique (map (skill: skill.name) skills);
          message = "programs.agentSkills: two of the chosen plugins have a skill of the same name.";
        }
      ];

      home.file.".agents/skills".source = pkgs.linkFarm "agent-skills" skills;
    })
  ];
}

{
  description = "Drew's agent skills";

  outputs = { self }: {
    lib.skills = import ./nix/skills.nix self;
    homeManagerModules.default = import ./nix/home-manager.nix self.lib.skills;
  };
}

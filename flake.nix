{
  description = "Drew's agent skills";

  outputs = { self }: {
    homeManagerModules.default = import ./nix/home-manager.nix self;
  };
}

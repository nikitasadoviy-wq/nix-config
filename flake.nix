{
  description = "Nikituch — modular NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    disko = { url = "github:nix-community/disko"; inputs.nixpkgs.follows = "nixpkgs"; };
    xmcl = { url = "github:x45iq/xmcl-nix"; inputs.nixpkgs.follows = "nixpkgs"; };
    home-manager = { url = "github:nix-community/home-manager"; inputs.nixpkgs.follows = "nixpkgs"; };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake/beta";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak";
    nix-index-database = { url = "github:nix-community/nix-index-database"; inputs.nixpkgs.follows = "nixpkgs"; };
    maple-mono = { url = "github:subframe7536/maple-font?ref=v7.8"; flake = false; };
    spicetify-nix = { url = "github:Gerg-L/spicetify-nix"; inputs.nixpkgs.follows = "nixpkgs"; };
    superfile.url = "github:yorukot/superfile";
  };

  outputs = { nixpkgs, self, ... }@inputs:
    let
      system = "x86_64-linux";
      username = let value = builtins.getEnv "NIXOS_USERNAME"; in if value != "" then value else "nikituch";
      disableAseprite = builtins.getEnv "DISABLE_ASEPRITE" == "1";
      fastInstall = builtins.getEnv "NIKITUCH_FAST_INSTALL" == "1";
      nvidiaOpen = builtins.getEnv "NIKITUCH_NVIDIA_MODE" == "open";
      vmSshPublicKey = builtins.getEnv "NIKITUCH_VM_SSH_PUBLIC_KEY";
      specialArgs = host: { inherit self inputs username disableAseprite fastInstall nvidiaOpen vmSshPublicKey host; };
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [
          (final: _prev: import ./pkgs {
            inherit inputs;
            pkgs = final;
            system = final.stdenv.hostPlatform.system;
          })
        ];
      };
    in {
      nixosConfigurations = {
        desktop = nixpkgs.lib.nixosSystem { inherit system; specialArgs = specialArgs "desktop"; modules = [ { nixpkgs.pkgs = pkgs; } inputs.disko.nixosModules.disko ./hosts/desktop ]; };
        laptop = nixpkgs.lib.nixosSystem { inherit system; specialArgs = specialArgs "laptop"; modules = [ { nixpkgs.pkgs = pkgs; } inputs.disko.nixosModules.disko ./hosts/laptop ]; };
        vm = nixpkgs.lib.nixosSystem { inherit system; specialArgs = specialArgs "vm"; modules = [ { nixpkgs.pkgs = pkgs; } inputs.disko.nixosModules.disko ./hosts/vm ]; };
      };

      checks.${system}.vm-gui-smoke = import ./tests/vm-gui-smoke.nix {
        inherit inputs self pkgs;
      };
    };
}

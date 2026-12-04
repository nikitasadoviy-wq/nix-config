{ pkgs, inputs, self, ... }:
pkgs.testers.runNixOSTest {
  name = "plombir-vm-gui-smoke";

  node.specialArgs = {
    inherit inputs self;
    username = "ci";
    host = "vm";
    disableAseprite = true;
    fastInstall = true;
    nvidiaOpen = false;
    vmSshPublicKey = "";
  };

  nodes.machine = { lib, pkgs, ... }: {
    # Match the host's unfree-package policy without overriding the package
    # set argument; the host's nixpkgs overlay adds custom packages like Maple.
    nixpkgs.config = lib.mkForce { allowUnfree = true; };
    imports = [ ../hosts/vm ];

    # The test driver provides the VM disk; do not use the physical-machine
    # UUIDs from the installer's hardware-configuration.nix.
    fileSystems."/" = lib.mkForce {
      device = "none";
      fsType = "tmpfs";
    };

    # The test VM has no interactive login. Start the same Hyprland session
    # automatically so the test can verify the real user desktop.
    services.greetd.settings.initial_session = {
      command = "start-hyprland";
      user = "ci";
    };

    virtualisation.graphics = true;
    virtualisation.memorySize = 4096;
    virtualisation.cores = 4;
  };

  testScript = ''
    machine.start()
    machine.wait_for_unit("multi-user.target")
    machine.wait_until_succeeds("systemctl is-active greetd")
    machine.wait_until_succeeds("pgrep -u ci -x Hyprland", timeout=180)

    # These are launched by the rice's own Hyprland exec-once configuration.
    # This tests actual processes, not merely whether their packages evaluate.
    machine.wait_until_succeeds("pgrep -u ci -x kitty", timeout=120)
    machine.wait_until_succeeds("pgrep -u ci -x waybar", timeout=120)

    # Verify the application binaries are executable in the installed profile.
    machine.succeed("runuser -u ci -- kitty --version")
    machine.succeed("runuser -u ci -- rofi -version")
    machine.succeed("runuser -u ci -- waybar --version")

    machine.succeed("journalctl -b --no-pager -u greetd")
  '';
}

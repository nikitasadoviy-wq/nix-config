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

  nodes.machine = { lib, ... }: {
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
    # Hyprland is running in the guest: query its control socket rather than
    # matching the compositor's process name (which can vary by launcher).
    machine.wait_until_succeeds(
        "runuser -u ci -- env XDG_RUNTIME_DIR=/run/user/$(id -u ci) hyprctl instances | grep -q .",
        timeout=180,
    )

    # These are launched by the rice's own Hyprland exec-once configuration.
    machine.wait_until_succeeds("pgrep -u ci -x kitty", timeout=120)
    machine.wait_until_succeeds("pgrep -u ci -x waybar", timeout=120)

    # Confirm Kitty registered a real client window with the compositor.
    machine.wait_until_succeeds(
        "runuser -u ci -- env XDG_RUNTIME_DIR=/run/user/$(id -u ci) hyprctl clients -j | grep -qi kitty",
        timeout=120,
    )

    # Verify Rofi can be launched as a real Wayland/XWayland client,
    # not merely that its command-line binary exists.
    machine.succeed(
        "runuser -u ci -- env XDG_RUNTIME_DIR=/run/user/$(id -u ci) hyprctl dispatch exec 'rofi -show drun'"
    )
    machine.wait_until_succeeds(
        "runuser -u ci -- env XDG_RUNTIME_DIR=/run/user/$(id -u ci) hyprctl clients -j | grep -qi rofi",
        timeout=60,
    )

    # Verify the application binaries are executable in the installed profile.
    machine.succeed("runuser -u ci -- kitty --version")
    machine.succeed("runuser -u ci -- rofi -version")
    machine.succeed("runuser -u ci -- waybar --version")

    machine.succeed("journalctl -b --no-pager -u greetd")
  '';
}

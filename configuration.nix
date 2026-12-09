{ config, pkgs, ... }:

{
  # VM resources (used by build-vm)
  virtualisation.cores = 4;
  virtualisation.memorySize = 4096;

  # Boot
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/BOOT";
    fsType = "vfat";
  };

  # Networking via iwd (use iwctl to connect)
  networking.hostName = "nixos";
  networking.wireless.iwd = {
    enable = true;
    settings.General.EnableNetworkConfiguration = true;
  };

  # Bluetooth
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  services.blueman.enable = true;

  # Locale / time
  time.timeZone = "UTC";
  i18n.defaultLocale = "en_US.UTF-8";

  # Sway
  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
  };

  # XDG portals (screen share, file picker, etc.)
  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  # Audio
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };

  # D-Bus (required by sway/wayland)
  services.dbus.enable = true;
  security.polkit.enable = true;

  # Fonts
  fonts.packages = with pkgs; [ jetbrains-mono ];

  # Wayland env vars — WLR_NO_HARDWARE_CURSORS needed for QEMU
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    WLR_NO_HARDWARE_CURSORS = "1";
  };

  # System packages
  # Note: codex + claude-code install after boot via: npm i -g @openai/codex @anthropic-ai/claude-code
  environment.systemPackages = with pkgs; [
    neovim
    jq
    rustup
    bun
    nodejs
    lazygit
    curl
    git
    ripgrep
    fd
    bat
    gh
    ghostty
    chromium
    sway-launcher-desktop
    wl-clipboard
    grim
    slurp
    mako
    bluetuith
    htop
    unzip
    wget
    timewarrior
  ];

  # Sway config (system-wide fallback at /etc/sway/config)
  environment.etc."sway/config".text = ''
    output * bg #000000 solid_color

    set $mod Mod1
    set $term ghostty
    set $menu ghostty --class=launcher -e sway-launcher-desktop

    # Start terminal on login
    exec $term

    # Notification daemon
    exec mako

    # Keybinds
    bindsym $mod+Return exec $term
    bindsym $mod+space exec $menu
    bindsym $mod+q kill
    bindsym $mod+Shift+e exit

    # Focus (vim keys)
    bindsym $mod+h focus left
    bindsym $mod+j focus down
    bindsym $mod+k focus up
    bindsym $mod+l focus right

    # Move
    bindsym $mod+Shift+h move left
    bindsym $mod+Shift+j move down
    bindsym $mod+Shift+k move up
    bindsym $mod+Shift+l move right

    # Workspaces
    bindsym $mod+1 workspace number 1
    bindsym $mod+2 workspace number 2
    bindsym $mod+3 workspace number 3
    bindsym $mod+4 workspace number 4
    bindsym $mod+5 workspace number 5
    bindsym $mod+Shift+1 move container to workspace number 1
    bindsym $mod+Shift+2 move container to workspace number 2
    bindsym $mod+Shift+3 move container to workspace number 3
    bindsym $mod+Shift+4 move container to workspace number 4
    bindsym $mod+Shift+5 move container to workspace number 5

    # Layout
    bindsym $mod+e layout toggle split
    bindsym $mod+f fullscreen
    bindsym $mod+Shift+space floating toggle

    # Resize mode
    mode "resize" {
      bindsym h resize shrink width 10px
      bindsym j resize grow height 10px
      bindsym k resize shrink height 10px
      bindsym l resize grow width 10px
      bindsym Escape mode "default"
      bindsym Return mode "default"
    }
    bindsym $mod+r mode "resize"

    # Volume
    bindsym XF86AudioRaiseVolume exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+
    bindsym XF86AudioLowerVolume exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
    bindsym XF86AudioMute exec wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle

    # Screenshot
    bindsym $mod+Shift+s exec grim -g "$(slurp)" - | wl-copy

    # No borders/gaps
    default_border none
    gaps inner 0
    gaps outer 0

    # Input
    input type:touchpad {
      tap enabled
      natural_scroll enabled
    }

    # Launcher floating window
    for_window [app_id="launcher"] floating enable, resize set 600 400, move position center
    for_window [class="launcher"] floating enable, resize set 600 400, move position center

    # No bar
  '';

  # Ghostty config (system-wide)
  environment.etc."xdg/ghostty/config".text = ''
    background = #000000
    foreground = #ffffff
    cursor-color = #ffffff
    gtk-titlebar = false
    window-padding-x = 8
    window-padding-y = 8
  '';

  # Auto-start sway after login on tty1
  programs.bash.loginShellInit = ''
    if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
      exec sway
    fi
  '';

  # User
  users.users.rm = {
    isNormalUser = true;
    extraGroups = [ "wheel" "video" "audio" "input" "networkmanager" ];
    shell = pkgs.bash;
    initialPassword = "nixos";
  };

  security.sudo.wheelNeedsPassword = true;

  # Enable flakes for the installed system
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  system.stateVersion = "24.11";
}

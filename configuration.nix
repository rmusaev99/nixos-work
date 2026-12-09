{ config, googleChrome, idePackage, lib, nvimConfig, nvimTools, pkgs, rustTools, ... }:

let
  cursorSize = 24;
  gtkSettings = ''
    [Settings]
    gtk-application-prefer-dark-theme=true
    gtk-cursor-theme-name=Adwaita
    gtk-cursor-theme-size=${toString cursorSize}
  '';
in
{
  # VM resources (used by build-vm)
  virtualisation.vmVariant.virtualisation.cores = 4;
  virtualisation.vmVariant.virtualisation.memorySize = 4096;

  # Boot
  imports = [ ./hardware-configuration.nix ];
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/BOOT";
    fsType = "vfat";
    options = [ "umask=0077" ];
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
  services.gvfs.enable = true;
  programs.thunar.enable = true;
  security.polkit.enable = true;

  # Fonts
  fonts.packages = with pkgs; [ jetbrains-mono font-awesome ];

  environment.pathsToLink = [ "/share/icons" ];

  # Wayland env vars — WLR_NO_HARDWARE_CURSORS needed for QEMU
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    WLR_NO_HARDWARE_CURSORS = "1";
    XCURSOR_THEME = "Adwaita";
    XCURSOR_SIZE = toString cursorSize;
  };

  environment.etc."xdg/gtk-3.0/settings.ini".text = gtkSettings;
  environment.etc."xdg/gtk-4.0/settings.ini".text = gtkSettings;

  programs.dconf.profiles.user.databases = [
    {
      settings."org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        cursor-size = lib.gvariant.mkInt32 cursorSize;
      };
    }
  ];

  # System packages
  # Note: codex + claude-code install after boot via: npm i -g @openai/codex @anthropic-ai/claude-code
  environment.systemPackages = rustTools ++ nvimTools ++ (with pkgs; [
    adwaita-icon-theme
    jq
    idePackage
    gcc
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
    googleChrome
    sway-launcher-desktop
    wl-clipboard
    grim
    slurp
    bluetuith
    htop
    unzip
    wget
    timewarrior
  ]);

  virtualisation.docker.enable = true;

  systemd.user.services.nvim-config = {
    description = "Install the initial Neovim configuration";
    wantedBy = [ "default.target" ];
    path = [ pkgs.coreutils ];
    unitConfig.ConditionUser = "rm";
    serviceConfig.Type = "oneshot";
    script = ''
      config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}"
      destination="$config_dir/nvim"
      if [ -e "$destination" ] || [ -L "$destination" ]; then
        exit 0
      fi

      mkdir -p -- "$config_dir"
      staging=$(mktemp -d "$config_dir/.nvim-install.XXXXXX")
      trap 'rm -rf -- "$staging"' EXIT
      cp -R -- ${nvimConfig}/. "$staging/"
      chmod -R u+rwX -- "$staging"
      mv -T -n -- "$staging" "$destination"
    '';
  };

  services.keyd = {
    enable = true;
    keyboards.default.settings.meta = {
      # Use clipboard shortcuts that cannot turn into terminal interrupts.
      c = "C-insert";
      v = "S-insert";
      t = "C-t";
      w = "C-f4";
    };
  };

  # Sway config (system-wide fallback at /etc/sway/config)
  environment.etc."sway/config".text = ''
    output eDP-1 scale 1.5
    output * bg #000000 solid_color
    seat seat0 xcursor_theme Adwaita ${toString cursorSize}

    set $mod Mod4
    set $term ghostty
    set $launcher_id io.github.rmusaev99.Launcher
    set $menu ghostty --class=$launcher_id --gtk-single-instance=false --confirm-close-surface=always --gtk-custom-css=/etc/xdg/ghostty/launcher.css -e sway-launcher-desktop

    # Export the Sway display to D-Bus services before GTK starts.
    exec dbus-update-activation-environment --systemd DISPLAY WAYLAND_DISPLAY SWAYSOCK XDG_CURRENT_DESKTOP && $term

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
    bindsym Mod1+Tab focus next
    bindsym Mod1+Shift+Tab focus prev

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
    input type:keyboard {
      repeat_delay 170
      repeat_rate 72
    }

    # Launcher floating window
    for_window [app_id="^io[.]github[.]rmusaev99[.]Launcher$"] floating enable, sticky enable, resize set 600 400, move position center
    for_window [class="^io[.]github[.]rmusaev99[.]Launcher$"] floating enable, sticky enable, resize set 600 400, move position center

    bar {
      position top
      swaybar_command ${pkgs.writeShellScript "launch-waybar" ''
        exec ${pkgs.waybar}/bin/waybar --config /etc/xdg/waybar/config --style /etc/xdg/waybar/style.css "$@"
      ''}
    }
  '';

  environment.etc."xdg/waybar/config".text = builtins.toJSON {
    layer = "top";
    position = "top";
    height = 28;
    modules-left = [ "sway/workspaces" ];
    modules-center = [ "clock" ];
    modules-right = [ "network" "pulseaudio" "battery" ];

    clock.format = "{:%H:%M}";
    clock.tooltip-format = "{:%A, %d %B %Y}";
    network = {
      format-wifi = " {signalStrength}%";
      format-ethernet = "";
      format-disconnected = "";
    };
    pulseaudio = {
      format = "Vol {volume}%";
      format-muted = "Muted";
    };
    battery = {
      format = "{icon} {capacity}%";
      format-charging = " {capacity}%";
      format-icons = [ "" "" "" "" "" ];
      states.critical = 15;
    };
  };

  environment.etc."xdg/waybar/style.css".text = ''
    * {
      font-family: "JetBrains Mono", "Font Awesome 6 Free", monospace;
      font-size: 11px;
    }

    window#waybar {
      background: #000;
      color: #eee;
    }

    #workspaces button {
      min-width: 0;
      padding: 0 5px;
      border-radius: 0;
      color: #aaa;
    }

    #workspaces button.focused {
      background: transparent;
      color: #fff;
      font-weight: bold;
    }

    #workspaces button.urgent, #battery.critical {
      color: #ff8a80;
    }

    #network, #pulseaudio, #battery {
      padding: 0 8px;
    }
  '';

  environment.etc."xdg/ghostty/launcher.css".text = ''
    window.terminal-window {
      background-color: #000;
      border: 1px solid #3f3f46;
      border-radius: 8px;
      padding: 4px;
    }
  '';

  # Ghostty 1.1 discovers this config through the user XDG config path.
  systemd.tmpfiles.rules = [
    "d /home/rm/.config - rm users -"
    "d /home/rm/.config/ghostty - rm users -"
    "L /home/rm/.config/ghostty/config - rm users - /etc/xdg/ghostty/config"
  ];

  environment.etc."xdg/ghostty/config".text = ''
    background = #000000
    background-opacity = 1
    foreground = #ffffff
    cursor-color = #ffffff
    gtk-titlebar = false
    resize-overlay = never
    keybind = super+c=copy_to_clipboard
    keybind = super+v=paste_from_clipboard
    keybind = shift+insert=paste_from_clipboard
    keybind = ctrl+t=new_tab
    keybind = ctrl+f4=close_tab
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
    extraGroups = [ "wheel" "video" "audio" "input" "networkmanager" "docker" ];
    shell = pkgs.bash;
    initialPassword = "nixos";
  };

  security.sudo.wheelNeedsPassword = true;

  # Enable flakes for the installed system
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  system.stateVersion = "24.11";
}

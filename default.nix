# VelociDrone (PatchKit launcher, Linux build).
#
# The launcher updates itself: it downloads the patcher and the game into the
# folder it runs from. So the original files stay in the Nix store and are
# copied to a writable folder (~/.local/share/velocidrone) at startup, and
# everything runs inside an FHS environment so the downloaded Unity binaries work.
#
# The launcher can't be downloaded without logging in, so add it to the store
# once per machine, from the unpacked production-launcher-debian folder:
#
#   nix-store --add-fixed sha256 Launcher launcher.dat
{
  lib,
  requireFile,
  buildFHSEnv,
  writeShellScript,
  makeDesktopItem,
}:

let
  pname = "velocidrone";
  version = "1.3.0"; # launcher version; the game itself updates on its own

  addMessage = file: ''
    The VelociDrone ${file} is not in the Nix store.
    Download the Linux (Debian) launcher from your VelociDrone account,
    unpack it, and from that folder run:

      nix-store --add-fixed sha256 Launcher launcher.dat
  '';

  launcher = requireFile {
    name = "Launcher";
    sha256 = "4ef6dc5385d82d3786c3a47872524edaa74cd507b953ce23c87a3e9761adc5b8";
    message = addMessage "Launcher";
  };

  launcherDat = requireFile {
    name = "launcher.dat";
    sha256 = "c8ab74a6afc1621bdbfb02272cad2c6dde66a6c878f8b3d85ce2b91823aebcce";
    message = addMessage "launcher.dat";
  };

  start = writeShellScript "velocidrone-start" ''
    set -eu
    dir="''${VELOCIDRONE_HOME:-''${XDG_DATA_HOME:-$HOME/.local/share}/velocidrone}"
    mkdir -p "$dir"

    stamp="$dir/.nix-launcher"
    want="${launcher} ${launcherDat}"
    if [ ! -x "$dir/Launcher" ] || [ ! -f "$dir/launcher.dat" ] ||
      [ "$(cat "$stamp" 2>/dev/null)" != "$want" ]; then
      install -m755 ${launcher} "$dir/Launcher"
      install -m644 ${launcherDat} "$dir/launcher.dat"
      printf '%s\n' "$want" >"$stamp"
    fi

    cd "$dir"
    exec ./Launcher "$@"
  '';

  desktopItem = makeDesktopItem {
    name = pname;
    desktopName = "VelociDrone";
    comment = "FPV drone racing simulator";
    exec = "@bin@";
    tryExec = "@bin@";
    icon = "applications-games";
    categories = [ "Game" "Simulation" ];
  };
in
buildFHSEnv {
  inherit pname version;

  targetPkgs =
    pkgs: with pkgs; [
      # launcher (statically linked Qt 5)
      zlib
      libxcb
      libx11
      libxi
      fontconfig
      freetype
      glib
      libGL
      stdenv.cc.cc.lib

      # PatchKit patcher (Unity + bundled Mono)
      coreutils
      findutils
      icu
      libgdiplus
      openssl

      # the game (Unity)
      vulkan-loader
      libxcursor
      libxrandr
      libxinerama
      libxext
      libxrender
      libxxf86vm
      libxscrnsaver
      libxkbcommon
      wayland
      alsa-lib
      libpulseaudio
      udev # radio controllers / joysticks
      SDL2
      dbus
      gtk3
      gdk-pixbuf
      cairo
      pango
      atk
      libpng
      expat
      util-linux # libuuid
      sqlite # game settings/track DB; without it the game hangs on the logo
      espeak-ng # voice announcements (RTVoice calls `espeak`)
    ];

  runScript = start;

  extraInstallCommands = ''
    mkdir -p "$out/share/applications"
    substitute ${desktopItem}/share/applications/${pname}.desktop \
      "$out/share/applications/${pname}.desktop" \
      --subst-var-by bin "$out/bin/${pname}"
    chmod 444 "$out/share/applications/${pname}.desktop"
  '';

  meta = {
    description = "VelociDrone FPV drone racing simulator (PatchKit launcher)";
    homepage = "https://www.velocidrone.com";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = pname;
  };
}

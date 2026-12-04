{
  lib,
  stdenv,
  cmake,
  ninja,
  pkg-config,
  qt6,
  openssl,
  libpulseaudio,
  # Avoid `src`: callPackage may inject nixpkgs' `src` argument.
  source ? ./.,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "librepods";
  version = "0.1";

  src = source;

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    qt6.wrapQtAppsHook
  ];

  buildInputs = [
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtconnectivity
    qt6.qttools
    openssl
    libpulseaudio
  ];

  doCheck = true;

  cmakeFlags = [
    (lib.cmakeBool "BUILD_TESTING" finalAttrs.doCheck)
  ];

  # main.cpp doesn't search the Nix store, so add the installed translation path.
  postPatch = ''
    substituteInPlace main.cpp \
      --replace-fail '"/usr/share/openpods/translations",' \
        "\"$out/share/openpods/translations\", \"/usr/share/openpods/translations\","
  '';

  preCheck = ''
    export HOME=$(mktemp -d)
    export QT_QPA_PLATFORM=offscreen
  '';

  postInstall = ''
    substituteInPlace $out/share/systemd/user/librepods.service \
      --replace-fail '%h/.local/bin/librepods' "$out/bin/librepods"
  '';

  # Wrapping librepods-ctl changes argv[0], breaking its command-name detection.
  dontWrapQtApps = true;

  postFixup = ''
    wrapQtApp $out/bin/librepods
  '';

  meta = {
    description = "Patched Linux AirPods daemon for the AirPods Noctalia plugin";
    homepage = "https://github.com/kavishdevar/librepods";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "librepods";
  };
})

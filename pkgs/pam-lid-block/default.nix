{
  lib,
  stdenv,
  fetchFromGitHub,
  pkg-config,
  systemdLibs,
  pam,
}:
/**
  * @name pkgs/pam-lid-block/default.nix
  * @description PAM module and helper to skip fingerprint authentication when laptop lid is closed.
  * Both query systemd-logind via D-Bus. lib/security/pam_lid_block.so returns PAM_AUTHINFO_UNAVAIL
  * when the lid is closed; bin/check-lid exits 0 when closed and 1 when open.
*/
stdenv.mkDerivation rec {
  pname = "pam-lid-block";
  version = "0.2.0";

  src = fetchFromGitHub {
    owner = "shini4i";
    repo = "pam-lid-block";
    rev = "v0.2.0";
    hash = "sha256-b3vKbXWoGqv2KGVSoU5nBpF6nKawhlosGGgpSx9FQvA=";
  };

  nativeBuildInputs = [ pkg-config ];

  buildInputs = [
    systemdLibs
    pam
  ];

  dontConfigure = true;

  buildPhase = ''
    runHook preBuild

    $CC -O2 -Wall -Wextra -fstack-protector-strong -fPIE \
        -DVERSION=\"${version}\" \
        $(pkg-config --cflags libsystemd) \
        -o check-lid src/check-lid.c \
        -pie $(pkg-config --libs libsystemd)

    $CC -O2 -Wall -Wextra -fstack-protector-strong -fPIC -fvisibility=hidden -shared \
        $(pkg-config --cflags libsystemd pam) \
        -o pam_lid_block.so src/pam_lid_block.c \
        -Wl,-z,relro,-z,now -Wl,--no-undefined $(pkg-config --libs libsystemd pam)

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    install -Dm755 check-lid $out/bin/check-lid
    install -Dm755 pam_lid_block.so $out/lib/security/pam_lid_block.so

    runHook postInstall
  '';

  meta = with lib; {
    description = "PAM module and helper to skip fingerprint authentication when laptop lid is closed";
    longDescription = ''
      Queries systemd-logind via D-Bus to determine if the laptop lid is
      closed, so fingerprint authentication can be skipped in clamshell mode
      where the fingerprint scanner is physically inaccessible.

      lib/security/pam_lid_block.so (PAM module):
      - PAM_AUTHINFO_UNAVAIL: Lid is CLOSED - fingerprint unavailable
      - PAM_IGNORE: Lid is OPEN or error - proceed with fingerprint

      bin/check-lid (pam_exec.so helper):
      - 0: Lid is CLOSED - skip fingerprint
      - 1: Lid is OPEN or error - proceed with fingerprint
    '';
    homepage = "https://github.com/shini4i/pam-lid-block";
    license = licenses.gpl3Only;
    maintainers = [ ];
    platforms = platforms.linux;
    mainProgram = "check-lid";
  };
}

self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.librepods;
in
{
  options.services.librepods = {
    enable = lib.mkEnableOption "the librepods AirPods daemon";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.librepods;
      defaultText = lib.literalExpression "librepods.packages.\${system}.librepods";
      description = "The librepods package to run the daemon from.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    systemd.user.services.librepods = {
      description = "librepods AirPods daemon";

      # The compositor here has no systemd session integration, so graphical-session.target never fires.
      wantedBy = [ "default.target" ];

      # Qt enables category debug output by default, and the BLE advertisement line fires several times a second.
      environment.QT_LOGGING_RULES = "openpods.debug=false";

      serviceConfig = {
        Type = "simple";
        ExecStart = "${lib.getExe cfg.package} --headless";
        # BlueZ may still be coming up, and the AAP link drops when the AirPods walk off.
        Restart = "on-failure";
        RestartSec = 5;

        # The status file carries the AirPods identity, so nothing the daemon creates is world-readable.
        UMask = "0077";
        # systemd bind-mounts these two writable, which is what carves them out of the read-only home.
        StateDirectory = "librepods";
        StateDirectoryMode = "0700";
        ConfigurationDirectory = "AirPodsTrayApp";
        ConfigurationDirectoryMode = "0700";
        ProtectSystem = "strict";
        # strict leaves /home, /root and /run/user to ProtectHome, so home needs this line.
        ProtectHome = "read-only";
        # ProtectHome takes /run/user too, and the control socket has to live there.
        ReadWritePaths = [ "%t" ];
        PrivateTmp = true;
        NoNewPrivileges = true;
        CapabilityBoundingSet = [ "" ];
        RestrictSUIDSGID = true;
        RestrictNamespaces = true;
        LockPersonality = true;
        SystemCallArchitectures = "native";
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectKernelLogs = true;
        ProtectControlGroups = true;
        ProtectClock = true;
        ProtectHostname = true;
        # BlueZ takes AF_BLUETOOTH, the HCI address-type probe takes AF_NETLINK, everything else is a local socket.
        RestrictAddressFamilies = [
          "AF_UNIX"
          "AF_BLUETOOTH"
          "AF_NETLINK"
        ];
      };
    };
  };
}

{
  lib,
  config,
  inputs,
  isLinux,
  pkgs,
  ...
}:

let
  sopsFolder = toString inputs.nix-secrets + "/sops";
  platform = if isLinux then "nixos" else "darwin";
  platformModules = "${platform}Modules";

  home =
    user:
    if isLinux then
      (if user.username == "root" then "/root" else "/home/${user.username}")
    else
      "/Users/${user.username}";

  # Post-quantum (ML-KEM-768 + X25519) host key, created on first activation if missing
  pqKeyFile = "/var/lib/sops-nix/key.txt";
  generatePqKey = ''
    if [[ ! -f ${pqKeyFile} ]]; then
      echo generating post-quantum age key...
      mkdir -p ${dirOf pqKeyFile}
      ${pkgs.age}/bin/age-keygen -pq -o ${pqKeyFile}
    fi
  '';
in
{
  imports = [
    inputs.sops-nix.${platformModules}.sops
  ];

  sops = {
    defaultSopsFile = "${sopsFolder}/${config.hostSpec.hostname}.yaml";
    validateSopsFiles = false;

    age = {
      keyFile = pqKeyFile;
      # sops-nix only wires generate-age-key into activation ordering on NixOS; overridden below to use -pq
      generateKey = isLinux;
      # shortcut: ssh-derived X25519 key kept during PQ migration, set to [ ] once .sops.yaml has no ssh-derived host keys
      sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    };
  };

  sops.secrets =
    lib.foldl
      (
        acc: spec:
        acc
        // {
          # These age keys are are unique for the user on each host and are generated on their own (i.e. they are not derived
          # from an ssh key).
          "keys/age_${spec.username}" = {
            owner = config.users.users.${spec.username}.name;
            #inherit (config.users.users.${spec.username}) group;
            # We need to ensure the entire directory structure is that of the user...
            path = "${home spec}/.config/sops/age/keys.txt";
            key = "keys/age";
          };
          # extract password/username to /run/secrets-for-users/ so it can be used to create the user
          "passwords/${spec.username}" = {
            sopsFile = "${sopsFolder}/shared.yaml";
            neededForUsers = true;
          };
        }
        // (
          if isLinux then
            {
              "yubikey/login/${config.hostSpec.hostname}/${spec.username}" = lib.mkIf (spec.use_yubikey) {
                owner = config.users.users.${spec.username}.name;
                #inherit (config.users.users.${spec.username}) group;

                sopsFile = "${sopsFolder}/shared.yaml";
                path = "${home spec}/.config/Yubico/u2f_keys";
              };
            }
          else
            { }
        )
      )
      {
        "store_key/private" = {
          sopsFile = "${sopsFolder}/shared.yaml";
          owner = "root";
          group = "wheel";
        };

        "store_key/public" = {
          sopsFile = "${sopsFolder}/shared.yaml";
          owner = "root";
          group = "wheel";
        };
      }
      config.hostSpec.users;

  system.activationScripts = lib.foldl (
    acc: spec:
    acc
    // {
      "sopsSetAgeKeyOwnership_${spec.username}" =
        let
          ageFolder = "${home spec}/.config/sops/age";
          keyFolder = "${home spec}/.config/Yubico";
        in
        ''
          mkdir -p ${ageFolder} || true
          mkdir -p ${keyFolder} || true
        '';
    }
  ) (
    if isLinux then
      # upstream generate-age-key runs plain age-keygen (X25519 only)
      { generate-age-key = lib.mkForce (lib.stringAfter [ ] generatePqKey); }
    else
      # sops-nix runs its install script in postActivation (mkAfter)
      { postActivation.text = lib.mkBefore generatePqKey; }
  ) config.hostSpec.users;
}
// lib.optionalAttrs isLinux {
  # sops writes keys.txt as the user, but parent dirs would otherwise be root-owned on first setup
  systemd.tmpfiles.rules = lib.concatMap (spec: [
    "d ${home spec}/.config 0755 ${spec.username} users -"
    "d ${home spec}/.config/sops 0755 ${spec.username} users -"
    "d ${home spec}/.config/sops/age 0755 ${spec.username} users -"
  ]) config.hostSpec.users;
}

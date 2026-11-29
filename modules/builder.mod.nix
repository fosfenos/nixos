top@{ inputs, lib, ... }:
let
  inherit (lib.attrsets) attrValues filterAttrs;
  inherit (lib.lists)
    concatMap
    elem
    filter
    head
    last
    optional
    singleton
    ;
  inherit (lib.modules) mkDefault;
  inherit (lib.options) mkOption;
  inherit (lib.types) nullOr submodule;
  inherit (lib.types.dns) label;

  # Schema of `nix.buildMachines` entries, read from a bare NixOS evaluation through public
  # option paths only. Bound here so it is evaluated once rather than once per node.
  buildMachine =
    (inputs.nixpkgs.lib.nixosSystem {
      modules = singleton { _module.check = false; };
    }).options.nix.buildMachines.type.nestedTypes.elemType.getSubModules;

  # Nodes that declare a BUILDER but no SYSTEM. Nothing else reads them, so the
  # whole tree is walked; children are the attributes named by a lowercase label.
  unmanaged =
    let
      walk =
        node:
        optional (node.BUILDER != null && node.SYSTEM == null) node.HOSTNAME
        ++ (
          node
          |> filterAttrs (name: _: label.check name)
          |> attrValues
          |> concatMap walk
        );
    in
    walk top.config.flake.dns;
in
{
  # Only machines of this flake build: each builder is trusted, so its outputs
  # reach every other machine unsigned, and the flake configures both ends.
  dns.node =
    { config, ... }:
    {
      options.BUILDER = mkOption {
        type =
          nullOr
          <| submodule {
            imports = buildMachine;

            hostName = mkDefault config.HOSTNAME;

            # The user `nix.sshServe` creates on the builder, below.
            protocol = mkDefault "ssh-ng";
            sshUser = mkDefault "nix-ssh";

            # It builds for its own platform and offers its own features
            # (`big-parallel`, `kvm`, ...) unless told otherwise.
            systems = mkDefault <| singleton config.NIXOS.pkgs.stdenv.hostPlatform.system;
            supportedFeatures = mkDefault config.NIXOS.config.nix.settings.system-features;
          };
        default = null;
        description = "Configuration for using this machine as a Nix remote builder. The node must define `SYSTEM`. Port and host key come from the SSH config generated from the tree; each machine authenticates with its own host key, so `sshKey` must stay unset.";
      };
    };

  flake.nixosModules.base = top.config.flake.nixosModules.builder;
  flake.nixosModules.builder =
    { config, node, ... }:
    {
      nix.distributedBuilds = mkDefault <| config.nix.buildMachines != [ ];

      # Offloads only with a host key the builders authorize (`nix.sshServe.keys`
      # below), to reachable builders, and never to itself.
      nix.buildMachines =
        top.config.flake.dns.SYSTEMS
        |> filter (
          {
            BUILDER,
            HOSTNAME,
            SSH_PORT,
            ...
          }:
          # Itself first: skipping it must not read its own SSH configuration.
          HOSTNAME != node.HOSTNAME && node.SSH_HOST_KEY != null && BUILDER != null && SSH_PORT != null
        )
        |> map ({ BUILDER, ... }: BUILDER // { sshKey = head config.age.identityPaths; });

      # BUILDER SIDE
      # Builds run as the restricted `nix-ssh` user, trusted so it accepts the
      # unsigned inputs the other machines copy over.
      nix.sshServe = {
        enable = node.BUILDER != null;
        protocol = "ssh-ng";
        write = true;
        trusted = true;

        # The host keys the other machines authenticate with, as above.
        keys =
          top.config.flake.dns.SYSTEMS
          |> filter ({ HOSTNAME, SSH_HOST_KEY, ... }: HOSTNAME != node.HOSTNAME && SSH_HOST_KEY != null)
          |> map ({ SSH_HOST_KEY, ... }: SSH_HOST_KEY);
      };

      assertions = [
        {
          # Reachable: known host key and generated SSH config (`ssh-client`).
          assertion = node.BUILDER == null || node.SSH_PORT != null;
          message = "${node.HOSTNAME} declares BUILDER, so it needs an A record, an SSH_HOST_KEY and an SSH server.";
        }
        {
          # Clients always offload with their host key, the only one builders authorize.
          assertion = node.BUILDER == null || node.BUILDER.sshKey == null;
          message = "${node.HOSTNAME} sets BUILDER.sshKey, but machines authenticate with their own host key.";
        }
        {
          # The port comes from the generated SSH config, which matches only these names.
          assertion =
            node.BUILDER == null
            || elem node.BUILDER.hostName [
              (last node.FQDN)
              node.HOSTNAME
            ];
          message = "${node.HOSTNAME} sets BUILDER.hostName to ${node.BUILDER.hostName}, but only `${last node.FQDN}` or `${node.HOSTNAME}` get its SSH port.";
        }
        {
          assertion = unmanaged == [ ];
          message = "BUILDER without SYSTEM on ${toString unmanaged}: builders must be machines of this flake.";
        }
      ];
    };
}

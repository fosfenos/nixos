top: {
  perSystem =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib.meta) getExe';
    in
    {
      packages.rescue = top.config.flake.nixosConfigurations.rescue.config.system.build.isoImage;

      packages.flash-rescue =
        let
          inherit (pkgs) util-linux;
        in
        pkgs.writers.writeNuBin "flash-rescue" /* nu */ ''
          # Writes the rescue ISO to a USB stick and adds a `keys` partition after it.
          # Bundles already on the stick's `keys` partition survive the rewrite.
          def main [device: path] {
            if not (is-admin) {
              ^${getExe' pkgs.systemd "run0"} $env.CURRENT_FILE $device
              return
            }

            let disk = ^${getExe' util-linux "lsblk"} --json --nodeps --output PATH,TYPE,TRAN,RM,SIZE,MODEL $device
              | from json | get blockdevices.0
            if $disk.type != "disk" or $disk.tran != "usb" or not $disk.rm {
              error make { msg: $"($device) is not a removable USB disk: ($disk)" }
            }

            let parts = ^${getExe' util-linux "lsblk"} --json --list --output PATH,TYPE,LABEL,MOUNTPOINTS $device
              | from json | get blockdevices | where type == part
            let mounted = $parts | where { $in.mountpoints | compact | is-not-empty }
            if ($mounted | is-not-empty) {
              error make { msg: $"unmount first: ($mounted | get path | str join ', ')" }
            }

            print $"Writing the rescue ISO to ($disk.path) \(($disk.model), ($disk.size)\)."
            if (input "Erase it? [y/N] " | str lowercase) != "y" {
              return
            }

            # Bundles are encrypted, but RAM keeps them off every persistent disk anyway.
            let saved = mktemp --directory --tmpdir-path /dev/shm
            let mnt = mktemp --directory --tmpdir-path /dev/shm
            let old = $parts | where label == keys
            if ($old | is-not-empty) {
              ^${getExe' util-linux "mount"} --read-only $old.0.path $mnt
              glob ($mnt | path join "*.tar.age") | each { |file| cp $file $saved }
              ^${getExe' util-linux "umount"} $mnt
            }

            ^${getExe' pkgs.coreutils "dd"} $"if=(glob ${config.packages.rescue}/iso/*.iso | first)" $"of=($disk.path)" bs=4M status=progress conv=fsync

            # Default start and size: the rest of the stick after the ISO.
            "," | ^${getExe' util-linux "sfdisk"} --append --no-reread --no-tell-kernel $disk.path

            # udev still probes the fresh ISO, so a whole-table reread fails as busy;
            # `partx` updates the kernel one partition at a time instead.
            ^${getExe' pkgs.systemd "udevadm"} settle
            ^${getExe' util-linux "partx"} --update $disk.path
            ^${getExe' pkgs.systemd "udevadm"} settle

            let keys = ^${getExe' util-linux "lsblk"} --json --list --output PATH,TYPE $disk.path
              | from json | get blockdevices | where type == part | last | get path
            ^${getExe' pkgs.e2fsprogs "mkfs.ext4"} -F -L keys $keys

            let bundles = glob ($saved | path join "*")
            if ($bundles | is-empty) {
              print "No bundles to restore: copy the bundles made by `dns.arpa.home.<host>.keys` to the `keys` partition."
            } else {
              ^${getExe' util-linux "mount"} $keys $mnt
              $bundles | each { |file| cp $file $mnt }
              print (ls $mnt | where type == file)
              ^${getExe' util-linux "umount"} $mnt
            }

            rm --recursive --permanent $saved $mnt
          }
        '';
    };
}

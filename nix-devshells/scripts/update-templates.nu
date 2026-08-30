def main [] {
  glob templates/*/flake.nix
  | path dirname
  | each {|dir|
      print $"Updating ($dir)"
      nix flake update --flake $"path:($dir)"
  }
}

{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      home.packages = [
        (pkgs.curl.override {
          gnutlsSupport = false;
          opensslSupport = true;
          rustlsSupport = false;

          brotliSupport = true;
          zlibSupport = true;
          zstdSupport = true;

          c-aresSupport = true;

          http2Support = true;
          http3Support = true;

          gsaslSupport = true;

          idnSupport = true;
          ldapSupport = true;
          pslSupport = true;
          scpSupport = true;
          websocketSupport = true;
        })

        (pkgs.xh.override {
          withNativeTls = false;
        })

        pkgs.dig
        pkgs.doggo
        pkgs.inetutils
      ];
    };
}

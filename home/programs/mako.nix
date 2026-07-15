{ ... }:
{
  services.mako = {
    enable = true;

    settings = {
      layer = "overlay";
      anchor = "top-right";

      width = 320;
      padding = "10";
      border-size = 2;
      border-radius = 4;

      default-timeout = 5000;
    };
  };
}

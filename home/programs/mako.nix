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

      background-color = "#F2EDE8";
      text-color = "#302B2B";
      border-color = "#B8AAA2";
    };
  };
}

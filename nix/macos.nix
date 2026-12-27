# macOS preferences. Only values changed from the macOS defaults are set; removing one here does not reset it.
{ ... }:
{
  networking.applicationFirewall = {
    enable = true;
    enableStealthMode = true;
  };

  system.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      AppleShowScrollBars = "Always";
    };
    dock = {
      tilesize = 34;
      magnification = true;
      largesize = 69;
      # Quick Note.
      wvous-br-corner = 14;
    };
    finder.FXPreferredViewStyle = "clmv";
    screencapture.location = "~/Downloads";
  };
}

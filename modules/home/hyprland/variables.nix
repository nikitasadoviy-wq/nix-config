{ ... }:
{
  # Keep session defaults non-invasive. Individual applications can opt in
  # to Wayland when their own compatibility has been verified.
  home.sessionVariables = {
    EDITOR = "micro";
    DIRENV_LOG_FORMAT = "";
    GTK_THEME = "Colloid-Green-Dark-Gruvbox";
    GRIMBLAST_HIDE_CURSOR = "0";
  };
}

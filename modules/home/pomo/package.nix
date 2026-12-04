{ lib, buildGoModule, fetchFromGitHub }:

buildGoModule {
  pname = "pomo";
  version = "1.2.1";

  src = fetchFromGitHub {
    owner = "Bahaaio";
    repo = "pomo";
    rev = "v1.2.1";
    hash = "sha256-gQ7bHQGaQPujpOwVdcwKgiYQjUECi/Pjt5LKwa1v1J8=";
  };

  vendorHash = "sha256-kbTYq4Xc86bcmNMhInq1rwYTbGRmu2TEXT2e7bqT5YY=";

  meta = {
    description = "Customizable TUI Pomodoro timer with ASCII art, progress bar, notifications, and stats";
    homepage = "https://github.com/Bahaaio/pomo";
    license = lib.licenses.mit;
    mainProgram = "pomo";
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
  };
}

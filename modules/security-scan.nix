# Local vulnerability + secret scanning (`nix-scan`), run weekly by launchd.
# Only findings that weren't in the previous scan trigger a notification.
{ pkgs, homeDir, ... }:

let
  nix-scan = pkgs.writeShellApplication {
    name = "nix-scan";
    runtimeInputs = with pkgs; [
      coreutils
      git
      gitleaks
      nix
      python3
      sbomnix
      terminal-notifier
    ];
    text = ''
      # usage: nix-scan [min-severity]   (CVSS score, default 7 = high + critical)
      min=''${1:-7}
      repo="${homeDir}/nix-home"
      state="${homeDir}/.local/state/nix-scan"
      mkdir -p "$state"
      tmp=$(mktemp -d)
      trap 'rm -rf "$tmp"' EXIT

      fail() {
        echo "nix-scan: $1" >&2
        terminal-notifier -title "nix-scan failed" -message "$1" >/dev/null || true
        exit 1
      }

      echo "Scanning installed packages (takes a minute or two)..."
      vulnxscan /run/current-system --out "$tmp/vulns.csv" >"$state/vulnxscan.log" 2>&1 \
        || fail "vulnxscan failed, see $state/vulnxscan.log"
      [ -s "$tmp/vulns.csv" ] || fail "vulnxscan wrote no report, see $state/vulnxscan.log"

      echo "Scanning nix-home history for secrets..."
      gitleaks git "$repo" --redact --no-banner --exit-code 0 --log-level error \
        --report-format json --report-path "$tmp/leaks.json" || fail "gitleaks failed"

      cp "$tmp/vulns.csv" "$state/vulns.csv"
      summary=$(python3 ${./security-scan.py} "$tmp/vulns.csv" "$tmp/leaks.json" "$state/seen.json" "$min")
      echo "$summary"
      echo
      echo "Full report: $state/vulns.csv"

      new=$(echo "$summary" | tail -n 1)
      case "$new" in
        "No new findings") ;;
        *) terminal-notifier -title "nix-scan" -message "$new. Run nix-scan for details." >/dev/null || true ;;
      esac
    '';
  };
in
{
  environment.systemPackages = [ nix-scan ];

  # Sundays at 11:00; launchd runs it on wake if the Mac was asleep
  launchd.user.agents.nix-scan.serviceConfig = {
    ProgramArguments = [ "${nix-scan}/bin/nix-scan" ];
    StartCalendarInterval = [
      {
        Weekday = 0;
        Hour = 11;
        Minute = 0;
      }
    ];
    ProcessType = "Background";
    StandardOutPath = "${homeDir}/.logs/nix-scan.log";
    StandardErrorPath = "${homeDir}/.logs/nix-scan.log";
  };
}

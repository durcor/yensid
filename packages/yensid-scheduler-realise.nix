{
  writeShellApplication,
  coreutils,
  nix,
}:

writeShellApplication {
  name = "yensid-scheduler-realise";
  runtimeInputs = [
    coreutils
    nix
  ];
  text = ''
    usage() {
      echo "usage: yensid-scheduler-realise DRV_PATH..." >&2
      printf "       printf '%%s\\n' DRV_PATH... | yensid-scheduler-realise\n" >&2
    }

    die() {
      echo "yensid-scheduler-realise: $*" >&2
      exit 1
    }

    is_drv_path() {
      case "$1" in
        /nix/store/*.drv) return 0 ;;
        *) return 1 ;;
      esac
    }

    paths=()

    if [ "$#" -gt 0 ]; then
      paths=("$@")
    else
      while IFS= read -r path; do
        [ -n "$path" ] || continue
        paths+=("$path")
      done
    fi

    [ "''${#paths[@]}" -gt 0 ] || {
      usage
      exit 1
    }

    for path in "''${paths[@]}"; do
      is_drv_path "$path" || die "expected an absolute /nix/store/*.drv path, got '$path'"
    done

    nix-store --realise "''${paths[@]}"
  '';
}

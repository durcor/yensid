{
  writeShellApplication,
  coreutils,
  nix,
  openssh,
}:

writeShellApplication {
  name = "yensid-build";
  runtimeInputs = [
    coreutils
    nix
    openssh
  ];
  text = ''
    usage() {
      cat >&2 <<'EOF'
    usage: yensid-build --scheduler HOST --identity KEY [--out-link result] DRV_PATH

    Build a local /nix/store/*.drv path through a yensid scheduler.
    EOF
    }

    die() {
      echo "yensid-build: $*" >&2
      exit 1
    }

    scheduler=
    identity=
    out_link=
    args=()

    while [ "$#" -gt 0 ]; do
      case "$1" in
        --scheduler)
          [ "$#" -ge 2 ] || die "--scheduler requires a value"
          scheduler="$2"
          shift 2
          ;;
        --identity)
          [ "$#" -ge 2 ] || die "--identity requires a value"
          identity="$2"
          shift 2
          ;;
        --out-link)
          [ "$#" -ge 2 ] || die "--out-link requires a value"
          out_link="$2"
          shift 2
          ;;
        --help|-h)
          usage
          exit 0
          ;;
        --)
          shift
          while [ "$#" -gt 0 ]; do
            args+=("$1")
            shift
          done
          ;;
        -*)
          die "unknown option '$1'"
          ;;
        *)
          args+=("$1")
          shift
          ;;
      esac
    done

    [ -n "$scheduler" ] || die "--scheduler is required"
    [ -n "$identity" ] || die "--identity is required"
    [ "''${#args[@]}" -eq 1 ] || die "expected exactly one DRV_PATH"

    drv="''${args[0]}"
    case "$drv" in
      /nix/store/*.drv) ;;
      *) die "expected an absolute /nix/store/*.drv path, got '$drv'" ;;
    esac
    [ -e "$drv" ] || die "derivation path does not exist locally: $drv"

    copy_user=builder-ssh
    submit_user=yensid-submit
    copy_store="ssh-ng://$copy_user@$scheduler"
    ssh_opts="-i $identity -o BatchMode=yes"

    requisites="$(mktemp)"
    outputs="$(mktemp)"
    cleanup() {
      rm -f "$requisites" "$outputs"
    }
    trap cleanup EXIT

    nix-store --query --requisites "$drv" > "$requisites"
    NIX_SSHOPTS="$ssh_opts" nix copy --to "$copy_store" --stdin < "$requisites"

    printf '%s\n' "$drv" | ssh -i "$identity" -o BatchMode=yes "$submit_user@$scheduler" > "$outputs"

    NIX_SSHOPTS="$ssh_opts" nix copy --no-check-sigs --from "$copy_store" --stdin < "$outputs"

    if [ -n "$out_link" ]; then
      output_count="$(grep -cve '^[[:space:]]*$' "$outputs")"
      [ "$output_count" -eq 1 ] || die "--out-link requires exactly one realized output, got $output_count"
      output_path="$(cat "$outputs")"
      ln -sfnT "$output_path" "$out_link"
    fi

    cat "$outputs"
  '';
}

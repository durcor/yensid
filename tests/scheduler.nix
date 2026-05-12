{ pkgs, lib, ... }:
let
  installTestKey = keyFile: {
    source = keyFile;
    mode = "700";
  };

  installSchedulerBuilderKey = keyFile: {
    source = keyFile;
    mode = "400";
    user = "builder-ssh";
  };

  clientConfig =
    { nodes, pkgs, ... }:
    {
      config = {
        nix = {
          settings.substituters = lib.mkForce [ ];
          settings.max-jobs = 0;
          extraOptions = "experimental-features = nix-command flakes";
        };

        environment.etc."ssh/client" = installTestKey ./fixtures/clientSshKey;

        programs.ssh.extraConfig = ''
          Host scheduler
            HostName ${nodes.scheduler.networking.primaryIPAddress}
            StrictHostKeyChecking no
            UserKnownHostsFile /dev/null
        '';

        environment.systemPackages = [
          (pkgs.callPackage ../packages/yensid-build.nix { })
          (pkgs.writeShellApplication {
            name = "run-yensid-build";
            runtimeInputs = [
              pkgs.coreutils
              pkgs.nix
              (pkgs.callPackage ../packages/yensid-build.nix { })
            ];
            text = ''
              set -o errexit
              marker="$1"
              expr="$(mktemp)"
              cat > "$expr" <<'EOF'
              { marker, bash, coreutils }:
              derivation {
                name = "yensid-test-''${marker}";
                system = "x86_64-linux";
                builder = "''${bash}/bin/bash";
                args = [
                  "-c"
                  "PATH=''${coreutils}/bin; sleep 4; host=$(cat /proc/sys/kernel/hostname); mkdir -p /tmp/yensid-builds; echo ''${marker}:$host >> /tmp/yensid-builds/log; echo $host > $out"
                ];
              }
              EOF
              drv="$(nix-instantiate "$expr" --argstr marker "$marker" --arg bash ${pkgs.bash} --arg coreutils ${pkgs.coreutils})"
              yensid-build --scheduler scheduler --identity /etc/ssh/client --out-link "result-$marker" "$drv" >/dev/null
              readlink -f "result-$marker"
              cat "result-$marker"
            '';
          })
        ];
      };
    };

  caConfig = {
    imports = [ ../modules/ca.nix ];
    config = {
      yensid.ca = {
        enable = true;
        builders = {
          builder1.sshPubKeyFile = ./fixtures/builder1SshKey.pub;
          builder2.sshPubKeyFile = ./fixtures/builder2SshKey.pub;
        };
      };
      environment.etc = {
        "ca-signing-key/ca-signing-key" = {
          source = ./fixtures/caKey;
          mode = "660";
          group = "signers";
        };
        "ssh/ssh_host_ed25519_key" = installTestKey ./fixtures/caHostKey;
      };
    };
  };

  builderConfig =
    name: keyFile:
    { nodes, ... }:
    {
      imports = [ ../modules/builder.nix ];
      config = {
        nix.settings = {
          max-jobs = 1;
          sandbox = false;
          substituters = lib.mkForce [ ];
        };
        yensid.builder = {
          enable = true;
          inherit name;
          clientAuthorizedKeyFiles = [ ./fixtures/clientSshKey.pub ];
          caDomain = nodes.ca.networking.primaryIPAddress;
          caHostKey = ./fixtures/caHostKey.pub;
          sshClientKey = "/etc/ssh/ssh_host_ed25519_key";
        };
        environment.etc."ssh/ssh_host_ed25519_key" = installTestKey keyFile;
      };
    };
in
pkgs.testers.runNixOSTest {
  name = "schedulerTest";

  nodes = {
    client1 = clientConfig;
    client2 = clientConfig;
    ca = caConfig;

    scheduler =
      { nodes, ... }:
      {
        imports = [ ../modules/scheduler.nix ];
        config = {
          nix.settings.substituters = lib.mkForce [ ];

          yensid.scheduler = {
            enable = true;
            clientAuthorizedKeyFiles = [ ./fixtures/clientSshKey.pub ];
            builders = {
              builder1 = {
                hostName = nodes.builder1.networking.primaryIPAddress;
                systems = [ "x86_64-linux" ];
                sshKey = "/etc/ssh/scheduler-builder-key";
              };
              builder2 = {
                hostName = nodes.builder2.networking.primaryIPAddress;
                systems = [ "x86_64-linux" ];
                sshKey = "/etc/ssh/scheduler-builder-key";
              };
            };
          };

          environment.etc."ssh/scheduler-builder-key" = installSchedulerBuilderKey ./fixtures/clientSshKey;

          programs.ssh.knownHosts.yensid-builders = {
            hostNames = [
              nodes.builder1.networking.primaryIPAddress
              nodes.builder2.networking.primaryIPAddress
            ];
            publicKeyFile = ./fixtures/caKey.pub;
            certAuthority = true;
          };

          programs.ssh.extraConfig = ''
            Host ${nodes.builder1.networking.primaryIPAddress} ${nodes.builder2.networking.primaryIPAddress}
              StrictHostKeyChecking no
              UserKnownHostsFile /dev/null
          '';
        };
      };

    builder1 = builderConfig "builder1" ./fixtures/builder1SshKey;
    builder2 = builderConfig "builder2" ./fixtures/builder2SshKey;
  };

  testScript = ''
    import json

    def assert_no_failed_units(machine):
        (_, failed_units_str) = machine.systemctl("list-units --failed --output=json")
        failed_units = json.loads(failed_units_str)
        assert not failed_units, f"{machine.name} failed units: {', '.join([unit['unit'] for unit in failed_units])}"

    def start_build(machine, marker):
        machine.succeed(
            f"nohup sh -c 'run-yensid-build {marker} >/tmp/{marker}.out 2>/tmp/{marker}.err; echo $? >/tmp/{marker}.status' >/tmp/{marker}.nohup 2>&1 &"
        )

    def wait_for_build(machine, marker):
        machine.wait_until_succeeds(f"test -e /tmp/{marker}.status", timeout=60)
        status = machine.succeed(f"cat /tmp/{marker}.status").strip()
        if status != "0":
            stderr = machine.succeed(f"cat /tmp/{marker}.err || true")
            raise Exception(f"{machine.name} build {marker} failed with status {status}: {stderr}")
        return machine.succeed(f"cat /tmp/{marker}.out").strip()

    def count_marker(machine, marker):
        return int(machine.succeed(
            f"if test -e /tmp/yensid-builds/log; then grep -c '^{marker}:' /tmp/yensid-builds/log || true; else echo 0; fi"
        ).strip())

    def total_marker(marker):
        return count_marker(builder1, marker) + count_marker(builder2, marker)

    def count_parallel(machine):
        return int(machine.succeed(
            "if test -e /tmp/yensid-builds/log; then grep -c '^parallel-' /tmp/yensid-builds/log || true; else echo 0; fi"
        ).strip())

    start_all()

    for machine in [builder1, builder2, ca, client1, client2, scheduler]:
        machine.wait_for_unit("multi-user.target")

    scheduler.wait_for_unit("sshd.service")
    builder1.wait_for_unit("sshd.service")
    builder2.wait_for_unit("sshd.service")

    for machine in [builder1, builder2, ca, client1, client2, scheduler]:
        assert_no_failed_units(machine)

    with subtest("concurrent requests for the same derivation share one backend build"):
        start_build(client1, "same")
        start_build(client2, "same")
        first = wait_for_build(client1, "same")
        second = wait_for_build(client2, "same")
        assert first == second
        assert total_marker("same") == 1

    with subtest("completed outputs are reused from the scheduler store"):
        before = total_marker("same")
        client1.succeed('out=$(readlink -f result-same); rm -f result-same; nix-store --delete "$out"')
        client1.succeed("run-yensid-build same")
        assert total_marker("same") == before

    with subtest("unrelated derivations can run on different backends"):
        start_build(client1, "parallel-a")
        start_build(client2, "parallel-b")
        wait_for_build(client1, "parallel-a")
        wait_for_build(client2, "parallel-b")
        assert total_marker("parallel-a") == 1
        assert total_marker("parallel-b") == 1
        assert count_parallel(builder1) >= 1
        assert count_parallel(builder2) >= 1

    with subtest("scheduler can use a healthy backend when another is unavailable"):
        builder1.systemctl("stop sshd.service")
        client1.succeed("run-yensid-build failover")
        assert count_marker(builder2, "failover") == 1
  '';
}

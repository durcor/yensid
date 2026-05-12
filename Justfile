scheduler-driver:
    nix build .#checks.x86_64-linux.schedulerTest.driverInteractive
    env -u XDG_RUNTIME_DIR TMPDIR=/tmp QEMU_OPTS="-display none" result/bin/nixos-test-driver --interactive

A previous agent produced the plan below to accomplish the user's task. Implement the plan in a fresh context. Treat the plan as the source of user
intent, re-read files as needed, and carry the work through implementation and verification.

# Smarter Remote Builder Plan

## Summary

Build on yensid’s NixOS module, SSH, CA, and VM-test foundation, but do **not** build the smart scheduler on top of HAProxy. HAProxy is useful for
opaque TCP load balancing; derivation-aware scheduling needs a Nix-aware component.

For v1, avoid writing a custom Nix protocol broker. Instead, make the yensid proxy host terminate `ssh-ng` and run a central Nix daemon with a
persistent store. That Nix daemon becomes the derivation-aware coordinator and delegates actual builds to backend builders using normal Nix
`buildMachines`.

Resulting flow:

`client -> scheduler/proxy ssh-ng -> scheduler Nix daemon -> backend builders`

This should deduplicate concurrent builds that reach the same scheduler because they share one Nix daemon/store/build graph.

## Key Changes

- Add a new yensid scheduler mode, preferably as `modules/scheduler.nix`, separate from the existing HAProxy `proxy` module.
- Configure the scheduler host as a real Nix remote builder:
  - OpenSSH enabled on the scheduler.
  - Dedicated restricted SSH user for clients.
  - `ForceCommand` runs `${config.nix.package}/bin/nix-daemon --stdio`.
  - Disable PTY, forwarding, tunneling, and X11 for that user.
  - Add authorized client keys via a yensid option.
  - Give the scheduler a persistent `/nix/store`.
- Configure the scheduler Nix daemon to delegate work:
  - `nix.distributedBuilds = true`.
  - `nix.settings.max-jobs = 0` by default, so the scheduler coordinates but does not build locally.
  - `nix.buildMachines` generated from configured backend builders.
  - Builder entries use `protocol = "ssh-ng"` by default.
- Extend or reuse the existing builder module so backend builders are valid remote build targets:
  - Ensure the backend SSH build user can invoke Nix remotely.
  - Ensure backend build users are trusted according to Nix’s requirements.
  - Keep existing CA/certificate support usable for scheduler-to-builder SSH.
- Keep the existing HAProxy proxy mode as legacy/simple-load-balancing mode.
  - Add assertions so `yensid.proxy.enable` and `yensid.scheduler.enable` do not both try to own port 22 on the same host.
  - Document that HAProxy mode is connection-aware, while scheduler mode is derivation-aware.
- Add public module options:
  - `yensid.scheduler.enable`
  - `yensid.scheduler.clientAuthorizedKeyFiles`
  - `yensid.scheduler.builders.<name>.hostName`
  - `yensid.scheduler.builders.<name>.systems`
  - `yensid.scheduler.builders.<name>.sshUser`
  - `yensid.scheduler.builders.<name>.sshKey`
  - `yensid.scheduler.builders.<name>.maxJobs`
  - `yensid.scheduler.builders.<name>.speedFactor`
  - `yensid.scheduler.builders.<name>.supportedFeatures`
  - `yensid.scheduler.builders.<name>.mandatoryFeatures`

## Behavior And Guarantees

- v1 deduplicates work only within one scheduler host.
- Duplicate requests for the same derivation/output through the same scheduler should share Nix’s existing active build state instead of being sent
independently to multiple builders.
- Completed outputs remain in the scheduler’s persistent store, so later clients can reuse them without rebuilding.
- Different derivations can still be distributed across backend builders by Nix’s normal remote builder scheduling.
- Multiple scheduler hosts are explicitly out of scope for v1 because they would need a shared lock/state layer.
- Semantically “similar” work is not deduplicated unless Nix sees it as the same derivation/output path.

## Test Plan

- Add a NixOS VM test with:
  - two client machines,
  - one scheduler host,
  - two backend builders.
- Concurrent dedupe test:
  - both clients request the same slow derivation at the same time,
  - the derivation writes a marker identifying which backend built it,
  - assert both clients succeed,
  - assert only one backend performed the build.
- Cache reuse test:
  - run the same build again after completion,
  - assert no backend rebuild occurs and the scheduler store serves the result.
- Parallelism test:
  - submit two unrelated slow derivations,
  - assert they can run on different backend builders.
- Failure test:
  - make one backend unavailable before scheduling,
  - assert the scheduler still builds on a healthy backend.
- Regression test:
  - keep the existing HAProxy load-balancing test for legacy `yensid.proxy`.

## Assumptions

- The first implementation target is a prototype scheduler, not a production HA multi-scheduler system.
- Existing Nix clients should keep using standard `buildMachines` with `protocol = "ssh-ng"`.
- A persistent store on the scheduler is acceptable and desired.
- yensid should be extended because its NixOS modules, CA flow, deployment examples, and VM tests are useful scaffolding.
- HAProxy should not be the smart scheduling layer; it can remain for the current simpler proxy mode.
- No dedicated yensid daemon or builder-side reporting agent is needed in v1. Those become relevant only for later multi-scheduler coordination, richer
telemetry, or custom policy beyond what Nix’s central daemon provides.

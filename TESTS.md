# Tests

Register of all tests, grouped by kind and sorted by the [FEATURES.md](FEATURES.md) number each test covers. `npm test` runs everything; the guard `tests/docs-contract.sh` fails when a feature has no test entry here or when any test carries a skip/xfail marker — tests are never skipped.

## End-to-end

The suite builds a child image through the real ONBUILD chain and runs it.

- **F2** `tests/run-e2e.sh` › child_builds_without_warnings — the ONBUILD steps of a child built without the cache print no warning; its dist-upgrade installs nothing the base removed.
- **F2** `tests/run-e2e.sh` › child_builds, packages_installed — a child image builds through the ONBUILD hooks and its `PACKAGES` (curl) are installed.
- **F2** `tests/run-e2e.sh` › configuration_commands_ran — the `CONFIGURATION_COMMANDS` really ran as root during the child build.
- **F3** `tests/run-e2e.sh` › child_runs_unprivileged — the child image runs as `somebody`, not root.

## Image contract

- **F1** `tests/dockerfile-contract.sh` › build_without_warnings, build_without_step_warnings — `docker build --check` finds no warning in the Dockerfile, and no step of a build without the cache prints a warning (perl, dpkg, apt).
- **F1** `tests/config-contract.sh` › apt_works, full_repo_set — apt is functional after minimization and multiverse is enabled.
- **F3** `tests/config-contract.sh` › runtime_user — user `somebody` exists with uid 1000.
- **F4** `tests/config-contract.sh` › no_systemd, no_dbus — the removed infrastructure is really gone (negative checks).
- **F5** `tests/config-contract.sh` › locale_generated, no_recommends, prompt_env — locale archive exists, apt installs without recommends, the prompt is preconfigured.

## Workflow contract

- **F6** `tests/workflow-contract.sh` of `mwaeckerlin/scratch` — the reusable workflow selects exactly the images a repository publishes; this repository calls it from `.github/workflows/docker.yml`.
- **F6** `tests/workflow-contract.sh` › shared_build, all_architectures — the workflow calls the shared workflow of `mwaeckerlin/scratch` and narrows none of its architectures amd64 and arm64.
- **F7** `tests/workflow-contract.sh` › push_branches, hourly_run_may_start_branches, hourly_run_starts_jammy_and_noble, master_tags_unchanged, create_branches_leaves_jammy_and_noble — a push to master, jammy or noble starts the workflow, its hourly run on master starts it on jammy and noble and on no other branch, no rule of `branch-tags` changes the tags of master, and `create-branches.sh` resets neither jammy nor noble.

## Runner contracts

These contracts check the test tools with synthetic Docker results; they do not replace the real image and E2E checks. Run them with `npm run test:ownership`.

- `tests/stack-ownership.sh` checks the actual runner and cleanup helpers with a fake Docker command. Failed container, volume or network listings, foreign owners, missing owner labels and mixed ownership leave the stack untouched. The volume/network cases include stacks with no containers and a successful cleanup control for owned resources. A held lock prevents a second invocation from changing the stack.
- `tests/stack-ownership.sh` checks that failed initial cleanup stops startup, successful cleanup preserves a successful result, failed final cleanup makes a successful run fail, and an existing failure keeps its exit status. Image lookup failure is distinct from a successful empty listing; cleanup removes only the test image tags it owns.
- `tests/image-check.sh` builds the private images passed to the image or configuration contract. The E2E runner builds its own stack images. The ownership suite checks the build/contract identity, the lock shared with the runner, successful empty image listings and failed image removal.
- `tests/stack-ownership.sh` interrupts the actual image-check wrapper during its build and contract. It requires exit status 143 and checked cleanup, including failed image listing or removal. The lock remains held until the foreground command and cleanup end. A copy without the cleanup trap demonstrates that the trap causes tag removal.
- `tests/unprivileged-contract.sh`, run by `npm run test:unprivileged`, checks helper Dockerfiles and configured Compose user values. The ownership fixtures cover missing users, later root declarations and explicit root overrides, plus valid unprivileged controls. The ONBUILD child still executes its build configuration as root and runs as the unprivileged product user.

Run the full regression with `npm test`; individual groups have their own package.json scripts.

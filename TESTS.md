# Tests

Register of all tests, grouped by kind and sorted by the [FEATURES.md](FEATURES.md) number each test covers. `npm test` runs everything; the guard `tests/docs-contract.sh` fails when a feature has no test entry here or when any test carries a skip/xfail marker — tests are never skipped.

## End-to-end

The suite builds a child image through the real ONBUILD chain and runs it.

- **F2** `tests/run-e2e.sh` › child_builds_without_warnings — the ONBUILD steps of a child built without the cache print no warning; its dist-upgrade installs nothing the base removed.
- **F2** `tests/run-e2e.sh` › child_builds, packages_installed — a child image builds through the ONBUILD hooks and its `PACKAGES` (curl) are installed.
- **F2** `tests/run-e2e.sh` › configuration_commands_ran: the child contains `/etc/e2e-config-marker`, created by its configured build command.
- **F3** `tests/run-e2e.sh` › child_runs_unprivileged — the child image runs as `somebody`, not root.

## Image contract

- **F1** `tests/dockerfile-contract.sh` › build_without_warnings, build_without_step_warnings — `docker build --check` finds no warning in the Dockerfile, and no step of a build without the cache prints a warning (perl, dpkg, apt).
- **F1** `tests/config-contract.sh` › apt_works, full_repo_set — apt is functional after minimization and multiverse is enabled.
- **F3** `tests/config-contract.sh` › runtime_user — user `somebody` exists with uid 1000.
- **F4** `tests/config-contract.sh` › no_systemd, no_dbus — the removed infrastructure is really gone (negative checks).
- **F4** `tests/config-contract.sh` › no_pebble: `/usr/bin/pebble` and `/var/lib/pebble` of the parent image are gone; pebble belongs to no package, so no upgrade would replace its Go runtime (negative check, mwaeckerlin/ubuntu-base#1).
- **F5** `tests/config-contract.sh` › locale_generated, no_recommends, prompt_env — locale archive exists, apt installs without recommends, the prompt is preconfigured.

## Workflow contract

- **F6** `tests/pipeline-contract.sh` › test_reads_built_image — no npm script named `test` or `test:*`, no pre or post script and no script they call with `npm run` builds an image, so the test step of the pipeline tests the image of its build step (regression: `npm run build` inside `test:contract` built the image a second time and resolved its parent images again).
- **F6** `tests/workflow-contract.sh` of `mwaeckerlin/scratch` — the reusable workflow selects exactly the images a repository publishes; this repository calls it from `.github/workflows/docker.yml`.
- **F6** `tests/workflow-contract.sh` › shared_build, all_architectures — the workflow calls the shared workflow of `mwaeckerlin/scratch` and narrows none of its architectures amd64 and arm64.
- **F7** `tests/workflow-contract.sh` › push_branches, hourly_run_may_start_branches, hourly_run_starts_jammy_and_noble, master_tags_unchanged, create_branches_leaves_jammy_and_noble — a push to master, jammy or noble starts the workflow, its hourly run on master starts it on jammy and noble and on no other branch, no rule of `branch-tags` changes the tags of master, and `create-branches.sh` resets neither jammy nor noble.

## Runner contracts

These contracts check the test tools with synthetic Docker results; they do not replace the real image and E2E checks. Run them with `npm run test:ownership`.

- `tests/stack-ownership.sh` checks the actual runner and cleanup helpers with a fake Docker command. Failed container, volume or network listings, foreign owners, missing owner labels and mixed ownership leave the stack untouched. The volume/network cases include stacks with no containers and a successful cleanup control for owned resources. A held lock prevents a second invocation from changing the stack.
- `tests/stack-ownership.sh` checks that failed initial cleanup stops startup, successful cleanup preserves a successful result, failed final cleanup makes a successful run fail, and an existing failure keeps its exit status. Image lookup failure is distinct from a successful empty listing; cleanup removes only the test image tags it owns.
- `tests/image-check.sh` builds the private images passed to the image or configuration contract. The E2E runner builds its own stack images. The ownership suite checks the build/contract identity, the lock shared with the runner, successful empty image listings and failed image removal.
- `tests/stack-ownership.sh` interrupts the actual image-check wrapper during its build and contract. It requires exit status 143 and checked cleanup, including failed image listing or removal. The lock remains held until the foreground command and cleanup end. A copy without the cleanup trap demonstrates that the trap causes tag removal.
- `contract_gets_exactly_the_images_the_build_made` checks the private build reference received by the contract. `lock_stays_held_while_the_cleanup_removes_the_tag_and_is_free_after` checks admission during delayed cleanup and after exit. `cleanup_removes_only_the_tags_of_this_wrapper_and_leaves_a_foreign_tag` checks the selected removal references. `interrupt_during_the_{build,contract}_ends_with_130_and_removes_the_tags` exercises INT alongside the TERM cases `signal_during_the_{build,contract}_removes_the_tags_and_keeps_143_with_failing_{none,rm,ls}`. `mutant_wrapper_without_the_exit_trap_leaves_the_tags_behind` removes the trap in a temporary copy.
- `whoami_run_that_succeeds_with_somebody_passes_the_check`, `whoami_run_that_prints_somebody_and_fails_fails_the_check` and `whoami_run_that_succeeds_with_another_user_fails_the_check` exercise the actual E2E user observation with successful, failed and wrong-user responses.
- `tests/unprivileged-contract.sh`, run by `npm run test:unprivileged`, checks helper Dockerfiles and configured Compose user values. The ownership fixtures cover missing users, later root declarations and explicit root overrides, plus valid unprivileged controls. The ONBUILD child still executes its build configuration as root and runs as the unprivileged product user.

- Cleanup ignores subsequent INT and TERM signals until removal finishes. `second_term_during_the_removal_does_not_end_the_wrapper_and_the_lock_stays_held` observes a second TERM during active removal, the held checkout lock, completed removal and later lock release with exit `143`. `mutant_that_resets_int_and_term_before_the_cleanup_is_ended_by_the_second_signal` restores default signal actions in a temporary copy and demonstrates early termination.

- `second_int_during_the_removal_does_not_end_the_wrapper_and_the_lock_stays_held` exercises a second INT during image-check cleanup. Its mutant restores only INT handling and must end before removal finishes; the original TERM status remains 143.
- `second_{INT,TERM}_during_the_runner_cleanup_does_not_end_it_and_the_lock_stays_held` exercises the E2E runner's own cleanup after a TERM during its build. Both cases require completed image removal before runner exit, a held lock during cleanup, a free lock afterwards and status 143. `mutant_with_the_old_stack_finish_is_ended_by_a_second_{INT,TERM}` removes the protection in a temporary copy.

Run the full regression with `npm test`; individual groups have their own package.json scripts.

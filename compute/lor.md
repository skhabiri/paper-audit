# Compute target: lor (Mirendil's Lor Compute)

Lor Compute runs GPU work on the organization's clusters through the `lor` command line tool (signed in with
`lor login`). Every run needs approval on a card in the Lor app, which shows cluster, GPU type, count, tier,
estimated time and cost. Docs: https://lor.mirendil.dev, pages "GPU compute" and "Compute recipes".

- **See what exists:** `lor compute clusters` lists clusters and GPU types for this organization.
- **Job or instance:**
  - a **job** (container image + command that ends by itself) suits `work/run.sh full`: no shell, output in the
    logs, a maximum runtime per attempt;
  - a **GPU instance** gives a shell through `lor compute instance ssh <id> -- <command>`; it expires after 1 day
    unless set otherwise.
- **Tier:** preemptible is cheaper but can be stopped when the cluster is busy; make `run.sh` resume from
  checkpoints, or use nonpreemptible for short, must-finish runs.
- **Files:** there is no scp. Send the bundle through stdin (`lor compute instance ssh <id> -- 'cat > bundle.tar.gz'
  < bundle.tar.gz`), in chunks of a few MB with a sha256 check for large bundles, and bring results back the same
  way. Jobs read inputs from storage set in the job spec.
- **Watch and stop:** poll `lor compute get --job-id <id>` at long intervals; the job does not report the command's
  exit code, so `run.sh` must print `EXIT_CODE=<n>`. Stop instances with `lor compute instance stop` and record the
  cost from `lor compute usage`.
- **Secrets:** `lor compute secret create`, mounted through the job spec; never in the bundle.

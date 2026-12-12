# Compute target: azure (Azure GPU virtual machines)

- **Needs:** the `az` CLI signed in (`az account show`), GPU quota for the VM family in the chosen region (often 0
  by default: check "Usage + quotas").
- **GPU to VM size:** T4 = Standard_NC4as_T4_v3 (and larger), A100 = Standard_NC24ads_A100_v4 or ND A100 v4,
  H100 = Standard_NC40ads_H100_v5 or ND H100 v5. Spot VMs are cheaper but can be evicted.
- **Start:** propose an `az vm create` command (Data Science VM or an Ubuntu image with the NVIDIA driver extension,
  size, SSH key, NSG rule for my IP only) with the hourly price, and run it only after my OK. Or I create it in the
  portal and give you the host.
- **Run:** follow `compute/ssh.md`.
- **Stop:** `az vm delete` (or `az group delete` for a resource group made only for this run) after the results are
  back; `az vm deallocate` stops GPU billing but keeps the disk. Ask me which.

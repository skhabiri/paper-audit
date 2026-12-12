# Compute target: aws (Amazon EC2 GPU instances)

- **Needs:** the `aws` CLI signed in (`aws sts get-caller-identity`), a region with GPU quota (new accounts often
  have 0 for GPU instances: check Service Quotas, "Running On-Demand G and VT instances" / "P instances").
- **GPU to instance type:** T4 = g4dn, A10G = g5, L4 = g6, L40S = g6e, A100 = p4d / p4de, H100 = p5, H200 = p5e.
  Pick the smallest size with enough GPUs and memory; spot instances are cheaper but can be reclaimed.
- **Start:** propose an `aws ec2 run-instances` command (AWS Deep Learning AMI, instance type, key pair, security
  group with SSH from my IP only, disk size) with the hourly price, and run it only after my OK. Or I start it in
  the console and give you the host.
- **Run:** follow `compute/ssh.md` (user `ubuntu` on the Deep Learning AMI).
- **Stop:** `aws ec2 terminate-instances --instance-ids <id>` after the results are back (stopped instances still
  bill for their disks). Confirm with `aws ec2 describe-instances` that it is terminated.

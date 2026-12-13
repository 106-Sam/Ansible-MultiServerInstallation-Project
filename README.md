# Ansible-MultiServerInstallation-Project

*Task: Ansible – Nginx Installation on Multiple OS*

🔹 Configure 3 servers: 1 Ansible Master and 2 Worker Nodes.

🔹 Use Ubuntu on one worker and Red Hat Linux on the other.

🔹 Write a single Ansible playbook to install Nginx on both workers.

🔹 Verify Nginx installation and service status.

*Expected Outcome:* Install Nginx on both workers using a single playbook.

---


# Ansible Multi-Server Installation Project — Terraform Infrastructure

Automated AWS infrastructure provisioning using modular Terraform to spin up an **Ansible Control Node (Master)** and **two Managed Nodes (Ubuntu & RHEL)** with passwordless SSH and an auto-generated Ansible inventory.

> **Project Status:** `Terraform-Infrastructure/` is complete. Ansible playbooks (`Ansible/`) are currently in progress.

---

## Architecture Overview

The Terraform configuration provisions a custom VPC and deploys 3 `t3.micro` EC2 instances using `for_each`, then automatically configures the control node via a `null_resource` provisioner:

* **Networking (`modules/vpc`)**: Custom VPC, Internet Gateway, Public Subnet, Route Table, and Route Table Association.
* **Security (`modules/security_group`)**:
  * `ansible-sg`: Allows inbound SSH (port 22) for accessing the control node.
  * `worknode-sg`: Allows inbound SSH (port 22) **only from `ansible-sg`** (security group chaining, no public SSH exposure on worker nodes).
* **Compute & Auto-Configuration (`modules/compute`)**:
  * `master` (`ansible-master`) — Ubuntu
  * `worknode1` (`worknode-1`) — Ubuntu
  * `worknode2` (`worknode-2`) — Red Hat Enterprise Linux (RHEL)
  * **Automated Setup (`null_resource`)**: Installs Ansible on `master`, generates an `ed25519` SSH keypair (`~/.ssh/ansible_key`), distributes the public key to both worker nodes over their private IPs, populates `/etc/ansible/hosts`, and verifies connectivity with `ansible all -m ping`.

---

## Directory Structure

```text
Ansible-MultiServerInstallation-Project/
├── Ansible/                        # (In Progress) Ansible playbooks & roles
└── Terraform-Infrastructure/
    ├── main.tf                     # Root module calling vpc, security_group, compute + S3 backend
    ├── variable.tf                 # Root input variables
    ├── terraform.tfvars            # Variable values (CIDRs, AMIs, region, profile)
    ├── output.tf                   # Exposes VPC ID, Subnet IDs, and EC2 IPs
    └── modules/
        ├── vpc/                    # VPC, Subnet, IGW, Route Table
        ├── security_group/         # ansible-sg & worknode-sg
        └── compute/                # EC2 instances (for_each) + remote-exec setup

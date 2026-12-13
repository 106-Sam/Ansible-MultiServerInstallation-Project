# Ansible Multi-Server Installation Project (AWS + Terraform + Ansible)

Automated provisioning of a multi-server AWS infrastructure using modular **Terraform**, designed to bootstrap an **Ansible Control Node (Master)** and two **Worker Nodes** for multi-server configuration management.

🔹 Configure 3 servers: 1 Ansible Master and 2 Worker Nodes.

🔹 Use Ubuntu on one worker and Red Hat Linux on the other.

🔹 Write a single Ansible playbook to install Nginx on both workers.

🔹 Verify Nginx installation and service status.

*Expected Outcome:* Install Nginx on both workers using a single playbook.


## Project Status

| Phase | Component | Status |
| :--- | :--- | :--- |
| **Phase 1** | AWS Infrastructure & Ansible Master Bootstrapping (Terraform) | Completed |
| **Phase 2** | Ansible Inventory, Passwordless SSH & Multi-Server Playbooks | In Progress |
*Task: Ansible – Nginx Installation on Multiple OS*

---

## Architecture Overview

Running this Terraform configuration provisions the following AWS resources in `ap-southeast-2` (Sydney) by default:

* **Networking (`modules/vpc`):**
  * Custom VPC (`ansible-vpc` — `10.0.0.0/16`)
  * Public Subnet (`ansible-sb` — `10.0.1.0/24` in `ap-southeast-2a`)
  * Internet Gateway (`ansible-igw`) and Public Route Table (`ansible-rt`) with `0.0.0.0/0` routing
* **Security Groups (`modules/security_group`):**
  * `ansible-sg` (Master Node): Allows inbound SSH (`TCP 22`) from `anywhere_cidr` and all outbound traffic.
  * `worknode-sg` (Worker Nodes): Allows inbound SSH (`TCP 22`) **only from `ansible-sg`**, inbound HTTP (`TCP 80`) from `anywhere_cidr`, and all outbound traffic.
* **Compute & Bootstrapping (`modules/compute`):**
  * **1x Ansible Master** (`ansible-master` — `t3.micro`, Ubuntu, attached to `ansible-sg`)
  * **2x Worker Nodes** (`worknode-1`, `worknode-2` — `t3.micro`, attached to `worknode-sg`)
  * **Automated Master Provisioning (`null_resource`):** Connects via SSH to `ansible-master`, installs Ansible via PPA, sets up `/etc/ansible`, copies the EC2 `.pem` key, and generates a dedicated RSA key pair (`/home/ubuntu/.ssh/ansible_key`) for Ansible communication.

---

## Project Structure

```text
Ansible-MultiServerInstallation-Project/
├── main.tf                     # Root provider, S3 backend & module calls
├── variable.tf                 # Root input variable declarations
├── output.tf                   # Root outputs (VPC ID, Subnet ID, EC2 details)
├── terraform.tfvars            # Environment-specific variable values
└── modules/
    ├── vpc/
    │   ├── main.tf             # VPC, Subnet, IGW, Route Table & Association
    │   ├── variable.tf
    │   └── output.tf
    ├── security_group/
    │   ├── main.tf             # ansible-sg and worknode-sg rules
    │   ├── variable.tf
    │   └── output.tf
    └── compute/
        ├── main.tf             # EC2 instances (for_each) & Ansible master provisioner
        ├── variable.tf
        └── output.tf
```

---

## Prerequisites

Before you start, make sure you have:

* An **AWS Account** with IAM permissions to create VPCs, EC2 instances, Security Groups, and (optionally) access S3.
* **Terraform** (`>= 1.0`) installed — [Install Terraform](https://developer.hashicorp.com/terraform/downloads)
* **AWS CLI v2** installed — [Install AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
* An **EC2 Key Pair** in your target AWS region.

---

## Step-by-Step Setup (For First-Time Visitors)

Follow every step below to adapt this repository to your own AWS account.

### 1. Clone the Repository

```bash
git clone https://github.com/106-Sam/Ansible-MultiServerInstallation-Project.git
cd Ansible-MultiServerInstallation-Project
```

### 2. Configure Your AWS CLI Profile

This project uses a named AWS CLI profile (`3-tier-arch` by default). Configure it using your IAM Access Key and Secret Key:

```bash
aws configure --profile 3-tier-arch
```

Enter your credentials when prompted:

```text
AWS Access Key ID [None]: <YOUR_ACCESS_KEY_ID>
AWS Secret Access Key [None]: <YOUR_SECRET_ACCESS_KEY>
Default region name [None]: ap-southeast-2
Default output format [None]: json
```

> **Tip:** If you prefer using your existing `default` profile or a different profile name, just update `aws_profile` in `terraform.tfvars` in Step 5.

### 3. Configure the Terraform Backend (`main.tf`)

By default, `main.tf` stores state in an S3 bucket (`3-tier-app132`). Since S3 bucket names are globally unique, you **must** choose one of these two options:

* **Option A — Use your own S3 bucket:** Create an S3 bucket in your AWS account and update `main.tf`:
  ```hcl
  terraform {
    backend "s3" {
      bucket = "<YOUR_UNIQUE_S3_BUCKET_NAME>"
      key    = "ansible.tfstate"
      region = "ap-southeast-2"
    }
  }
  ```
* **Option B — Use local state (quickest for testing):** Comment out or delete the entire `terraform { backend "s3" { ... } }` block in `main.tf`.

### 4. Set Up the SSH Key Pair

The compute module (`modules/compute/main.tf`) expects an AWS EC2 Key Pair named **`Kali`** and a matching local private key at **`~/.ssh/Kali.pem`**.

* **Option A — Match the default name:**
  1. Create an EC2 Key Pair named `Kali` in AWS (`ap-southeast-2`) and download `Kali.pem`.
  2. Move it to `~/.ssh/` and restrict permissions:
     ```bash
     mv /path/to/Kali.pem ~/.ssh/Kali.pem
     chmod 400 ~/.ssh/Kali.pem
     ```
* **Option B — Use your own key pair name:**
  Update the key name and path in `modules/compute/main.tf` in **all four places**:
  * `key_name = "<YOUR_KEY_NAME>"` (inside `aws_instance.ansible-server`)
  * `private_key = file("~/.ssh/<YOUR_KEY>.pem")` (inside `connection`)
  * `source = "~/.ssh/<YOUR_KEY>.pem"` and `destination = "/home/ubuntu/.ssh/<YOUR_KEY>.pem"` (inside `provisioner "file"`)
  * `chmod 400 /home/ubuntu/.ssh/<YOUR_KEY>.pem` (inside `provisioner "remote-exec"`)

### 5. Review and Update `terraform.tfvars`

Update `terraform.tfvars` to match your setup:

| Variable | Default Value | What to Change |
| :--- | :--- | :--- |
| `aws_profile` | `"3-tier-arch"` | Match the AWS CLI profile name from Step 2. |
| `aws_region` | `"ap-southeast-2"` | Change if you want to deploy in another AWS region. |
| `AZone` | `"ap-southeast-2a"` | Must be a valid Availability Zone inside your `aws_region`. |
| `vpc_cidr` | `"10.0.0.0/16"` | Keep as default or adjust if needed. |
| `ansible_sb_cidr` | `"10.0.1.0/24"` | Must fall within `vpc_cidr`. |
| `anywhere_cidr` | `["0.0.0.0/0"]` | For better security, restrict SSH to your IP (e.g., `["<YOUR_PUBLIC_IP>/32"]`). |
| `ami_id` | `["ami-0b987af074c2b722b", "ami-0b533647b383f15d4"]` | **Region-specific.** If you change `aws_region`, replace both IDs with valid AMIs for your region. **`ami_id[0]` must be an Ubuntu AMI** (the provisioner connects as `ubuntu` and uses `apt`). `ami_id[1]` is used for `worknode-1` and `worknode-2`. |

### 6. Deploy the Infrastructure

Initialize Terraform, validate the configuration, preview the plan, and apply:

```bash
terraform init
terraform validate
terraform plan
terraform apply 
```

Type `yes` when prompted. Terraform will create the VPC, security groups, and all three EC2 instances, then automatically install Ansible on `ansible-master`.

---

## Expected Outputs

Once `terraform apply` completes, Terraform displays:

* `vpc-id` — ID of the created VPC
* `ansible-sb-id` — ID of the created public subnet
* `ansible-server-details` — A map containing `name`, `instance_id`, `instance_type`, `public_ip`, and `private_ip` for `master`, `worknode1`, and `worknode2`

You can view these outputs anytime with:

```bash
terraform output
```

---

## Verify the Ansible Master Setup

SSH into `ansible-master` using the public IP from the Terraform output:

```bash
ssh -i ~/.ssh/Kali.pem ubuntu@<ANSIBLE_MASTER_PUBLIC_IP>
```

Confirm Ansible and the generated SSH keys are ready:

```bash
ansible --version
ls -la /etc/ansible
ls -la ~/.ssh/
```

You should see Ansible installed, `/etc/ansible` owned by `ubuntu`, and both `Kali.pem` and `ansible_key` / `ansible_key.pub` inside `~/.ssh/`.

---

## Phase 2: Ansible Configuration (Coming Soon)

The next phase of this project will add:
* Dynamic/static Ansible inventory setup for `worknode-1` and `worknode-2`
* Passwordless SSH distribution from `ansible-master` to worker nodes
* Automated multi-server installation playbooks (packages, web servers, and service configuration)

---

## Cleanup

To avoid ongoing AWS charges when you are done testing, destroy all resources created by Terraform:

```bash
terraform destroy --auto-approve
```

Type `yes` when prompted to confirm deletion.

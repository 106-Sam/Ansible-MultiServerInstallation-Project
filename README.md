# Ansible Multi-Server Installation Project (AWS + Terraform + Ansible)

End-to-end automated provisioning and configuration of a multi-OS AWS infrastructure using modular **Terraform** and **Ansible**. Running a single `terraform apply` provisions the VPC, Security Groups, and three EC2 instances (an Ubuntu Ansible Master, an Ubuntu Worker Node, and a RHEL Worker Node), configures passwordless SSH between them, dynamically generates the Ansible inventory, and deploys **Nginx** with OS-specific web pages across both Linux distributions.

Youtube Execution Demo - [click here](https://youtu.be/1IOdVOo-qOE)

## Project Status

| Phase | Component | Status |
| :--- | :--- | :--- |
| **Phase 1** | AWS Infrastructure & Ansible Master Bootstrapping (Terraform) | Completed |
| **Phase 2** | Passwordless SSH, Dynamic Inventory & Multi-OS Nginx Role (Ansible) | Completed |

## Architecture Overview

![alt text](Screenshots/architecture-diagram.png)

Running this project provisions the following AWS resources in `ap-southeast-2` (Sydney) by default:

* **Networking (`modules/vpc`):**
  * Custom VPC (`ansible-vpc` — `10.0.0.0/16`)
  * Public Subnet (`ansible-sb` — `10.0.1.0/24` in `ap-southeast-2a`)
  * Internet Gateway (`ansible-igw`) and Public Route Table (`ansible-rt`) with `0.0.0.0/0` routing
* **Security Groups (`modules/security_group`):**
  * `ansible-sg` (Master Node): Allows inbound SSH (`TCP 22`) from `anywhere_cidr` and all outbound traffic.
  * `worknode-sg` (Worker Nodes): Allows inbound SSH (`TCP 22`) **only from `ansible-sg`**, inbound HTTP (`TCP 80`) from `anywhere_cidr`, and all outbound traffic.
* **Compute & Automated Provisioning (`modules/compute`):**
  * **1x Ansible Master** (`ansible-master` — `t3.micro`, Ubuntu, attached to `ansible-sg`)
  * **1x Debian/Ubuntu Worker** (`worknode-1` — `t3.micro`, Ubuntu, attached to `worknode-sg`)
  * **1x RedHat/RHEL Worker** (`worknode-2` — `t3.micro`, RHEL, attached to `worknode-sg`)
  * **End-to-End Bootstrapping (`null_resource`):** Connects via SSH to `ansible-master`, installs Ansible via PPA, generates `/home/ubuntu/.ssh/id_rsa`, distributes the public key to both worker nodes via `ssh-copy-id`, clones this repository, generates `Ansible/inventory.ini` with the private IPs of both worker nodes, and executes `ansible-playbook site.yml`.
* **Ansible Multi-OS Role (`Ansible/roles/nginxrole`):**
  * **OS-Aware Installation (`tasks/install.yml`):** Uses `apt` for `Debian` family (`worknode-1`) and `yum` for `RedHat` family (`worknode-2`) to install Nginx.
  * **OS-Aware Configuration (`tasks/config.yml`):** Deploys `index.html` to `/var/www/html/index.html` on Debian/Ubuntu, deploys `index1.html` to `/usr/share/nginx/html/index.html` on RedHat/RHEL, and starts/enables the `nginx` service.

## Project Structure

```text
Ansible-MultiServerInstallation-Project/
├── main.tf                             # Root provider, S3 backend & module calls
├── variable.tf                         # Root input variable declarations
├── output.tf                           # Root outputs (VPC ID, Subnet ID, EC2 details)
├── terraform.tfvars                    # Environment-specific variable values
├── modules/
│   ├── vpc/
│   │   ├── main.tf                     # VPC, Subnet, IGW, Route Table & Association
│   │   ├── variable.tf
│   │   └── output.tf
│   ├── security_group/
│   │   ├── main.tf                     # ansible-sg and worknode-sg rules
│   │   ├── variable.tf
│   │   └── output.tf
│   └── compute/
│       ├── main.tf                     # EC2 instances (for_each) & end-to-end provisioner
│       ├── variable.tf
│       └── output.tf
└── Ansible/
    ├── ansible.cfg                     # Inventory path, roles path & SSH key config
    ├── inventory.ini                   # Auto-generated during terraform apply
    ├── site.yml                        # Main playbook invoking nginxrole
    ├── index.html                      # Custom Nginx page for Debian/Ubuntu
    ├── index1.html                     # Custom Nginx page for RHEL
    └── roles/
        └── nginxrole/
            └── tasks/
                ├── main.yml            # Entry point (includes install.yml & config.yml)
                ├── install.yml         # Conditional apt / yum Nginx installation
                └── config.yml          # Conditional HTML copy & Nginx service startup
```

## Prerequisites

Before you start, make sure you have:

* An **AWS Account** with IAM permissions to create VPCs, EC2 instances, Security Groups, and (optionally) access S3.
* **Terraform** (`>= 1.0`) installed — [Install Terraform](https://developer.hashicorp.com/terraform/downloads)
* **AWS CLI v2** installed — [Install AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
* An **EC2 Key Pair** in your target AWS region.

## Step-by-Step Setup (For First-Time Visitors)

Follow every step below to adapt and run this project in your own AWS account.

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
  Update the key name and path in `modules/compute/main.tf` in **all five places**:
  * `key_name = "<YOUR_KEY_NAME>"` (inside `aws_instance.ansible-server`)
  * `private_key = file("~/.ssh/<YOUR_KEY>.pem")` (inside `connection`)
  * `source = "~/.ssh/<YOUR_KEY>.pem"` and `destination = "/home/ubuntu/.ssh/<YOUR_KEY>.pem"` (inside `provisioner "file"`)
  * `chmod 400 /home/ubuntu/.ssh/<YOUR_KEY>.pem` (inside `provisioner "remote-exec"`)
  * `ssh-add ~/.ssh/<YOUR_KEY>.pem` (inside `provisioner "remote-exec"`)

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
| `ami_id` | `["ami-0b987af074c2b722b", "ami-0b533647b383f15d4"]` | **Region-specific.** If you change `aws_region`, replace both IDs with valid AMIs for your region. **`ami_id[0]` must be an Ubuntu AMI** (used for `ansible-master` and `worknode-1`, connects as `ubuntu`). **`ami_id[1]` must be a RHEL AMI** (used for `worknode-2`, connects as `ec2-user`). |

### 6. Deploy Everything (Terraform + Ansible)

Initialize Terraform, validate the configuration, preview the plan, and apply:

```bash
terraform init
terraform validate
terraform plan
terraform apply
```

Type `yes` when prompted. Terraform will create the AWS infrastructure, bootstrap `ansible-master`, set up passwordless SSH to both worker nodes, generate `Ansible/inventory.ini`, and automatically run `ansible-playbook site.yml`.

## Expected Outputs

Once `terraform apply` completes, Terraform displays:

* `vpc-id` — ID of the created VPC
* `ansible-sb-id` — ID of the created public subnet
* `ansible-server-details` — A map containing `name`, `instance_id`, `instance_type`, `public_ip`, and `private_ip` for `master`, `worknode1`, and `worknode2`

You can view these outputs anytime with:

```bash
terraform output
```

## Verify the Deployment

### 1. Check the Nginx Web Servers in Your Browser

Grab the `public_ip` values for `worknode1` and `worknode2` from `terraform output` and open them in your browser:

* **Debian/Ubuntu Worker (`http://<WORKNODE1_PUBLIC_IP>`):**
  Displays: `The nginx server based on Debian Ubuntu Machines`

  ![alt text](Screenshots/image.png)


* **RHEL Worker (`http://<WORKNODE2_PUBLIC_IP>`):**
  Displays: `The nginx server based on RHEL`|

  ![alt text](Screenshots/image-1.png)

### 2. Inspect or Re-run Ansible from the Master Node (Optional)

SSH into `ansible-master` using its public IP:

```bash
ssh -i ~/.ssh/Kali.pem ubuntu@<ANSIBLE_MASTER_PUBLIC_IP>
```

Navigate to the Ansible directory to inspect the generated inventory or re-run the playbook:

```bash
cd ~/Ansible-MultiServerInstallation-Project/Ansible
cat inventory.ini
ansible -m ping linux
ansible-playbook site.yml
```

## Cleanup

To avoid ongoing AWS charges when you are done testing, destroy all resources created by Terraform:

```bash
terraform destroy
```

Type `yes` when prompted to confirm deletion.

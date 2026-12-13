provider "aws" {
  profile = var.aws_profile
  region  = var.aws_region
}
# backend for remote S3 tfstate file
terraform {
  backend "s3" {
    bucket = "3-tier-app132"
    key    = "ansible.tfstate"
    region = "ap-southeast-2"
  }
}

module "vpc"{
    source = "./modules/vpc/"

    vpc_cidr = var.vpc_cidr
    ansible_sb_cidr = var.ansible_sb_cidr
    AZone = var.AZone
}

module "security_group"{
    source = "./modules/security_group/"

    vpc_id = module.vpc.vpc-id
    anywhere_cidr = var.anywhere_cidr
}

module "compute"{
    source = "./modules/compute/"

    ami_id = var.ami_id
    subnet_id = module.vpc.subnet-id
    ansible_sg_id = module.security_group.ansible-sg-id
    worknode_sg_id = module.security_group.worknode-sg-id
}
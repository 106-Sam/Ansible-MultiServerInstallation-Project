variable "aws_region" {}
variable "aws_profile" {}
variable "vpc_cidr"{}
variable "ansible_sb_cidr" {}
variable "AZone" {}
variable "anywhere_cidr" {
    type = list(string)
}
# variable "subnet_id"{}
variable "ami_id"{
    type = list(string)
}

variable "vpc_cidr" {}
variable "ansible_sb_cidr"{}
variable "AZone"{}
variable "anywhere_cidr" {
    type = string
    default = "0.0.0.0/0"
}
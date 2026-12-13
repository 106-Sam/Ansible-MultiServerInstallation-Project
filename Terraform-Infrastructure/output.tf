output "vpc-id" {
  value = module.vpc.vpc-id
}
output "ansible-sb-id"{
  value = module.vpc.subnet-id
}
output "ansible-server-details"{
  value = module.compute.ansible_server_details
}
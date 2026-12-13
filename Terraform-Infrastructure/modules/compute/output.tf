output "ansible_server_details" {
  description = "Details of the Ansible master and worker nodes"
  value = {
    for key, instance in aws_instance.ansible-server : key => {
      name          = instance.tags["Name"]
      instance_id   = instance.id
      instance_type = instance.instance_type
      public_ip     = instance.public_ip
      private_ip    = instance.private_ip
    }
  }
}
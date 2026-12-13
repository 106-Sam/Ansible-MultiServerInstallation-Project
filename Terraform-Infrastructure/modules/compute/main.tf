locals {
  ansible_instances = {
    master = {
      name               = "ansible-master"
      ami_id             = var.ami_id[0]
      security_group_ids = [var.ansible_sg_id]
    }
    worknode1 = {
      name               = "worknode-1"
      ami_id             = var.ami_id[1]
      security_group_ids = [var.worknode_sg_id]
    }
    worknode2 = {
      name               = "worknode-2"
      ami_id             = var.ami_id[1]
      security_group_ids = [var.worknode_sg_id]
    }
  }
}

resource "aws_instance" "ansible-server"{
    for_each = local.ansible_instances

    ami = each.value.ami_id
    instance_type = "t3.micro"
    subnet_id = var.subnet_id
    vpc_security_group_ids = each.value.security_group_ids
    key_name = "Kali"
    associate_public_ip_address = true
    tags = {
        Name = each.value.name
    }

}

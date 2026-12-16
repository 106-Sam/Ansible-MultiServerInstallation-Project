locals {
  ansible_instances = {
    master = {
      name               = "ansible-master"
      ami_id             = var.ami_id[0]    # ubuntu
      security_group_ids = [var.ansible_sg_id]
    }
    worknode1 = {
      name               = "worknode-1"
      ami_id             = var.ami_id[0] # ubuntu
      security_group_ids = [var.worknode_sg_id]
    }
    worknode2 = {
      name               = "worknode-2"  # RHEL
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

resource "null_resource" "configure_ansible_master"{
  depends_on = [aws_instance.ansible-server]

  connection {
    type = "ssh"
    user = "ubuntu"
    private_key = file("~/.ssh/Kali.pem")
    host = aws_instance.ansible-server["master"].public_ip
  }
  
  provisioner "file" {
    source = "~/.ssh/Kali.pem"
    destination = "/home/ubuntu/.ssh/Kali.pem"
  }

  provisioner "remote-exec" {
    inline = [ 
      
      "sudo apt update -y",
      "sudo apt install software-properties-common -y",
      "sudo add-apt-repository --yes --update ppa:ansible/ansible",
      "sudo apt install ansible -y",
      "sudo mkdir -p /etc/ansible",
      "sudo chown -R $USER:$USER /etc/ansible",

      "ssh-keygen -t rsa -f /home/ubuntu/.ssh/id_rsa -N '' -C 'ansible'",
      "chmod 400 /home/ubuntu/.ssh/Kali.pem",

      "sudo hostnamectl set-hostname master",
      "eval \"$(ssh-agent -s)\"",
      "ssh-add ~/.ssh/Kali.pem",
      "ssh-copy-id -o StrictHostKeyChecking=no -i ~/.ssh/id_rsa ubuntu@${aws_instance.ansible-server["worknode1"].private_ip}",
      "ssh-copy-id -o StrictHostKeyChecking=no -i ~/.ssh/id_rsa ec2-user@${aws_instance.ansible-server["worknode2"].private_ip}",

      "git clone https://github.com/106-Sam/Ansible-MultiServerInstallation-Project.git",
      "cd Ansible-MultiServerInstallation-Project/Ansible",
      "printf '[linux]\\ndebian-node ansible_host=${aws_instance.ansible-server["worknode1"].private_ip} ansible_user=ubuntu\\nrhel-node ansible_host=${aws_instance.ansible-server["worknode2"].private_ip} ansible_user=ec2-user\\n' > inventory.ini",
      "ansible-playbook site.yml"
     ]
    
  }
}

resource "aws_security_group" "ansible-sg"{
    vpc_id = var.vpc_id

    ingress{
        from_port = 22
        to_port = 22
        protocol = "tcp"
        cidr_blocks = var.anywhere_cidr
    }
    egress{
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = var.anywhere_cidr
    }
    tags = {
        Name = "ansible-sg"
    }
}

resource "aws_security_group" "worknode-sg"{
    vpc_id = var.vpc_id

    ingress{
        from_port = 22
        to_port = 22
        protocol = "tcp"
        security_groups = [aws_security_group.ansible-sg.id]
    }
    ingress{
        from_port = 80
        to_port = 80
        protocol = "tcp"
        cidr_blocks = var.anywhere_cidr
    }
    egress{
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = var.anywhere_cidr
    }
    tags = {
        Name = "worknode-sg"
    }
}
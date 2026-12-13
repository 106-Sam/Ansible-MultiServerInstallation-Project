resource "aws_vpc" "ansible-vpc" {
    cidr_block = var.vpc_cidr
    tags = {
        Name = "ansible-vpc"
    }
}

resource "aws_subnet" "ansible-sb"{
    vpc_id = aws_vpc.ansible-vpc.id
    cidr_block = var.ansible_sb_cidr
    availability_zone = var.AZone
    tags = {
        Name = "ansible-sb"
    }
}

resource "aws_internet_gateway" "ansible-igw"{
    vpc_id = aws_vpc.ansible-vpc.id
    tags = {
        Name = "ansible-igw"
    }
}

resource "aws_route_table" "ansible-rt"{
    vpc_id = aws_vpc.ansible-vpc.id

    route{
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.ansible-igw.id
    }
    tags = {
        Name = "ansible-rt"
    }
}


resource "aws_route_table_association" "ansible-rta"{
    subnet_id = aws_subnet.ansible-sb.id
    route_table_id = aws_route_table.ansible-rt.id
}
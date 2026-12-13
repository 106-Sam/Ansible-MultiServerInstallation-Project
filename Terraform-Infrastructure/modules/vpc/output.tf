output "vpc-id" {
  value = aws_vpc.ansible-vpc.id
}
output "subnet-id"{
  value = aws_subnet.ansible-sb.id
}
output "route-table-id"{
  value = aws_route_table.ansible-rt.id
}

output "ansible-sg-id"{
    value = aws_security_group.ansible-sg.id
}
output "worknode-sg-id"{
    value = aws_security_group.worknode-sg.id
}
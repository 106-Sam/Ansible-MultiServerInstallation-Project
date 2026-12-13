variable "ami_id"{
    type = list(string)
}
variable "ansible_sg_id"{}
variable "worknode_sg_id"{}

# variable "ansible_instances"{
#     type = map(object({
#         ami_id = list(string)
#         security_group_ids = list(string)
#     }))

#     # default = {
#     #     ansible-master = {
#     #         ami_id = var.ami_id[0]
#     #         security_group_ids = [var.ansible_sg_id]
#     #     }

#     #     ansible-node1 = {
#     #         ami_id = var.ami_id[1]
#     #         security_group_ids = [var.worknode_sg_id]
#     #     }

#     #     ansible-node2 = {
#     #         ami_id = var.ami_id[1]
#     #         security_group_ids = [var.worknode_sg_id]
#     #     }
#     # }
# }
variable "subnet_id"{}
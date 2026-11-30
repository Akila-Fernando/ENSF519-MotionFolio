
variable "aws_region" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "jenkins_sg_id" {
  type = string
}

variable "ami_id" {
  type = string
}

variable "key_name" {
  type = string
}

variable "demo_cidr" {
  type = string
}

variable "instance_type" {
  type    = string
  default = "t3.medium"
}

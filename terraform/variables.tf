variable "aws_region"       { type = string; default = "us-east-1" }
variable "cluster_name"     { type = string; default = "data-platform-eks" }
variable "cluster_version"  { type = string; default = "1.29" }
variable "environment"      { type = string; default = "dev" }
variable "vpc_cidr"         { type = string; default = "10.0.0.0/16" }

variable "availability_zones" {
  type    = list(string)
  default = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "node_groups" {
  description = "EKS managed node group configurations"
  type = map(object({
    instance_types = list(string)
    min_size       = number
    max_size       = number
    desired_size   = number
    disk_size      = number
    labels         = map(string)
  }))
  default = {
    system = {
      instance_types = ["m5.large"]
      min_size       = 2
      max_size       = 4
      desired_size   = 2
      disk_size      = 50
      labels         = { role = "system" }
    }
    data = {
      instance_types = ["m5.2xlarge", "m5.4xlarge"]
      min_size       = 1
      max_size       = 10
      desired_size   = 2
      disk_size      = 100
      labels         = { role = "data-processing" }
    }
  }
}

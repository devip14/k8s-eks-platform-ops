variable "cluster_name"    { type = string }
variable "cluster_version" { type = string; default = "1.29" }
variable "vpc_id"          { type = string }
variable "subnet_ids"      { type = list(string) }
variable "public_access_cidrs" { type = list(string); default = ["0.0.0.0/0"] }
variable "node_groups"     { type = any }
variable "tags"            { type = map(string); default = {} }

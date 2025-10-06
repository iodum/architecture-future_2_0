project_id      = "future-20-analytics"
region          = "eu-west-1"
environment     = "dev"

dwh_vm_size     = "t3.micro"
etl_vm_size     = "t3.micro"
portal_vm_size  = "t3.micro"

dwh_disk_size   = 30
data_lake_size  = 10

vpc_cidr        = "10.100.0.0/16"
subnet_cidr     = "10.100.1.0/24"

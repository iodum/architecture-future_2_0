variable "project_id" {
  description = "ID проекта для развертывания инфраструктуры"
  type        = string
  default     = "future-20-analytics"
}

variable "region" {
  description = "Регион для развертывания инфраструктуры"
  type        = string
  default     = "eu-west-1"
}

variable "environment" {
  description = "Окружение (dev/stage/prod)"
  type        = string
  default     = "dev"
}

variable "dwh_vm_size" {
  description = "Размер EC2 для DWH"
  type        = string
  default     = "t3.micro"
}

variable "etl_vm_size" {
  description = "Размер EC2 для ETL процессов"
  type        = string
  default     = "t3.micro"
}

variable "portal_vm_size" {
  description = "Размер EC2 для портала самообслуживания"
  type        = string
  default     = "t3.micro"
}

variable "dwh_disk_size" {
  description = "Размер диска для DWH в GB"
  type        = number
  default     = 30
}

variable "data_lake_size" {
  description = "Размер Data Lake хранилища в TB"
  type        = number
  default     = 10
}

variable "vpc_cidr" {
  description = "CIDR блок для VPC"
  type        = string
  default     = "10.100.0.0/16"
}

variable "subnet_cidr" {
  description = "CIDR блок для подсети"
  type        = string
  default     = "10.100.1.0/24"
}

variable "db_username" {
  description = "Имя пользователя базы данных"
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Пароль базы данных"
  type        = string
  sensitive   = true
}

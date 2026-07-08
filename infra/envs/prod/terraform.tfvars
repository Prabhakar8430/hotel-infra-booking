project     = "hotel-booking"
environment = "prod"
aws_region  = "ap-south-1"

vpc_cidr             = "10.1.0.0/16"
public_subnet_cidrs  = ["10.1.0.0/24", "10.1.1.0/24"]
private_subnet_cidrs = ["10.1.10.0/24", "10.1.11.0/24"]

container_image = "nginx:latest"
container_port  = 80

ecs_task_cpu      = "1024"
ecs_task_memory   = "2048"
ecs_desired_count = 2

db_instance_class          = "db.t3.medium"
db_allocated_storage       = 100
db_multi_az                = true
db_backup_retention_period = 14
db_deletion_protection     = true

# db_username / db_password: MUST be supplied via TF_VAR_db_username /
# TF_VAR_db_password or a secrets manager in real usage — never commit
# production credentials to the repo.

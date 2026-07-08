project     = "hotel-booking"
environment = "dev"
aws_region  = "ap-south-1"

vpc_cidr             = "10.0.0.0/16"
public_subnet_cidrs  = ["10.0.0.0/24", "10.0.1.0/24"]
private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]

container_image = "nginx:latest"
container_port  = 80

ecs_task_cpu      = "256"
ecs_task_memory   = "512"
ecs_desired_count = 1

db_instance_class          = "db.t3.micro"
db_allocated_storage       = 20
db_multi_az                = false
db_backup_retention_period = 1
db_deletion_protection     = false

# db_username / db_password: override via TF_VAR_db_username / TF_VAR_db_password
# or a secrets manager in real usage — do not commit real credentials.

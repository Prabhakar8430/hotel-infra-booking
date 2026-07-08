terraform {
  backend "s3" {
    bucket  = "your-tf-state-bucket"       # replace with your actual state bucket
    key     = "hotel-booking-infra/prod/terraform.tfstate"
    region  = "ap-south-1"
    encrypt = true
    # dynamodb_table = "terraform-locks"   # optional: enable state locking
  }
}

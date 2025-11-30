# S3 bucket for remote state (customizable name)
bucket_name = "jenkinsDemoGitea-remote-state-bucket"


# VPC configuration (Free Tier compatible CIDR blocks)
vpc_cidr             = "10.0.0.0/16"
vpc_name             = "jenkinsDemoGitea-vpc-us-east"

# Public subnet (for ALB and Jenkins EC2) - Single AZ for academic simplicity
cidr_public_subnet   = ["10.0.1.0/24"]

# Private subnet (for future backend services) - Single AZ for academic simplicity
cidr_private_subnet  = ["10.0.3.0/24"]

# Availability Zone in us-east-1 (Free Tier region) - Using single AZ for cost optimization
availability_zones = ["us-east-1a"]

# EC2 configuration
public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDPcFMh4kzsdK1ehKBlISe2yud896rXDckuc6ltyQ14HddTabb15U1L/AK3GQ7fIfdxXLg4zvm/GLxIwGg1axemtxyEI4E/ibFep23yaVLiW8M8xUow60I4mANLE3UZqAKP4LhbaWQUShTgvg69Tp0PkU8YfBIyqGQiaBea4Mk8K4vVbHDcxmHtveoD/XAVTum65rlFd4AtLaWx5Ul3Pz2Z3mUmkIDwbRgYxyf7b+G3A6sy+kowVxnwe8pRZ/JABPKwzZs2UWZKdxuEMU5ks8r73aZKL8Avgb5H+lZkmvAWWGD0R5iN+Bqg8HZAT1RJvwa0DeIhS7qx28Sn88zMRCVexk9PQIOK4/sANzPZRNhjO7HdhiGdgK9NYmfbJ5GJr/TQytlyc+ox0Dr9qNsDI2RfTpQT6nEPLa7j7xDfSGRvWPnCtakhAjL80QUN06i+1+hOZbjzfS9BQfHczvXMXgf7NVsmwS3V1ndDWYTkfJp9irw2Y3bNtARgsxHd/GVlUceIffqIJ4rUgSzPCnoGJEILFGQ87hfnBQK/0FnTStrRzRVUZ3O3x3xX41gdvDih6h8JaLvyJbyvJw3xPJ2Ezx5CdetH1v1adrTxFbkba+4Clr7XeB+E7m9j6FZwMY36oc6rUzmnzPH22T94TXni3rkWQjsXi6a5EjwywRdtsfr2DQ== andrea@DESKTOP-F5IP3TM"
ec2_ami_id = "ami-0157af9aea2eef346" # Amazon Linux 2023 AMI (Free Tier eligible)

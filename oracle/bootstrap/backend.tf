# Oracle object storage through its S3 API. The key and the address come from the environment.
terraform {
  backend "s3" {
    bucket       = "tofu-state"
    key          = "bootstrap.tfstate"
    region       = "eu-turin-1"
    use_lockfile = true

    # Oracle is not AWS, so the AWS-only checks and features are off.
    use_path_style              = true
    skip_region_validation      = true
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_s3_checksum            = true
  }
}

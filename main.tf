terraform {
  backend "gcs" {
    bucket = "rmb-lab-tf_gcp"
  }

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "7.3.0"
    }
  }
}

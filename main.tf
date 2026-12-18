terraform {
  backend "gcs" {
    bucket = "rmb-lab-tf_gcp"
  }

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "8.12.0"
    }
  }
}

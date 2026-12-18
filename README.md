# tf_gcp_rmb-lab
Terraform for rmb-lab GCP Project

CI only: GitHub Actions authenticates through Workload Identity Federation (no service account keys).
PR plans impersonate the read-only `tf-gcp-rmb-lab-plan@` service account; applies on `master` run in the
`apply` environment and impersonate `terraform@`.

## Requirements
  * GCS state bucket `rmb-lab-tf_gcp`
  * `terraform@` service account (applies)
    * `Service Account Admin`
    * `Storage Admin`
    * `Compute Network Admin`
    * `Compute Security Admin`
    * `Project IAM Admin`
    * `Cloud KMS Admin`
    * `Compute Instance Admin (v1)`
    * `Service Account User`
    * `IAM Workload Identity Pool Admin`
  * Cloud Resource Manager API Enabled
  * IAM Service Account Credentials API Enabled (impersonation)


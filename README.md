# tf_gcp_rmb-lab
Terraform for rmb-lab GCP Project

CI only: GitHub Actions authenticates through Workload Identity Federation (no service account keys).
PR plans impersonate the read-only `tf-gcp-rmb-lab-plan@` service account; applies on `master` run in the
`apply` environment and impersonate `terraform@`.

## Requirements
  * GCS state bucket `rmb-lab-tf_gcp`, made by hand (it holds this repo's own state, so Terraform doesn't
    manage it). Keep it set up like the buckets defined here:
    * uniform bucket-level access on (IAM only, no ACLs)
    * public access prevention `enforced`
    * versioning on
    * lifecycle rule: delete a noncurrent version once it is 90 days old and 10 newer versions exist, set with
      `gcloud storage buckets update gs://rmb-lab-tf_gcp --lifecycle-file=lifecycle.json`:
      ```json
      {"rule": [{"action": {"type": "Delete"},
                 "condition": {"isLive": false, "daysSinceNoncurrentTime": 90, "numNewerVersions": 10}}]}
      ```
    * `tf-gcp-rmb-lab-plan@` gets `Storage Object Viewer` on the bucket (PR plans read state)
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


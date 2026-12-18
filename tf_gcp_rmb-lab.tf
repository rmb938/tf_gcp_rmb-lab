# This repo's own CI: GitHub Actions authenticates with Workload Identity Federation and impersonates a
# service account, instead of using long-lived service account keys.
# https://github.com/rmb938/tf_gcp_rmb-lab
data "github_repository" "tf_gcp_rmb-lab" {
  full_name = "rmb938/tf_gcp_rmb-lab"
}

resource "google_iam_workload_identity_pool_provider" "gha_tf_gcp_rmb-lab" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github-actions.workload_identity_pool_id
  workload_identity_pool_provider_id = "gha-tf-gcp-rmb-lab"
  display_name                       = "gha-tf-gcp-rmb-lab"
  attribute_condition                = "assertion.repository_id == '${data.github_repository.tf_gcp_rmb-lab.repo_id}'"
  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.aud"           = "assertion.aud"
    "attribute.repository_id" = "assertion.repository_id"
    # "<repository_id>:<environment>", so apply access is tied to the immutable repo ID, not the repo name in
    # `sub` (a re-created repo with the same name would match `sub`).
    "attribute.repository_id_environment" = "assertion.repository_id + ':' + ('environment' in assertion ? assertion.environment : '')"
  }
  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

# Read-only service account for PR plans. Any workflow in the repo (including PR branches) may impersonate it.
resource "google_service_account" "tf_gcp_rmb-lab_plan" {
  account_id   = "tf-gcp-rmb-lab-plan"
  display_name = "tf_gcp_rmb-lab PR plans (read-only)"
}

resource "google_project_iam_member" "tf_gcp_rmb-lab_plan" {
  for_each = toset([
    "roles/viewer",
    # IAM policy reads (bucket and service account IAM members) for refresh.
    "roles/iam.securityReviewer",
  ])

  project = "rmb-lab"
  role    = each.value
  member  = "serviceAccount:${google_service_account.tf_gcp_rmb-lab_plan.email}"
}

# State bucket (not managed here). PR plans run with -lock=false, so read access is enough.
resource "google_storage_bucket_iam_member" "tf_gcp_rmb-lab_plan" {
  bucket = "rmb-lab-tf_gcp"
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.tf_gcp_rmb-lab_plan.email}"
}

resource "google_service_account_iam_member" "tf_gcp_rmb-lab_plan" {
  service_account_id = google_service_account.tf_gcp_rmb-lab_plan.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github-actions.name}/attribute.repository_id/${data.github_repository.tf_gcp_rmb-lab.repo_id}"
}

# Only jobs in the `apply` GitHub Environment (deployment branch: master) may impersonate the Terraform
# service account (not managed here). Bound on repository_id (immutable), not the name-based `sub`.
resource "google_service_account_iam_member" "tf_gcp_rmb-lab_apply" {
  service_account_id = "projects/rmb-lab/serviceAccounts/terraform@rmb-lab.iam.gserviceaccount.com"
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github-actions.name}/attribute.repository_id_environment/${data.github_repository.tf_gcp_rmb-lab.repo_id}:apply"
}

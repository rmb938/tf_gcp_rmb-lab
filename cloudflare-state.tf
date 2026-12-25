# tf_cloudflare's Terraform state, and how its CI reaches it.
# https://github.com/rmb938/tf_cloudflare
#
# GitHub Actions authenticates with Workload Identity Federation. The repo now runs Terraform 1.x, which
# reads the WIF credential file, so the federated identity gets bucket access directly (like tf_proxmox).
# The service accounts below are left from the Terraform 0.13 days, when CI had to impersonate one to get
# an OAuth access token; they go once the tf_cloudflare workflows stop impersonating.
resource "google_iam_workload_identity_pool_provider" "gha_tf_cloudflare" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github-actions.workload_identity_pool_id
  workload_identity_pool_provider_id = "gha-tf-cloudflare"
  display_name                       = "gha-tf-cloudflare"
  attribute_condition                = "assertion.repository_id == '${local.github_repository_ids.tf_cloudflare}'"
  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.aud"           = "assertion.aud"
    "attribute.repository_id" = "assertion.repository_id"
    # "<repository_id>:<environment>", so state write access is tied to the immutable repo ID, not the
    # repo name in `sub` (a re-created repo with the same name would match `sub`).
    "attribute.repository_id_environment" = "assertion.repository_id + ':' + ('environment' in assertion ? assertion.environment : '')"
  }
  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_storage_bucket" "tf_cloudflare" {
  name          = "rmb-lab-tf_cloudflare"
  force_destroy = true

  # IAM only, no ACLs. GCS refuses direct Workload Identity Federation tokens without it.
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  location = "US-CENTRAL1"
  versioning {
    enabled = true
  }
}

# Any workflow in the repo (including PR branches) can only read state. PR plans run with -lock=false.
resource "google_storage_bucket_iam_member" "tf_cloudflare_repo" {
  bucket = google_storage_bucket.tf_cloudflare.name
  role   = "roles/storage.objectViewer"
  member = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github-actions.name}/attribute.repository_id/${local.github_repository_ids.tf_cloudflare}"
}

# Only jobs in the `apply` GitHub Environment (deployment branch: master) may write state and take the lock.
# Bound on repository_id (immutable), not the name-based `sub`.
resource "google_storage_bucket_iam_member" "tf_cloudflare_repo_apply" {
  bucket = google_storage_bucket.tf_cloudflare.name
  role   = "roles/storage.objectAdmin"
  member = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github-actions.name}/attribute.repository_id_environment/${local.github_repository_ids.tf_cloudflare}:apply"
}

# Read-only service account for PR plans. Any workflow in the repo (including PR branches) may impersonate
# it. PR plans run with -lock=false, so read access to the state is enough.
resource "google_service_account" "tf_cloudflare_plan" {
  account_id   = "tf-cloudflare-plan"
  display_name = "tf_cloudflare PR plans (read-only state)"
}

resource "google_storage_bucket_iam_member" "tf_cloudflare_plan" {
  bucket = google_storage_bucket.tf_cloudflare.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.tf_cloudflare_plan.email}"
}

resource "google_service_account_iam_member" "tf_cloudflare_plan" {
  service_account_id = google_service_account.tf_cloudflare_plan.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github-actions.name}/attribute.repository_id/${local.github_repository_ids.tf_cloudflare}"
}

# Applies: writes state and takes the lock.
resource "google_service_account" "tf_cloudflare" {
  account_id   = "tf-cloudflare"
  display_name = "Service Account for Cloudflare Terraform State"
}

resource "google_storage_bucket_iam_member" "tf_cloudflare" {
  bucket = google_storage_bucket.tf_cloudflare.name
  role   = "roles/storage.objectAdmin"
  member = "serviceAccount:${google_service_account.tf_cloudflare.email}"
}

# Only jobs in the `apply` GitHub Environment (deployment branch: master) may impersonate it. Bound on
# repository_id (immutable), not the name-based `sub`.
resource "google_service_account_iam_member" "tf_cloudflare_apply" {
  service_account_id = google_service_account.tf_cloudflare.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github-actions.name}/attribute.repository_id_environment/${local.github_repository_ids.tf_cloudflare}:apply"
}

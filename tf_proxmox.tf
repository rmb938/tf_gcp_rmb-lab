# https://github.com/rmb938/tf_proxmox
data "github_repository" "tf_proxmox" {
  full_name = "rmb938/tf_proxmox"
}

resource "google_iam_workload_identity_pool_provider" "gha_tf_proxmox" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github-actions.workload_identity_pool_id
  workload_identity_pool_provider_id = "gha-tf-proxmox"
  display_name                       = "gha-tf-proxmox"
  attribute_condition                = "assertion.repository_id == '${data.github_repository.tf_proxmox.repo_id}'"
  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.aud"           = "assertion.aud"
    "attribute.repository_id" = "assertion.repository_id"
  }
  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_storage_bucket" "tf_proxmox" {
  name          = "rmb-lab-tf_proxmox"
  force_destroy = true

  uniform_bucket_level_access = true

  location = "US-CENTRAL1"
  versioning {
    enabled = true
  }
}

# Any workflow in the repo (including PR branches) can only read state. PR plans run with -lock=false.
resource "google_storage_bucket_iam_member" "tf_proxmox" {
  bucket = google_storage_bucket.tf_proxmox.name
  role   = "roles/storage.objectViewer"
  member = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github-actions.name}/attribute.repository_id/${data.github_repository.tf_proxmox.repo_id}"
}

# Only jobs in the `apply` GitHub Environment (deployment branch: main) may write state and take the lock.
# Their OIDC `sub` is `repo:<owner>/<repo>:environment:<env>` (the repo uses the default sub claim).
resource "google_storage_bucket_iam_member" "tf_proxmox_apply" {
  bucket = google_storage_bucket.tf_proxmox.name
  role   = "roles/storage.objectAdmin"
  member = "principal://iam.googleapis.com/${google_iam_workload_identity_pool.github-actions.name}/subject/repo:${data.github_repository.tf_proxmox.full_name}:environment:apply"
}

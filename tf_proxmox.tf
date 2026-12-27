# https://github.com/rmb938/tf_proxmox
resource "google_iam_workload_identity_pool_provider" "gha_tf_proxmox" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github-actions.workload_identity_pool_id
  workload_identity_pool_provider_id = "gha-tf-proxmox"
  display_name                       = "gha-tf-proxmox"
  attribute_condition                = "assertion.repository_id == '${local.github_repository_ids.tf_proxmox}'"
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

resource "google_storage_bucket" "tf_proxmox" {
  name          = "rmb-lab-tf_proxmox"
  force_destroy = true

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  location = "US-CENTRAL1"
  versioning {
    enabled = true
  }

  # Delete an old (noncurrent) version once it is 90 days old and 10 newer versions exist (both must hold).
  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      with_state                 = "ARCHIVED"
      days_since_noncurrent_time = 90
      num_newer_versions         = 10
    }
  }
}

# Any workflow in the repo (including PR branches) can only read state. PR plans run with -lock=false.
resource "google_storage_bucket_iam_member" "tf_proxmox" {
  bucket = google_storage_bucket.tf_proxmox.name
  role   = "roles/storage.objectViewer"
  member = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github-actions.name}/attribute.repository_id/${local.github_repository_ids.tf_proxmox}"
}

# Only jobs in the `apply` GitHub Environment (deployment branch: main) may write state and take the lock.
# Bound on repository_id (immutable), not the name-based `sub`.
resource "google_storage_bucket_iam_member" "tf_proxmox_apply" {
  bucket = google_storage_bucket.tf_proxmox.name
  role   = "roles/storage.objectAdmin"
  member = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github-actions.name}/attribute.repository_id_environment/${local.github_repository_ids.tf_proxmox}:apply"
}

# State for tf_proxmox's `sensitive/` root (VMs in Proxmox pool `sensitive`, e.g. OpenBao), applied only
# from the desktop. Deliberately no bucket IAM bindings: tf_proxmox CI must not read or write this state,
# so only project-level principals (the project owner) can reach it.
resource "google_storage_bucket" "tf_proxmox_sensitive" {
  name          = "rmb-lab-tf_proxmox-sensitive"
  force_destroy = true

  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  location = "US-CENTRAL1"
  versioning {
    enabled = true
  }

  # Delete an old (noncurrent) version once it is 90 days old and 10 newer versions exist (both must hold).
  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      with_state                 = "ARCHIVED"
      days_since_noncurrent_time = 90
      num_newer_versions         = 10
    }
  }
}

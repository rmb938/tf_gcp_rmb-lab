# https://github.com/rmb938/tf_openstack_provider
resource "google_iam_workload_identity_pool_provider" "gha_tf_openstack_provider" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github-actions.workload_identity_pool_id
  workload_identity_pool_provider_id = "gha-tf-openstack-provider"
  display_name                       = "gha-tf-openstack-provider"
  attribute_condition                = "assertion.repository_id == '${local.github_repository_ids.tf_openstack_provider}'"
  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.aud"           = "assertion.aud"
    "attribute.repository_id" = "assertion.repository_id"
  }
  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_storage_bucket" "tf_openstack_provider" {
  name          = "rmb-lab-tf_openstack_provider"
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

resource "google_storage_bucket_iam_member" "tf_openstack_provider" {
  bucket = google_storage_bucket.tf_openstack_provider.name
  role   = "roles/storage.objectAdmin"
  member = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github-actions.name}/attribute.repository_id/${local.github_repository_ids.tf_openstack_provider}"
}

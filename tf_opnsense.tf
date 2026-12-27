# https://github.com/rmb938/tf_opnsense
#
# State for tf_opnsense (OPNsense firewall rules, aliases and NAT), applied only from the desktop: CI reaches
# the LAN through OPNsense, so a bad apply from CI could cut its own path, and the OPNsense API key is full
# firewall control. Deliberately no bucket IAM bindings and no Workload Identity provider: no CI may read or
# write this state, so only project-level principals (the project owner) can reach it.
resource "google_storage_bucket" "tf_opnsense" {
  name          = "rmb-lab-tf_opnsense"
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

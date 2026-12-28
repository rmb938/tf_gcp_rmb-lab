# Numeric GitHub repository IDs, used in the WIF provider conditions and principalSets. They're hardcoded
# instead of read with the `github_repository` data source: the unauthenticated GitHub API is rate limited
# per runner IP, and the provider then hangs for up to an hour. An ID never changes, even if the repo is
# renamed, and a deleted-and-re-created repo gets a new one (which is why access is bound to it, not the name).
#
# Find a repo's ID with:
#   gh api repos/<owner>/<repo> --jq .id
locals {
  github_repository_ids = {
    tf_cloudflare           = "256871337"
    tf_gcp_rmb-lab          = "256871259"
    tf_grafana              = "1515798377"
    tf_hashicorp_vault      = "840079927"
    tf_hashicorp_vault_apps = "929992146"
    tf_openstack_provider   = "981676403"
    tf_proxmox              = "911771995"
  }
}

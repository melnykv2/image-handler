include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../_catalog/modules/github-oidc"
}

inputs = {
  github_repo       = "melnykv2@163481573/image-handler@1479273959"
  state_bucket_name = "image-handler-tfstate-902655104785"
}

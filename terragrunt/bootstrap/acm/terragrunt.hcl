include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../_catalog/modules/acm-certificate"
}

inputs = {
  domain_name = "*.vadymthebest.com"
}

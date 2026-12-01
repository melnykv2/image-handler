include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../_catalog/modules/budget"
}

inputs = {
  budget_name         = "image-handler-monthly"
  limit_amount        = 15
  notification_emails = ["melnykv123@gmail.com"]
}

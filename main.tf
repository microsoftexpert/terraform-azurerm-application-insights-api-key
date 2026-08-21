resource "azurerm_application_insights_api_key" "this" {
  name                    = var.name
  application_insights_id = var.application_insights_id

  read_permissions  = var.read_permissions
  write_permissions = var.write_permissions

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]
    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}

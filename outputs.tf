output "id" {
  description = "Resource ID of the Application Insights API key."
  value       = azurerm_application_insights_api_key.this.id
}

output "name" {
  description = "Name of the Application Insights API key."
  value       = azurerm_application_insights_api_key.this.name
}

output "api_key" {
  description = <<-DESC
    The generated API key secret. This is a credential: it is written to Terraform
    state, is shown only once by the platform, and cannot be retrieved after creation.
    Store it out of band (for example in Key Vault), rotate it on a schedule, and never
    commit it. Marked sensitive so it is not printed in plan/apply output.
  DESC
  value       = azurerm_application_insights_api_key.this.api_key
  sensitive   = true
}

output "application_insights_id" {
  description = "Resource ID of the parent Application Insights component the key operates on."
  value       = azurerm_application_insights_api_key.this.application_insights_id
}

output "read_permissions" {
  description = "Set of read permissions granted to the API key."
  value       = azurerm_application_insights_api_key.this.read_permissions
}

output "write_permissions" {
  description = "Set of write permissions granted to the API key. The provider's legal set has exactly ONE member, `annotations`, so this is a boolean wearing the shape of a set."
  value       = azurerm_application_insights_api_key.this.write_permissions
}

output "permission_count" {
  description = "Total permissions granted across both sets. Never zero: the provider refuses a key with none, and this module refuses it offline."
  value = (length(azurerm_application_insights_api_key.this.read_permissions)
  + length(azurerm_application_insights_api_key.this.write_permissions))
}

output "grants_write_access" {
  description = "Whether the key may write. The only write scope this resource supports is release annotations — deployment markers on charts. An API key cannot ingest telemetry (that is the instrumentation key or connection string), cannot modify the component, and cannot change its own permissions."
  value       = length(azurerm_application_insights_api_key.this.write_permissions) > 0
}

output "grants_query_access" {
  description = "Whether the key may run analytics queries — `api` or `search` in `read_permissions`. This is the permission that reads telemetry CONTENT, which on an Application Insights component routinely includes request URLs, user identifiers and exception payloads. Treat a key holding it as reaching personal data, and check the retention and lawful-basis questions with whoever owns data protection rather than deciding them here."
  value = (contains(azurerm_application_insights_api_key.this.read_permissions, "api")
  || contains(azurerm_application_insights_api_key.this.read_permissions, "search"))
}

# --- Facts that are consequential, invisible in state, and inferable from nothing else -----------------

output "secret_is_retrievable_only_at_creation" {
  description = "Always true, and the most consequential fact about this resource. The API returns the key's secret ONCE, in the create response; the provider's own source says so and its Read function does not set `api_key` at all. Three consequences: the value in state came from the create and is never refreshed, so drift on it cannot be detected; if the state is lost the secret is unrecoverable and the only remedy is to destroy and recreate the key; and `terraform refresh` will not repopulate it."
  value       = true
}

output "every_argument_is_force_new_because_there_is_no_update" {
  description = "Always true. The resource declares no Update function — only Create, Read and Delete — so all four arguments are force-new and there is no in-place change of any kind. Editing a permission set does not adjust the grant: it destroys the key and issues a NEW SECRET, revoking the old one immediately. Every client holding the previous key fails on its next call, so a permission change is a credential rotation event and needs the same coordination."
  value       = true
}

output "at_least_one_permission_is_enforced_at_apply_by_the_provider" {
  description = "Always true. The provider refuses a key with no read and no write permissions — but that check lives in its CREATE FUNCTION BODY (\"at least one read or write permission must be defined\"), not in the schema and not in a CustomizeDiff, so unaided it fires at APPLY after a clean plan. This module mirrors it as a validation so the refusal happens offline. Worth contrasting with `terraform-azurerm-key-vault-access-policy`, where the equivalent rule does NOT exist: an access policy granting nothing is accepted, and that module reports it rather than refusing it. Two grant resources, opposite answers — do not carry the assumption between them."
  value       = true
}

output "secret_is_stored_in_terraform_state" {
  description = "Always true. `api_key` is written to state in plaintext at creation, so anyone who can read the state file holds the credential. `sensitive` redacts plan output; it does not encrypt state. The control that matters is an encrypted, access-controlled backend — never a local state file in a repository. Where the consumer only needs to know a key exists, prefer wiring `permission_count` or `grants_query_access` rather than re-emitting the secret into another configuration's state as well."
  value       = true
}

###############################################################################
# Primary identity
###############################################################################

variable "name" {
  type        = string
  description = <<-DESC
    Name of the Application Insights API key.

    Identifies the key on its parent component. This value is immutable — changing
    it forces a new key to be created (and the old key's secret is revoked).
    Choose a descriptive, stable name (for example "ci-read-only" or "billing-export").
  DESC

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "The variable \"name\" must be a non-empty string."
  }
}

###############################################################################
# Required parent reference (consumed from a sibling module by id)
###############################################################################

variable "application_insights_id" {
  type        = string
  description = <<-DESC
    Resource ID of the Application Insights component the API key operates on
    (for example the `id` output of the terraform-azurerm-application-insights module).

    Shape:
      /subscriptions/{sub}/resourceGroups/{rg}/providers/Microsoft.Insights/components/{component}

    Immutable — changing it forces a new key to be created, which means a NEW SECRET and the immediate
    revocation of the old one. This is resource data consumed from a sibling module; it is not
    provider/auth configuration.

    THE CHECK BELOW IS ANCHORED WITH `$` ON PURPOSE, and an earlier version of it was not. An
    unanchored pattern matched anything CONTAINING the component path — including this key's own
    Resource ID, which appends `/apikeys/{guid}` to exactly that string, and including a component ID
    with arbitrary trailing segments. Parent and child IDs extend the same path, so an unanchored check
    accepts the wrong resource in either direction.

    Segment names are matched case-insensitively by the provider's ID parser, so `/resourcegroups/` and
    `/microsoft.insights/` are both legal; the check is case-insensitive for that reason rather than by
    oversight.
  DESC

  validation {
    condition = can(regex(
      "(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]Insights/components/[^/]+$",
    var.application_insights_id))
    error_message = "The variable \"application_insights_id\" must be an Application Insights COMPONENT Resource ID ending at the component, e.g. \"/subscriptions/<sub>/resourceGroups/<rg>/providers/Microsoft.Insights/components/<name>\". The check is anchored, so this key's own ID — which appends /apikeys/<guid> — is refused."
  }

  validation {
    condition     = startswith(lower(trimspace(var.application_insights_id)), "/subscriptions/")
    error_message = "The variable \"application_insights_id\" is a full Resource ID, not a component name. Pass the component's id output."
  }
}

###############################################################################
# Optional permission grants (least privilege by default)
###############################################################################

variable "read_permissions" {
  type        = set(string)
  default     = []
  description = <<-DESC
    Set of read permissions granted to the API key.

    Legal members (case sensitive): "agentconfig", "aggregate", "api", "draft",
    "extendqueries", "search". Defaults to an empty set so the empty call grants the
    least privilege — the caller must explicitly name every read scope the key needs.
    Immutable: changing the grant forces a new key to be created.
  DESC

  validation {
    condition = alltrue([
      for p in var.read_permissions : contains(["agentconfig", "aggregate", "api", "draft", "extendqueries", "search"], p)
    ])
    error_message = "Each member of \"read_permissions\" must be one of: agentconfig, aggregate, api, draft, extendqueries, search (case sensitive)."
  }

  validation {
    condition     = length(var.read_permissions) + length(var.write_permissions) > 0
    error_message = "At least one permission must be granted: populate \"read_permissions\" and/or \"write_permissions\". The provider refuses a key with none — but its check lives in the CREATE function body (\"at least one read or write permission must be defined\"), so without this validation the refusal arrives at APPLY, after the plan looked clean. This check moves it offline."
  }

  validation {
    condition = alltrue([
      for p in var.read_permissions : lower(p) == p
    ])
    error_message = "\"read_permissions\" members are lower-case (agentconfig, aggregate, api, draft, extendqueries, search). The provider's check is case-sensitive, so \"API\" or \"Search\" is refused — unlike the Key Vault access-policy permissions in this suite, which are capitalised. The two are not interchangeable."
  }
}

variable "write_permissions" {
  type        = set(string)
  default     = []
  description = <<-DESC
    Set of write permissions granted to the API key.

    Legal member (case sensitive): "annotations" — and that is the ENTIRE set. This is a one-member
    enum in the provider's schema, so `write_permissions` is effectively a boolean wearing the shape of
    a set: either the key can write release annotations, or it grants no write access at all.

    Do not read that as "writes are broadly permitted". An Application Insights API key cannot ingest
    telemetry (that is the instrumentation key or connection string), cannot modify the component, and
    cannot change its own permissions. Annotations are deployment markers on charts.

    Defaults to an empty set so the empty call grants the least privilege — the caller must explicitly
    opt into write access. Immutable: changing the grant forces a new key to be created.
  DESC

  validation {
    condition = alltrue([
      for p in var.write_permissions : contains(["annotations"], p)
    ])
    error_message = "Each member of \"write_permissions\" must be: annotations (the only supported write scope, case sensitive). The set has exactly one legal member."
  }

  validation {
    condition     = length(var.write_permissions) <= 1
    error_message = "\"write_permissions\" has exactly one legal member, so it can hold at most one element. More than one means a value was repeated or invented."
  }
}

###############################################################################
# Universal tail
#   Note: azurerm_application_insights_api_key does not support tags, so this
#   module intentionally omits the tags variable (see Architecture Notes).
###############################################################################

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    delete = optional(string)
  })
  default     = null
  description = <<-DESC
    Optional per-operation timeouts. Each value is a Go duration string such as "30m". Leave null to
    use the provider defaults: create 30m, read 5m, delete 30m.

    THERE IS NO "update" TIMEOUT, AND THAT IS NOT AN OVERSIGHT. The resource declares no Update
    function at all — only Create, Read and Delete — so every argument is force-new and there is no
    in-place change for an update timeout to bound. This object type deliberately omits the key rather
    than accepting and ignoring it, which is the failure mode elsewhere in this provider.

    Terraform's object-type conversion SILENTLY DISCARDS a key this type does not declare, so writing
    `update = "30m"` here produces no error and no warning — it is dropped on the way in. That is
    precisely why the key is absent from the type: an accepted-and-ignored `update` would read as
    working.
  DESC

  validation {
    condition = var.timeouts == null || alltrue([
      for d in [
        try(var.timeouts.create, null),
        try(var.timeouts.read, null),
        try(var.timeouts.delete, null),
      ] : d == null || can(regex("^[0-9]+([.][0-9]+)?[a-z]+([0-9]+([.][0-9]+)?[a-z]+)*$", d))
    ])
    error_message = "Each timeout must be an unsigned Go duration string built from number+unit pairs using the ASCII units ns, us, ms, s, m or h - for example \"30m\", \"90s\" or \"1h30m\". A bare number (\"30\") or a spelled-out unit (\"30 minutes\") is not a duration."
  }
}

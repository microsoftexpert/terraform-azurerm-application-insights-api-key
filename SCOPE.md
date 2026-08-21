# SCOPE — terraform-azurerm-application-insights-api-key

## Design intent
Manages a single Application Insights API key. The keystone resource
`azurerm_application_insights_api_key` is named `this`. The key is scoped to an existing
Application Insights component (consumed by `id`) and is granted a caller-selected set of
read and/or write permissions. This is a standalone primitive: it owns no children and
composes with siblings (the parent component, Key Vault for secret storage, RBAC) by
reference. Least privilege is the default — the empty permission sets grant nothing, and
every scope the key can exercise must be named explicitly by the caller.

## In scope
- `azurerm_application_insights_api_key` — a single resource named `this`.

## Out of scope / consumed by id
- `azurerm_application_insights` — the parent component, created by the sibling
  `terraform-azurerm-application-insights` module and consumed here as
  `application_insights_id`.
- Secret storage (for example an `azurerm_key_vault_secret`) for the emitted `api_key` —
  owned by a sibling module; this module emits the secret and leaves storage to the caller.

## Consumes
| Input | Type | Source module |
|---|---|---|
| `application_insights_id` | `string` (resource ID) | `terraform-azurerm-application-insights` |

## 🔑 Required Azure RBAC Roles / Permissions
- **Application Insights Component Contributor** (built-in) at the scope of the parent
  Application Insights component (or the resource group that contains it) is the
  least-privilege built-in role that can manage API keys.
- The specific control-plane operation exercised is
  `Microsoft.Insights/Components/ApiKeys/Action` (generating an API key), together with the
  component read/delete operations for the key's lifecycle. **Monitoring Contributor** also
  works but is a broader superset; prefer the narrower role at the smallest scope.

## Azure Prerequisites
- The `Microsoft.Insights` resource provider registered on the target subscription.
- An existing Application Insights component whose resource ID is supplied as
  `application_insights_id`.
- The caller configures the `provider "azurerm" { features {} }` block, authentication, and
  subscription; the module declares none of these.

## Emits
| Output | Description | Kind |
|---|---|---|
| `id` | Resource ID of the Application Insights API key | Passthrough |
| `name` | Name of the Application Insights API key | Passthrough |
| `api_key` |  | Passthrough |
| `application_insights_id` | Resource ID of the parent Application Insights component the key operates on | Passthrough |
| `read_permissions` | Set of read permissions granted to the API key | Passthrough |
| `write_permissions` | Set of write permissions granted to the API key | Passthrough |
| `permission_count` | Total permissions granted across both sets | Passthrough |
| `grants_write_access` | Whether the key may write | Passthrough |
| `grants_query_access` | Whether the key may run analytics queries — `api` or `search` in `read_permissions` | Passthrough |
| `secret_is_retrievable_only_at_creation` | Always true, and the most consequential fact about this resource | Constant |
| `every_argument_is_force_new_because_there_is_no_update` | Always true | Constant |
| `at_least_one_permission_is_enforced_at_apply_by_the_provider` | Always true | Constant |
| `secret_is_stored_in_terraform_state` | Always true | Constant |

> The `api_key` output is a credential and is marked `sensitive = true`. It is emitted only
> because generating it is the resource's entire purpose: the platform returns the secret
> once, at creation, and it cannot be read back afterward (an import cannot recover it).
> Treat it as a secret — store it in Key Vault out of band, rotate it on a schedule, and
> never commit it or print it in logs.

## Provider gotchas
- **Every argument is force-new.** Changing `name`, `application_insights_id`,
  `read_permissions`, or `write_permissions` destroys and recreates the key — which revokes
  the old secret and issues a new one. There is no in-place update, which is why the
  resource exposes only `create`, `read`, and `delete` timeouts (no `update`).
- **The secret cannot be retrieved after creation.** On import the `api_key` attribute comes
  back empty; the value must be recovered from wherever it was stored at creation time.
- **At least one permission is mandatory.** The provider rejects a key with neither a read
  nor a write permission; this module enforces that at plan time with a validation rule.
- **Permission values are case sensitive** and drawn from closed sets — read from
  `agentconfig`, `aggregate`, `api`, `draft`, `extendqueries`, `search`; write from
  `annotations`.
- **This resource does not support `tags`.** No tags variable is offered; label the parent
  component instead.
- The provider will not initialize without a caller-side `features {}` block; that belongs to
  the root module, not here.

## Design decisions
- Per this module suite's single-primary-resource convention, the keystone resource is named
  `this`.
- Per this suite's least-privilege convention, `read_permissions` and `write_permissions`
  default to empty sets; the caller must name every scope the key needs, and a plan-time
  validation rejects a key with no permissions at all.
- Per this suite's typed-contract convention, permission members are validated against their
  closed legal sets so a typo fails at plan time rather than at apply.
- Per this suite's secret-handling convention, the unavoidable `api_key` output is marked
  `sensitive = true` and documented as out-of-band material.
- These are this module suite's conventions; all argument facts are confirmed against the
  live provider schema.

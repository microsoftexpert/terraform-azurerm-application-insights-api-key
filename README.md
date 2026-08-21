# ☁️ Azure **Application Insights Api Key** Terraform Module

> Creates and manages a single Application Insights API key with a least-privilege,
> caller-selected permission set, targeting `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D%201.12.0-7B42BC?logo=terraform&logoColor=white)](https://developer.hashicorp.com/terraform)
[![azurerm](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?logo=microsoftazure&logoColor=white)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](#)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](#)
[![Resources](https://img.shields.io/badge/resources-1-2E7D32)](#)

## 🧩 Overview

- 🔑 Provisions one `azurerm_application_insights_api_key` on an existing Application Insights component.
- 🎯 Grants a precise, caller-selected set of **read** and/or **write** permissions — nothing is granted implicitly.
- 🔒 Emits the generated key secret as a `sensitive` output for out-of-band storage (for example Key Vault).
- 🧾 Validates every permission member and the resource name at plan time, before any Azure call.
- 🧱 Consumes the parent component by resource ID, so it slots cleanly into a larger composition.

> 💡 **Why it matters:** An Application Insights API key is a bearer credential for the
> component's data plane (annotations, live metrics config, the data-access API). Granting it
> the smallest permission set and treating the returned secret as sensitive material keeps the
> blast radius of a leaked key small and its purpose auditable.

## ❤️ Support this project

If this module saves you time, please consider supporting its continued development:

- ⭐ **Star** the repository to help others find it.
- 🤝 **Connect on LinkedIn:** [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

## 🗺️ Where this fits in the family

```mermaid
flowchart LR
  law["terraform-azurerm-log-analytics-workspace"]
  ai["terraform-azurerm-application-insights"]
  aik["terraform-azurerm-application-insights-api-key"]
  kv["terraform-azurerm-key-vault"]
  comp["azurerm_application_insights_api_key"]

  law -->|"workspace_id"| ai
  ai -->|"application_insights_id"| aik
  aik -->|"creates"| comp
  aik -->|"api_key stored out of band"| kv

  classDef self fill:#0078D4,stroke:#004578,color:#ffffff;
  classDef target fill:#004578,stroke:#002a4a,color:#ffffff;
  classDef sib fill:#eef2f7,stroke:#b8c4d0,color:#1b2733;

  class aik self;
  class comp target;
  class law,ai,kv sib;
```

The parent component is created by `terraform-azurerm-application-insights` (itself
workspace-based, fed by `terraform-azurerm-log-analytics-workspace`). This module consumes the
component's `id`, and the secret it emits is typically stored by `terraform-azurerm-key-vault`.

## 🧬 What this module builds

```mermaid
flowchart LR
  subgraph inputs["Inputs"]
    name["name"]
    aiid["application_insights_id"]
    rp["read_permissions"]
    wp["write_permissions"]
    to["timeouts"]
  end

  this["azurerm_application_insights_api_key.this"]

  subgraph outs["Outputs"]
    oid["id"]
    onm["name"]
    okey["api_key (sensitive)"]
  end

  name -->|"name"| this
  aiid -->|"application_insights_id"| this
  rp -->|"read_permissions"| this
  wp -->|"write_permissions"| this
  to -->|"timeouts"| this
  this -->|"id"| oid
  this -->|"name"| onm
  this -->|"api_key"| okey

  classDef target fill:#004578,stroke:#002a4a,color:#ffffff;
  classDef sib fill:#eef2f7,stroke:#b8c4d0,color:#1b2733;

  class this target;
  class name,aiid,rp,wp,to,oid,onm,okey sib;
```

**Resource inventory**

| Resource | Count | Role |
|---|---|---|
| `azurerm_application_insights_api_key.this` | 1 | The keystone API key, scoped to the parent component. |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| Provider | `hashicorp/azurerm ~> 4.0` |
| Provider block | **None in this module** — the caller configures `provider "azurerm" { features {} }`, auth, and subscription. |

**Schema notes that bite** (verified against the live provider schema):

- Every argument is **force-new**: `name`, `application_insights_id`, `read_permissions`, and
  `write_permissions` all recreate the key when changed. There is no in-place update.
- Because there is no update path, the resource exposes only `create`, `read`, and `delete`
  timeouts — there is **no `update` timeout**.
- The `api_key` attribute is **computed and sensitive**; it is returned once at creation and
  **cannot be read back** afterward (an import leaves it empty).
- **At least one** read or write permission must be present, or the provider rejects the key.
- Permission values are **case sensitive** and constrained to closed sets.
- This resource type **does not support `tags`**.

## 🔑 Required Azure RBAC Roles / Permissions

- **Application Insights Component Contributor** (built-in) at the scope of the parent
  Application Insights component, or the resource group that contains it, is the
  least-privilege built-in role that can manage API keys.
- The specific control-plane operation is `Microsoft.Insights/Components/ApiKeys/Action`
  (generating an API key), together with the component read/delete operations across the key's
  lifecycle.
- **Monitoring Contributor** also works but is a broader superset; prefer the narrower role at
  the smallest workable scope.

## Azure Prerequisites

- The `Microsoft.Insights` resource provider registered on the target subscription.
- An existing Application Insights component whose resource ID you pass as
  `application_insights_id`.
- A caller-side `provider "azurerm" { features {} }` block plus authentication (Azure CLI,
  Managed Identity, or OIDC/workload identity federation for CI).

## 📁 Module Structure

```text
terraform-azurerm-application-insights-api-key/
├── providers.tf     # required_version + azurerm ~> 4.0 pin (no provider block)
├── variables.tf     # typed inputs: name, application_insights_id, permissions, timeouts
├── main.tf          # the azurerm_application_insights_api_key.this keystone
├── outputs.tf       # id, name, api_key (sensitive), and echoed attributes
├── README.md        # this document
├── SCOPE.md         # the cross-module contract
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
provider "azurerm" {
  features {}
}

module "telemetry_read_key" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "dashboards-read-only"
  application_insights_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-observability/providers/Microsoft.Insights/components/appi-platform"
  read_permissions        = ["api", "aggregate"]
}
```

> ℹ️ The caller owns the provider, authentication, and the mandatory `features {}` block; this
> module never declares them. Pin `?ref=v1.0.0` — never a branch.

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `application_insights_id` | `string` (resource ID) | `terraform-azurerm-application-insights` (`id` output) |

**Emits**

| Output | Description |
|---|---|
| `id` | Resource ID of the API key (emitted first). |
| `name` | Name of the API key. |
| `api_key` | **Sensitive** — the generated key secret. |
| `application_insights_id` | Resource ID of the parent component. |
| `read_permissions` | Read scopes granted. |
| `write_permissions` | Write scopes granted. |

## 📚 Example Library

The examples read the current tenant from the provider rather than hard-coding it.

```hcl
data "azurerm_client_config" "current" {}
```

<details><summary><strong>1 · Minimal read key (least privilege)</strong></summary>

The smallest useful call: a single read scope. The empty permission sets are rejected at plan
time, so name at least one scope.

```hcl
module "min_read" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "min-read"
  application_insights_id = var.application_insights_id
  read_permissions        = ["api"]
}
```

> 🔒 Grant only the scopes a consumer actually needs; broaden later, never by default.

</details>

<details><summary><strong>2 · Full read-telemetry key</strong></summary>

All read scopes for a dashboard or export tool that queries broadly.

```hcl
module "full_read" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "telemetry-read-all"
  application_insights_id = var.application_insights_id
  read_permissions        = ["agentconfig", "aggregate", "api", "draft", "extendqueries", "search"]
}
```

> ⚠️ A broad read key can read all telemetry in the component. Prefer scope-specific keys where
> you can.

</details>

<details><summary><strong>3 · Write-only annotations key</strong></summary>

A CI/CD pipeline that stamps release annotations needs write access only.

```hcl
module "release_marker" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "release-annotations"
  application_insights_id = var.application_insights_id
  write_permissions       = ["annotations"]
}
```

> 💡 `annotations` is the only write scope this resource supports.

</details>

<details><summary><strong>4 · Combined read + write key</strong></summary>

A single key granting query access plus annotation writes.

```hcl
module "read_write" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "ops-read-write"
  application_insights_id = var.application_insights_id
  read_permissions        = ["api", "search"]
  write_permissions       = ["annotations"]
}
```

</details>

<details><summary><strong>5 · Query-only key for a reporting tool</strong></summary>

Analytics queries against the data-access API.

```hcl
module "query_key" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "reporting-query"
  application_insights_id = var.application_insights_id
  read_permissions        = ["api", "extendqueries"]
}
```

> ℹ️ `extendqueries` enables cross-resource / extended query features on top of `api`.

</details>

<details><summary><strong>6 · Agent-configuration key</strong></summary>

A key an SDK or agent uses to pull its live configuration.

```hcl
module "agent_config" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "agent-config-pull"
  application_insights_id = var.application_insights_id
  read_permissions        = ["agentconfig"]
}
```

</details>

<details><summary><strong>7 · Aggregate-metrics key</strong></summary>

A key limited to aggregate metric reads for an external status page.

```hcl
module "aggregate_key" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "status-page-aggregate"
  application_insights_id = var.application_insights_id
  read_permissions        = ["aggregate"]
}
```

</details>

<details><summary><strong>8 · Custom operation timeouts</strong></summary>

Override the provider's default create/read/delete timeouts. There is no `update` timeout —
every change recreates the key.

```hcl
module "timed_key" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "slow-tenant-key"
  application_insights_id = var.application_insights_id
  read_permissions        = ["api"]

  timeouts = {
    create = "30m"
    read   = "5m"
    delete = "30m"
  }
}
```

> ⚠️ Only `create`, `read`, and `delete` are valid — the schema has no `update` timeout.

</details>

<details><summary><strong>9 · Security-first variant (draft-only reviewer)</strong></summary>

A reviewer tool that only reads saved draft queries and nothing else.

```hcl
module "draft_reader" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "draft-reader"
  application_insights_id = var.application_insights_id
  read_permissions        = ["draft"]
}
```

> 🔒 Narrow, single-purpose keys are easier to rotate and revoke than shared broad keys.

</details>

<details><summary><strong>10 · Many keys with <code>for_each</code> at scale</strong></summary>

Provision a fleet of purpose-built keys from one keyed map, each with its own permission
profile. The map key is stable, so adding or removing one key never re-indexes the rest.

```hcl
locals {
  api_keys = {
    dashboards = { read = ["api", "aggregate"], write = [] }
    ci_release = { read = [], write = ["annotations"] }
    analytics  = { read = ["api", "extendqueries", "search"], write = [] }
  }
}

module "api_keys" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"
  for_each = local.api_keys

  name                    = each.key
  application_insights_id = var.application_insights_id
  read_permissions        = each.value.read
  write_permissions       = each.value.write
}
```

> 💡 Key the map by a durable, human-meaningful name — the map key becomes the key's `name`.

</details>

<details><summary><strong>11 · Store the secret in Key Vault (out of band)</strong></summary>

The module emits the secret; storage is the caller's responsibility. Persist it immediately —
it cannot be read back later.

```hcl
module "export_key" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "data-export"
  application_insights_id = var.application_insights_id
  read_permissions        = ["api"]
}

resource "azurerm_key_vault_secret" "export_key" {
  name         = "appi-export-key"
  value        = module.export_key.api_key
  key_vault_id = var.key_vault_id
}
```

> 🔒 The `api_key` output is sensitive and lands in state. Guard state access and rotate keys
> on a schedule.

</details>

<details><summary><strong>12 · Rotate a key by changing its name</strong></summary>

Because `name` is force-new, changing it destroys the old key (revoking its secret) and issues
a new one. Encode a rotation suffix to make rotations explicit and reviewable.

```hcl
module "rotating_key" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "ingest-key-2026q3"
  application_insights_id = var.application_insights_id
  read_permissions        = ["api"]
}
```

> ⚠️ Rotation is a replace, not an update: consumers must pick up the new secret before the old
> key is destroyed.

</details>

<details><summary><strong>13 · Consume a sibling Application Insights component</strong></summary>

Wire the component module's `id` output straight into this module.

```hcl
module "app_insights" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights.git?ref=v1.0.0"

  name                = "appi-platform"
  resource_group_name = var.resource_group_name
  location            = "eastus2"
  workspace_id        = var.workspace_id
}

module "read_key" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "platform-read"
  application_insights_id = module.app_insights.id
  read_permissions        = ["api", "aggregate"]
}
```

> ℹ️ Variable names such as `workspace_id` above belong to the sibling module; this module's own
> input is `application_insights_id`.

</details>

<details><summary><strong>14 · 🏗️ End-to-end composition</strong></summary>

A full observability slice: workspace → workspace-based component → a least-privilege read key
→ the secret stored in Key Vault.

```hcl
provider "azurerm" {
  features {}
}

module "workspace" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-log-analytics-workspace.git?ref=v1.0.0"

  name                = "law-platform"
  resource_group_name = var.resource_group_name
  location            = "eastus2"
}

module "app_insights" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights.git?ref=v1.0.0"

  name                = "appi-platform"
  resource_group_name = var.resource_group_name
  location            = "eastus2"
  workspace_id        = module.workspace.id
}

module "read_key" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-application-insights-api-key.git?ref=v1.0.0"

  name                    = "platform-dashboards-read"
  application_insights_id = module.app_insights.id
  read_permissions        = ["api", "aggregate"]
}

module "key_vault" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-key-vault.git?ref=v1.0.0"

  tenant_id = data.azurerm_client_config.current.tenant_id

  name                = "kv-platform-secrets"
  resource_group_name = var.resource_group_name
  location            = "eastus2"
}

resource "azurerm_key_vault_secret" "read_key" {
  name         = "appi-dashboards-read-key"
  value        = module.read_key.api_key
  key_vault_id = module.key_vault.id
}
```

> 🔒 The secret flows module → Key Vault in one apply. Restrict who can read state, and rotate
> the key on a schedule by changing its `name`.

</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:---:|---|---|
| `name` | `string` | ✅ | — | Name of the API key (immutable / force-new). |
| `application_insights_id` | `string` | ✅ | — | Resource ID of the parent component (force-new). |
| `read_permissions` | `set(string)` | — | `[]` | Read scopes to grant. |
| `write_permissions` | `set(string)` | — | `[]` | Write scopes to grant. |
| `timeouts` | `object(...)` | — | `null` | Optional create/read/delete timeouts. |

<details><summary><strong>Full input schemas</strong></summary>

```hcl
variable "name" {
  type = string
  # Immutable. Changing it forces a new key (and revokes the old secret).
}

variable "application_insights_id" {
  type = string
  # Resource ID of the Application Insights component (…/Microsoft.Insights/components/…).
  # Immutable / force-new. Consumed from a sibling module by id.
}

variable "read_permissions" {
  type    = set(string)
  default = []
  # Legal members (case sensitive): "agentconfig", "aggregate", "api",
  # "draft", "extendqueries", "search". At least one read or write permission
  # must be present, or the plan is rejected.
}

variable "write_permissions" {
  type    = set(string)
  default = []
  # Legal member (case sensitive): "annotations".
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    delete = optional(string)
  })
  default = null
  # No "update" timeout — every field is force-new.
}
```

</details>

## 🧾 Outputs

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

## 🧠 Architecture Notes

- **Force-new everywhere.** The provider marks all four arguments as force-new, so this module
  has no update path. Any change is a destroy-and-recreate that revokes the previous secret and
  issues a new one. Plan diffs on this resource always show replacement, never in-place update.
- **The secret is write-once.** `api_key` is a computed, sensitive attribute returned only at
  creation. It cannot be read back, and an import leaves it empty. Capture it at creation
  (example 11) and store it out of band. This module cannot avoid emitting it — generating the
  secret is the resource's sole purpose — so the output is marked `sensitive = true` and never
  echoed elsewhere.
- **Least privilege is enforced, not just encouraged.** `read_permissions` and
  `write_permissions` default to empty sets, and a plan-time validation rejects a key with no
  permissions at all (the provider requires at least one). Each member is validated against its
  closed legal set, so a typo like `"searchh"` fails at plan time rather than at apply.
- **`for_each` over `count` for fleets.** When provisioning multiple keys (example 10), key the
  map by a durable name so adding or removing one key never re-indexes the others.
- **No `tags`.** This resource type does not support tags, so the module deliberately omits the
  `tags` variable that most modules in this suite carry; label the parent component instead.
- **`features {}` is the caller's.** The module declares no provider block. If it appears not to
  initialize in isolation, the cause is a missing caller-side `provider "azurerm" { features {} }`.

## 🧱 Design Principles

| Concern | Secure default (empty call) | Opt-out (caller must type it) |
|---|---|---|
| Read scope | `read_permissions = []` (nothing granted) | name specific read scopes |
| Write scope | `write_permissions = []` (nothing granted) | `write_permissions = ["annotations"]` |
| Permission validity | closed sets enforced at plan time | — (invalid members cannot plan) |
| No-permission key | rejected at plan time | name at least one scope |
| Secret handling | `api_key` emitted `sensitive = true` | — (store out of band; never commit) |

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module with `?ref=v1.0.0` — never a branch.
- This is plan-only in the library; a human applies from CI after review.
- The caller supplies `provider "azurerm" { features {} }` and authentication before any
  `plan`/`apply`.

## 🧪 Testing

The offline proof gate runs without cloud credentials:

| Check | Command | What it proves |
|---|---|---|
| Initialization | `terraform init -backend=false` | Provider constraints resolve; no backend needed. |
| Validation | `terraform validate` | Types, permission enums, and the at-least-one-permission rule hold. |
| Formatting | `terraform fmt -check` | Canonical formatting. |

`validate` exercises the typed contract; **`plan` is what exercises every `validation {}` block**, offline
and without credentials — through a module call validate evaluates no variable values and reports success.
What only a real `apply` exercises: the Azure API call that generates the secret, the parent-component
existence check, and the actual force-new replacement behavior.

## 💬 Example Output

```console
$ terraform output
id                      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-observability/providers/Microsoft.Insights/components/appi-platform/apiKeys/6f0e0b1a-1c2d-4e3f-8a9b-0c1d2e3f4a5b"
name                    = "platform-dashboards-read"
application_insights_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-observability/providers/Microsoft.Insights/components/appi-platform"
read_permissions        = toset(["aggregate", "api"])
write_permissions       = toset([])
api_key                 = (sensitive value)
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `At least one read or write permission must be defined` | Both permission sets are empty. | Name at least one member in `read_permissions` or `write_permissions`. |
| Plan error naming legal permission values | A permission member is misspelled or wrong-cased. | Use exact, case-sensitive members from the legal sets. |
| Plan shows replacement for a trivial change | Every argument is force-new. | Expected; the old secret is revoked and a new one issued. Roll the secret to consumers. |
| `api_key` is empty after `terraform import` | The secret cannot be retrieved after creation. | Recover it from where it was stored at creation, or recreate the key. |
| Provider fails to initialize in isolation | Missing caller-side `features {}` block. | Add `provider "azurerm" { features {} }` to the root module. |
| `AuthorizationFailed` on apply | Identity lacks API-key management rights on the component. | Grant **Application Insights Component Contributor** at the component or its resource group. |

## 🔗 Related Docs

- Provider resource: [`azurerm_application_insights_api_key`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/application_insights_api_key)
- Parent resource: [`azurerm_application_insights`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/application_insights)
- Azure Monitor permissions: [Microsoft.Insights operations](https://learn.microsoft.com/azure/role-based-access-control/permissions/monitor#microsoftinsights)
- Sibling modules: `terraform-azurerm-application-insights`, `terraform-azurerm-log-analytics-workspace`, `terraform-azurerm-key-vault`
- This module's `SCOPE.md`

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*

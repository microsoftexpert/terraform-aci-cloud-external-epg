# 💙 Cisco ACI **Cloud External EPG** Terraform Module

> Manage a Cisco ACI **cloud external EPG** and its **subnet-based endpoint selectors** — the Cloud Network Controller's classification of external (non-cloud) IP prefixes for contract enforcement (class `cloudExternalEPg`, DN `uni/tn-{tenant}/cloudapp-{app}/cloudextepg-{name}`) and its matching selectors (class `cloudExtEPSelector`) — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-2-2E7D32)

## 🧩 Overview

This module manages an ACI cloud external EPG together with its subnet-based endpoint selectors as one
coherent, secure-by-default unit:

- 🌍 **The cloud external EPG** (`aci_cloud_external_epg.this`) — the Cloud Network Controller's construct for classifying external (on-premises, internet, or site-to-site) IP prefixes into a policy group for contract enforcement, addressed by the Distinguished Name `uni/tn-{tenant}/cloudapp-{app}/cloudextepg-{name}`.
- 🌐 **Subnet-based endpoint selectors** (`aci_cloud_endpoint_selectorfor_external_epgs.this`, `for_each`) — the CIDR-block matchers that classify external traffic into the EPG, keyed by a stable natural key (the selector name).
- 🛡️ **A secure, contract-first posture by default** — the EPG stays out of the preferred group (`pref_gr_memb = "exclude"`), so a contract remains required for reachability, and no encapsulation-scoped flooding is forced.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform`), `name_alias`, and `description`. This classic resource carries no `annotations` / `tags` key-value lists.
- 🔗 **Classic flat-DN relations** — optional `relation_to_vrf_dn`, contract (`provided`/`consumed`/`consumed-interface`/`intra-EPG`/`taboo`), contract-master, and custom-QoS-policy bindings, each a Distinguished Name of an object owned by another module.
- 🔑 **Scope, not credentials** — the cloud external EPG takes its parent Cloud Application container DN (`cloud_application_container_dn`) as a required input; authentication and the APIC URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** the cloud external EPG is how a Cloud Network Controller tenant expresses "these external prefixes are one policy group" — the cloud analog of an on-premises L3Out's external network instance profile. Its VRF relation determines the L3 context external traffic is evaluated against; its route-reachability setting scopes how far that external reachability extends (site, internet, or beyond); and its subnet selectors are the CIDR blocks that actually populate the group. A contract-first default (no preferred-group membership) means external reachability is deny-by-default until a contract is deliberately attached.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  cac["terraform-aci-cloud-application-container"]:::sib
  cee["terraform-aci-cloud-external-epg (this module)"]:::this
  cext["aci_cloud_external_epg - class cloudExternalEPg - DN uni/tn-{t}/cloudapp-{a}/cloudextepg-{n}"]:::keystone
  sel["aci_cloud_endpoint_selectorfor_external_epgs - class cloudExtEPSelector (for_each)"]:::keystone
  vrf["terraform-aci-vrf"]:::sib
  ctr["terraform-aci-contract"]:::sib
  cepg["terraform-aci-cloud-epg (on-prem-facing sibling)"]:::sib

  cac -->|"cloud_application_container_dn"| cee
  cee -->|"manages"| cext
  cee -->|"for_each endpoint_selectors"| sel
  vrf -->|"relation_to_vrf_dn"| cee
  ctr -->|"relation_to_*_contract_dns"| cee
  cee -->|"id (cloud external EPG DN)"| ctr

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
```

The cloud external EPG sits under a Cloud Application container (its parent, via `cloud_application_container_dn`) and, like its on-premises-facing sibling `terraform-aci-cloud-epg`, binds to a VRF and to contracts — each by Distinguished Name, since this is a classic (SDKv2) resource. It emits its `id` (the EPG DN) for contract bindings authored from the consumer's side.

## 🧬 What this module builds

```mermaid
graph TD
  cacdn["cloud_application_container_dn (required)"]:::in
  cei["cloud_external_epg object (posture + classic flat relations)"]:::in
  sel["endpoint_selectors map (for_each)"]:::in
  this["aci_cloud_external_epg.this (keystone, cloudExternalEPg)"]:::this
  sub["aci_cloud_endpoint_selectorfor_external_epgs.this (for_each, cloudExtEPSelector)"]:::this
  oid["output: id (cloud external EPG DN)"]:::out
  osel["output: endpoint_selector_dns (map)"]:::out

  cacdn --> this
  cei --> this
  this --> sub
  sel --> sub
  this --> oid
  sub --> osel

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_cloud_external_epg` | `this` | 1 (keystone) | The cloud external EPG / external-reachability policy group (`cloudExternalEPg`). |
| `aci_cloud_endpoint_selectorfor_external_epgs` | `this` | 0..N (`for_each` over `endpoint_selectors`) | Subnet-based selectors that classify external CIDRs into the EPG (`cloudExtEPSelector`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | Cloud-Application-container-scoped — requires a parent `cloud_application_container_dn`. Cloud Network Controller only (not an on-premises APIC). |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`cloud_external_epg.name` is immutable.** Changing it forces replacement of the cloud external EPG — and every endpoint selector under it. Treat renames as migrations.
- ⚠️ **The parent is wired through `cloud_applicationcontainer_dn`, the resource's own required attribute** — there is no generic `parent_dn` here. `aci_cloud_external_epg` has not migrated to the plugin-framework, so it has none of that shape's conveniences.
- ℹ️ **Both resources in this module are classic (SDKv2).** The keystone carries only the singular `annotation` marker — no `annotations` / `tags` key-value lists — and every contract-style relation is a flat `relation_fv_rs_*` / `relation_cloud_rs_*` string or set-of-strings attribute holding Distinguished Names, not the migrated typed `relation_to_*` name-based objects seen on bridge domain / tenant / application EPG.
- ⚠️ **`flood_on_encap` and `pref_gr_memb` are `"enabled"`/`"disabled"` and `"include"`/`"exclude"` strings** under the hood; this module surfaces them as `bool` and renders the string form in `main.tf`.
- ⚠️ **`exception_tag` is a numeric string (`"0"`-`"512"`)**; the module validates the range at plan time while keeping the field a `string` to match the provider's own type.
- ℹ️ **The endpoint selector's `match_expression` attribute exists on the live schema but is documented by the provider as unused for this selector type** ("this selector only match subnets") — the module intentionally omits it and models `subnet` as the sole match criterion.
- ⚠️ **`is_shared` on the endpoint selector is a `"yes"`/`"no"` string**; the module surfaces it as `bool`, preserving the provider's own default (`true` / `"yes"`).
- ⚠️ **`validate_relation_dn` (provider default `true`)** fails the apply if `relation_to_vrf_dn` or any contract/QoS-policy/contract-master DN points at an object that does not yet exist — create the referenced object first, or in the same apply.
- 🔒 **Cloud Network Controller only.** Both `aci_cloud_external_epg` and `aci_cloud_endpoint_selectorfor_external_epgs` are unsupported against an on-premises APIC fabric.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / modify the cloud external EPG and its endpoint selectors:** the `tenant-admin` role (or a custom role with **cloud-tenant-networking** write privilege), scoped to the tenant's own security domain, on the Cloud Network Controller.
- **Referenced VRF, contracts, contract interfaces, taboo contract, contract-master EPGs, and custom QoS policy:** **read** privilege on each object named by the classic flat-DN relations.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco Cloud Network Controller (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller. In production, set `insecure = false` with proper CA trust — the provider's own default (`insecure = true`) is not a safe steady state.
- **This construct exists only on a Cloud Network Controller** (AWS / Azure / GCP), not an on-premises APIC.
- The parent Cloud Application container (`cloud_application_container_dn`) already exists.
- If `relation_to_vrf_dn` is set, the referenced VRF exists (and a Cloud Context Profile scopes its reachability into the target cloud regions) so the provider's DN validation passes; any referenced contracts, contract interfaces, taboo contract, contract-master EPGs, or QoS policy already exist.

## 📁 Module Structure

```
terraform-aci-cloud-external-epg/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # cloud_application_container_dn + cloud_external_epg object + endpoint_selectors map — deeply typed, secure defaults, heredoc schema, validations
├── main.tf          # aci_cloud_external_epg.this (keystone) + aci_cloud_endpoint_selectorfor_external_epgs.this (for_each children)
├── outputs.tf       # id (the EPG DN) first, then name, endpoint_selector_dns
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id # from terraform-aci-cloud-application-container
  cloud_external_epg             = { name = "internet-ext" }
}

output "cloud_external_epg_dn" {
  value = module.cloud_external_epg.id # pass this to a contract binding authored from the consumer's side
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `cloud_application_container_dn` | string (DN) | terraform-aci-cloud-application-container |
| `cloud_external_epg` | `object({...})` | caller (name + posture + metadata tail + classic flat relations) |
| `endpoint_selectors` | `map(object({...}))` | caller |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Cloud external EPG DN (`uni/tn-{tenant}/cloudapp-{app}/cloudextepg-{name}`) — primary reference | downstream policy authored from the consumer's side (e.g. contract bindings), audits |
| `name` | Cloud external EPG name | composition / audit |
| `endpoint_selector_dns` | Map of selector name → selector DN | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a cloud external EPG with secure defaults</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg             = { name = "internet-ext" }
}
```

> 💡 The minimal call creates the EPG out of the preferred group (`pref_gr_memb = "exclude"`), so a contract stays required for reachability. No endpoint selectors and no relations exist yet — nothing is classified until you add both.
</details>

<details><summary><strong>2 · Binding the cloud external EPG to a VRF</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg = {
    name              = "internet-ext"
    relation_to_vrf_dn = module.vrf.id
  }
}
```

> ℹ️ `relation_to_vrf_dn` binds the cloud external EPG to a VRF by Distinguished Name — the L3 context external traffic is evaluated against. Without it, the EPG has no cloud VRF association.
</details>

<details><summary><strong>3 · A single subnet-based endpoint selector — default route</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg             = { name = "internet-ext", relation_to_vrf_dn = module.vrf.id }

  endpoint_selectors = {
    "any" = { subnet = "0.0.0.0/0" }
  }
}
```

> 💡 `endpoint_selectors` is a map keyed by a stable natural key — here the selector name — so adding a second selector later never disturbs this one's address in state. `0.0.0.0/0` classifies all external (non-cloud) traffic into this EPG.
</details>

<details><summary><strong>4 · Multiple named subnet selectors</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg             = { name = "partner-ext", relation_to_vrf_dn = module.vrf.id }

  endpoint_selectors = {
    "partner-a" = { subnet = "203.0.113.0/24" }
    "partner-b" = { subnet = "198.51.100.0/24" }
  }
}
```

> ℹ️ Each map entry becomes its own `aci_cloud_endpoint_selectorfor_external_epgs` resource under the EPG via `for_each` — order-independent, and safe to add or remove entries without touching the others.
</details>

<details><summary><strong>5 · Explicit shared-route control on a selector</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg             = { name = "shared-ext", relation_to_vrf_dn = module.vrf.id }

  endpoint_selectors = {
    "not-shared" = { subnet = "10.20.0.0/16", is_shared = false }
  }
}
```

> ℹ️ `is_shared` defaults to `true` (`"yes"`, the provider's own default). Set it to `false` to disable shared route control for a selector whose reachability should not be shared.
</details>

<details><summary><strong>6 · Providing a contract</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg = {
    name                               = "internet-ext"
    relation_to_vrf_dn                 = module.vrf.id
    relation_to_provided_contract_dns  = [module.contract.id]
  }

  endpoint_selectors = {
    "any" = { subnet = "0.0.0.0/0" }
  }
}
```

> 🔒 Because `pref_gr_memb` defaults to `"exclude"`, this contract is what actually opens reachability to/from the classified external prefixes — without it, the EPG's traffic is denied by default.
</details>

<details><summary><strong>7 · Consuming a contract</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg = {
    name                               = "internet-ext"
    relation_to_vrf_dn                 = module.vrf.id
    relation_to_consumed_contract_dns  = [module.contract.id]
  }

  endpoint_selectors = {
    "any" = { subnet = "0.0.0.0/0" }
  }
}
```

> ℹ️ `relation_to_consumed_contract_dns` is a set of contract DNs consumed by this cloud external EPG — the mirror of `relation_to_provided_contract_dns`.
</details>

<details><summary><strong>8 · Consuming a contract interface</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg = {
    name                                          = "internet-ext"
    relation_to_vrf_dn                            = module.vrf.id
    relation_to_consumed_contract_interface_dns   = [module.imported_contract.id]
  }
}
```

> ℹ️ `relation_to_consumed_contract_interface_dns` consumes a contract exported from another tenant via an imported contract interface (`vzCPIf`), by DN.
</details>

<details><summary><strong>9 · Intra-EPG isolation contract</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg = {
    name                                 = "isolated-ext"
    relation_to_vrf_dn                   = module.vrf.id
    relation_to_intra_epg_contract_dns   = [module.intra_epg_contract.id]
  }
}
```

> ⚠️ `relation_to_intra_epg_contract_dns` enforces a contract between endpoints classified into this same EPG — use it to restrict east-west traffic within the group rather than allowing it unconditionally.
</details>

<details><summary><strong>10 · A taboo (deny) contract</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg = {
    name                          = "internet-ext"
    relation_to_vrf_dn             = module.vrf.id
    relation_to_taboo_contract_dns = [module.taboo_contract.id]
  }
}
```

> ℹ️ `relation_to_taboo_contract_dns` attaches an explicit deny rule (`vzTaboo`) layered on top of whatever the provided/consumed contracts otherwise permit.
</details>

<details><summary><strong>11 · Contract-master inheritance</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg = {
    name                              = "internet-ext"
    relation_to_vrf_dn                = module.vrf.id
    relation_to_contract_master_dns   = [module.cloud_epg.id]
  }
}
```

> ℹ️ `relation_to_contract_master_dns` inherits the contract relationships of another EPG (its "contract master") by DN, so this EPG does not need to restate them.
</details>

<details><summary><strong>12 · Preferred-group membership (explicit opt-in)</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg = {
    name          = "trusted-ext"
    pref_gr_memb  = true
  }
}
```

> ⚠️ `pref_gr_memb = true` renders `"include"`, placing the EPG in the VRF's preferred group — traffic to/from other preferred-group members is permitted **without a contract**. This widens reachability versus the default; use it deliberately, only for trusted groups.
</details>

<details><summary><strong>13 · Route reachability and QoS priority</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg = {
    name                = "global-ext"
    relation_to_vrf_dn  = module.vrf.id
    route_reachability  = "internet"
    prio                = "level3"
  }

  endpoint_selectors = {
    "any" = { subnet = "0.0.0.0/0" }
  }
}
```

> ⚠️ `route_reachability = "internet"` widens the external reachability scope beyond the default `"inter-site"` — confirm this matches the intended blast radius before applying.
</details>

<details><summary><strong>14 · A fully-specified cloud external EPG (posture + relations + selectors combined)</strong></summary>

```hcl
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg = {
    name                               = "internet-ext"
    name_alias                         = "Internet-External"
    description                        = "External EPG for internet-facing reachability"
    relation_to_vrf_dn                 = module.vrf.id
    relation_to_provided_contract_dns  = [module.contract.id]
    route_reachability                 = "internet"
    prio                               = "level2"
  }

  endpoint_selectors = {
    "any" = { subnet = "0.0.0.0/0", description = "Any external prefix" }
  }
}
```

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → cloud application container → cloud external EPG → contract</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The tenant — the root everything nests under.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "cloud-prod", description = "Cloud production tenant" }
}

# 2) A VRF in the tenant — the L3 context the cloud EPGs route within.
module "vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "cloud-vrf" }
}

# 3) A Cloud Application container — the cloud analog of an application profile.
module "cloud_application_container" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-cloud-application-container.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  cloud_application_container = { name = "cloud-app" }
}

# 4) A contract in the same tenant — governs traffic to/from the external prefixes.
module "contract" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-contract.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  contract  = { name = "internet-out" }
}

# 5) This module: a cloud external EPG bound to the VRF, providing the contract,
#    with a default-route selector.
module "cloud_external_epg" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-cloud-external-epg.git?ref=v1.0.0"

  cloud_application_container_dn = module.cloud_application_container.id
  cloud_external_epg = {
    name                              = "internet-ext"
    relation_to_vrf_dn                = module.vrf.id
    relation_to_provided_contract_dns = [module.contract.id]
  }

  endpoint_selectors = {
    "any" = { subnet = "0.0.0.0/0" }
  }
}

output "cloud_external_epg_dn" { value = module.cloud_external_epg.id }
```

> 🏗️ One tenant, one VRF, and one Cloud Application container in; a cloud external EPG classifying internet-facing traffic out — the contract binds to it purely by DN, exactly like the on-premises `terraform-aci-application-epg` sibling binds to `terraform-aci-contract`. This module is the external-reachability anchor between the cloud VRF and every contract that governs traffic to/from it.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `cloud_application_container_dn` | `string` | ✅ | — | Parent Cloud Application container DN (`uni/tn-{tenant}/cloudapp-{name}`); wired to the keystone's `cloud_applicationcontainer_dn`. |
| `cloud_external_epg` | `object({...})` | ✅ | — | The cloud external EPG: name, match/QoS/preferred-group/route-reachability posture, metadata tail, and classic flat-DN relations. |
| `endpoint_selectors` | `map(object({...}))` | ➖ | `{}` | Subnet-based endpoint selectors under the EPG, keyed by a stable natural key (the selector name). |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "cloud_application_container_dn" {
  type = string
  # validation: must match ^uni/tn-[^/]+/cloudapp-[^/]+$ (a Cloud Application container DN)
}

variable "cloud_external_epg" {
  type = object({
    name               = string                             # REQUIRED, immutable (force-new), 1-64 chars
    match_t            = optional(string, "AtleastOne")      # All | AtleastOne | AtmostOne | None.
    flood_on_encap     = optional(bool, false)               # false -> "disabled", true -> "enabled".
    pref_gr_memb       = optional(bool, false)               # false -> "exclude" (contract required), true -> "include".
    prio               = optional(string, "unspecified")     # unspecified | level1..level6.
    route_reachability = optional(string, "inter-site")      # unspecified | inter-site | internet | site-ext | inter-site-ext.
    exception_tag      = optional(string, null)               # "0"-"512" numeric string; null leaves it unmanaged.
    annotation         = optional(string, "orchestrator:terraform") # ACI annotation marker.
    name_alias         = optional(string, null)               # GUI display alias.
    description        = optional(string, null)               # Free-form description.

    relation_to_vrf_dn                          = optional(string, null)     # relation_cloud_rs_cloud_epg_ctx, by DN.
    relation_to_custom_qos_policy_dn            = optional(string, null)     # relation_fv_rs_cust_qos_pol, by DN.
    relation_to_provided_contract_dns           = optional(list(string), []) # relation_fv_rs_prov, by DN.
    relation_to_consumed_contract_dns           = optional(list(string), []) # relation_fv_rs_cons, by DN.
    relation_to_consumed_contract_interface_dns = optional(list(string), []) # relation_fv_rs_cons_if, by DN.
    relation_to_intra_epg_contract_dns          = optional(list(string), []) # relation_fv_rs_intra_epg, by DN.
    relation_to_taboo_contract_dns              = optional(list(string), []) # relation_fv_rs_prot_by, by DN.
    relation_to_contract_master_dns             = optional(list(string), []) # relation_fv_rs_sec_inherited, by DN.
  })
  # validations: name length/charset; match_t / prio / route_reachability enums; exception_tag numeric range
}

variable "endpoint_selectors" {
  type = map(object({
    subnet      = string                     # REQUIRED. External CIDR block, e.g. "0.0.0.0/0" or "203.0.113.0/24".
    is_shared   = optional(bool, true)        # true -> "yes" (provider default), false -> "no".
    description = optional(string, null)
    name_alias  = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
  }))
  default = {}
  # validation: subnet must look like a CIDR block (address/prefix)
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Cloud external EPG Distinguished Name (`uni/tn-{tenant}/cloudapp-{app}/cloudextepg-{name}`) | Primary cross-module reference — pass as the DN input to downstream policy (e.g. a contract binding authored from the consumer's side). |
| `name` | Cloud external EPG name | For composition / audit. |
| `endpoint_selector_dns` | Map of selector name → selector DN | For downstream reference / audit. |

## 🧠 Architecture Notes

- **Two resources, one keystone.** `aci_cloud_external_epg.this` is the keystone; `aci_cloud_endpoint_selectorfor_external_epgs.this` is iterated with `for_each` over the `endpoint_selectors` map because a selector is meaningless without its EPG and belongs in this module rather than a separate one.
- **Parent wired through the resource's own attribute.** `cloud_applicationcontainer_dn` is the only parent-reference attribute this classic resource exposes — there is no generic `parent_dn` to prefer instead.
- **Classic (SDKv2) shape throughout.** Both resources predate the plugin-framework migration: the keystone carries only the singular `annotation` marker (no `annotations` / `tags` lists), and every contract-style relation is a flat `relation_fv_rs_*` / `relation_cloud_rs_*` attribute holding Distinguished Names — modeled here as explicit `relation_to_*_dn(s)` inputs for naming consistency with the rest of the library, while `main.tf` stays faithful to the live (classic) attribute names.
- **Boolean ergonomics.** `flood_on_encap`, `pref_gr_memb`, and `endpoint_selectors[*].is_shared` are all surfaced as Terraform `bool` and rendered to the provider's string enums (`"enabled"`/`"disabled"`, `"include"`/`"exclude"`, `"yes"`/`"no"`) in `main.tf`.
- **Stable `for_each` keys.** `endpoint_selectors` is keyed by a stable natural key — the selector name — so inserting or removing one selector never disturbs another's address in state, unlike a `count`-indexed list.
- **Null-when-empty for relation sets.** The list-typed classic relations (`relation_to_provided_contract_dns`, etc.) are passed as `null` (not an empty list) when the caller supplies none, so the module never fights provider-computed state or produces a spurious diff.
- **A deliberately narrow selector schema.** The selector's `match_expression` attribute exists on the live schema but the provider documents it as inert for this selector type; the module surfaces only `subnet` as the match criterion, avoiding a no-op input.
- **Secure by default.** The minimal call keeps the EPG out of the preferred group (`pref_gr_memb = "exclude"`), so contract enforcement stays mandatory, and forces no relation — nothing permissive is created until explicitly opted in.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `cloud_external_epg.pref_gr_memb` | `false` (`"exclude"`) — a contract stays required for reachability | Set `true` to place the EPG in the VRF's preferred group (contract-free reachability among members) — a deliberate widening. |
| `cloud_external_epg.flood_on_encap` | `false` (`"disabled"`) — no forced encapsulation-scoped flooding | Set `true` only where the design requires it. |
| `cloud_external_epg.route_reachability` | `"inter-site"` — the provider's own conservative default | Widen to `"internet"` or `"inter-site-ext"` explicitly when broader reachability is intended. |
| `endpoint_selectors` | `{}` — no CIDR classified until explicitly declared | Add entries to classify specific external prefixes into the EPG. |
| `cloud_external_epg.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker; do not blank it. |
| Classic flat-DN relations | `null` / `[]` — no relation forced | Set explicitly to bind a VRF, contracts, contract-master EPGs, or a QoS policy. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — the cloud external EPG carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a Cloud Network Controller from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `cloud_external_epg` and `endpoint_selectors` object types, runs the name/enum/numeric-range/CIDR-shape validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against a Cloud Network Controller covers these): DN validation of the classic flat-DN relations (server-side `validate_relation_dn`), APIC-side name-collision and subnet-overlap checks, and the computed DNs returned as `id` / `endpoint_selector_dns`.

## 💬 Example Output

```text
$ terraform output
id                     = "uni/tn-cloud-prod/cloudapp-cloud-app/cloudextepg-internet-ext"
name                   = "internet-ext"
endpoint_selector_dns  = {
  "any" = "uni/tn-cloud-prod/cloudapp-cloud-app/cloudextepg-internet-ext/extepselector-any"
}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `cloud_external_epg.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `cloud_external_epg.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| Changing `cloud_external_epg.name` wants to destroy/recreate the EPG | `name` is immutable (force-new) | Treat a rename as a migration; expect the EPG and its endpoint selectors to be replaced. |
| `... must be one of: ...` (match_t / prio / route_reachability) | An enum field is outside its closed set | Use one of the documented values for that field. |
| `endpoint_selectors[*].subnet must look like a CIDR block` | A selector's `subnet` isn't in `address/prefix` form | Supply a valid CIDR, e.g. `"0.0.0.0/0"` or `"203.0.113.0/24"`. |
| Apply fails validating a classic flat-DN relation | The referenced VRF, contract, contract interface, taboo contract, contract-master EPG, or QoS policy does not exist yet | Create the referenced object first (or in the same apply); do not disable `validate_relation_dn`. |
| External traffic isn't reachable even with a provided/consumed contract set | `relation_to_vrf_dn` unset, or the referenced Cloud Context Profile doesn't scope the region | Set `relation_to_vrf_dn` and confirm a Cloud Context Profile covers the target cloud regions. |
| External traffic flows without a contract | `pref_gr_memb = true` (preferred-group membership) | Set `pref_gr_memb = false` (the default) unless contract-free reachability among preferred-group members is intended. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_cloud_external_epg`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/cloud_external_epg)
- Cisco ACI provider — [`aci_cloud_endpoint_selectorfor_external_epgs`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/cloud_endpoint_selectorfor_external_epgs)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — classes `cloudExternalEPg` (cloud external EPG) and `cloudExtEPSelector` (subnet-based endpoint selector).
- Sibling modules: `terraform-aci-tenant`, `terraform-aci-vrf`, `terraform-aci-cloud-application-container`, `terraform-aci-cloud-epg`, `terraform-aci-cloud-context-profile`, `terraform-aci-contract`, `terraform-aci-filter`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*

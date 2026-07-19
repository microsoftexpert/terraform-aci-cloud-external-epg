# SCOPE.md — terraform-aci-cloud-external-epg

## Design intent

Manage a Cisco ACI **cloud external EPG** together with its **subnet-based endpoint selectors** as one
coherent unit, so a cloud application's external (non-cloud) reachability classification and the CIDR
blocks that populate it are authored, versioned, and reviewed atomically. The cloud external EPG
(`aci_cloud_external_epg`, class `cloudExternalEPg`, DN `uni/tn-{tenant}/cloudapp-{app}/cloudextepg-{name}`)
is the keystone; subnet-based endpoint selectors (`aci_cloud_endpoint_selectorfor_external_epgs`, class
`cloudExtEPSelector`) are meaningless on their own — a selector without its cloud external EPG classifies
nothing — so they live here. The parent tenant, the parent Cloud Application container, the VRF, and any
referenced contracts / QoS policy are owned by their own modules and consumed by reference.

## In scope

- `aci_cloud_external_epg.this` — the cloud external EPG (single keystone), including its match/QoS/
  preferred-group/route-reachability posture, the metadata tail (`annotation`, `name_alias`,
  `description`), and the classic flat contract-style relations (`relation_to_vrf_dn`,
  `relation_to_custom_qos_policy_dn`, `relation_to_provided_contract_dns`,
  `relation_to_consumed_contract_dns`, `relation_to_consumed_contract_interface_dns`,
  `relation_to_intra_epg_contract_dns`, `relation_to_taboo_contract_dns`,
  `relation_to_contract_master_dns`).
- `aci_cloud_endpoint_selectorfor_external_epgs.this` — subnet-based endpoint selectors under the cloud
  external EPG, created with `for_each` over a typed `endpoint_selectors` map keyed by selector name.

## Out of scope / consumed by DN

- The parent tenant — owned by `terraform-aci-tenant`, consumed indirectly through the Cloud Application
  container's own tenant scoping.
- The parent Cloud Application container (`cloud_application_container_dn`) — owned by
  `terraform-aci-cloud-application-container`, consumed as the cloud external EPG's
  `cloud_applicationcontainer_dn`.
- The VRF referenced by `relation_to_vrf_dn` — owned by `terraform-aci-vrf`, consumed **by DN**. A cloud VRF's
  reachability into cloud regions is further scoped by a Cloud Context Profile
  (`terraform-aci-cloud-context-profile`), which is not referenced directly from this module.
- Contracts referenced by `relation_to_provided_contract_dns` / `relation_to_consumed_contract_dns` /
  `relation_to_consumed_contract_interface_dns` / `relation_to_intra_epg_contract_dns` /
  `relation_to_taboo_contract_dns` — owned by `terraform-aci-contract` / `terraform-aci-filter` /
  `terraform-aci-imported-contract`, consumed **by DN**.
- The custom QoS policy referenced by `relation_to_custom_qos_policy_dn` — owned by its own QoS module,
  consumed **by DN**.
- EPGs referenced by `relation_to_contract_master_dns` (contract-master inheritance) — owned by their own
  EPG modules, consumed **by DN**.
- `aci_cloud_service_endpoint_selector` — **not modeled by this module.** Its own required parent attribute
  is `cloud_service_epg_dn` (the Cloud Service EPG, a distinct keystone), not this module's cloud external
  EPG. It belongs to `terraform-aci-cloud-service-epg`.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `cloud_application_container_dn` | string (DN) | terraform-aci-cloud-application-container |
| `cloud_external_epg` | object({...}) | caller (name + posture + metadata + classic flat relations) |
| `endpoint_selectors` | map(object({...})) | caller |

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with **cloud-tenant-networking** write privilege) scoped to the
  tenant's security domain, to create/modify the cloud external EPG and its endpoint selectors on the Cloud
  Network Controller.
- **Read** on the VRF, contracts, contract interfaces, taboo contract, contract-master EPGs, and custom QoS
  policy referenced by the classic flat relations.

## Cisco ACI Prerequisites

- A reachable Cloud Network Controller (`ACI_URL`) whose version is compatible with the `~> 2.20` provider,
  with the provider configured and authenticated by the caller (never in this module); in production,
  `insecure = false` with proper CA trust.
- **This construct exists only on a Cisco Cloud Network Controller** (AWS / Azure / GCP), not an on-premises
  APIC — `aci_cloud_external_epg` and `aci_cloud_endpoint_selectorfor_external_epgs` are unsupported against
  an on-premises fabric.
- The parent Cloud Application container (`cloud_application_container_dn`) already exists.
- If `relation_to_vrf_dn` is set, the referenced VRF exists (and a Cloud Context Profile scopes its
  reachability into the target cloud regions) so the provider's DN validation passes; any referenced
  contracts, contract interfaces, taboo contract, contract-master EPGs, or QoS policy already exist.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Cloud external EPG DN (`uni/tn-{tenant}/cloudapp-{app}/cloudextepg-{name}`) | downstream policy authored from the consumer's side (e.g. contract bindings), audits |
| `name` | Cloud external EPG name | composition / audit |
| `endpoint_selector_dns` | Map of selector name → selector DN | audits / downstream reference |

## Provider gotchas

- `name` is immutable (force-new) — a rename replaces the cloud external EPG (and its endpoint selectors).
- The parent is wired through `cloud_applicationcontainer_dn` — this classic resource's own required
  parent attribute. It has no generic `parent_dn`; that shape belongs only to resources that have been
  migrated to the plugin-framework, which this one has not.
- `aci_cloud_external_epg` and `aci_cloud_endpoint_selectorfor_external_epgs` are both classic (SDKv2)
  resources: the keystone carries only the singular `annotation` marker (no `annotations` / `tags`
  key-value lists), and every contract-style relation is a flat `relation_fv_rs_*` / `relation_cloud_rs_*`
  string or set-of-strings attribute taking Distinguished Names — not the migrated typed `relation_to_*`
  name-based objects seen on bridge domain / tenant / application EPG.
- `flood_on_encap` and `pref_gr_memb` are `"enabled"`/`"disabled"` and `"include"`/`"exclude"` strings under
  the hood; the module surfaces them as `bool` and renders the string form in `main.tf`.
- `exception_tag` is a numeric string (`"0"`-`"512"`); the module validates the range at plan time while
  keeping the field a `string` to match the provider's own type.
- The endpoint selector's own `match_expression` attribute exists on the live schema but the provider
  documents it as unused for this selector type ("this selector only match subnets"); the module
  intentionally omits it rather than expose a no-op input, and models the selector's `subnet` as the sole
  match criterion.
- `is_shared` on the endpoint selector is a `"yes"`/`"no"` string; the module surfaces it as `bool` and
  preserves the provider's own default (`true` / `"yes"`).
- `validate_relation_dn` (provider default `true`) fails apply if `relation_to_vrf_dn` or any contract /
  QoS-policy / contract-master DN points at an object that does not yet exist — create the referenced
  object first, or in the same apply, rather than disabling validation.
- This entire construct (`aci_cloud_external_epg`, `aci_cloud_endpoint_selectorfor_external_epgs`) is
  supported on the Cisco Cloud Network Controller only.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_cloud_external_epg.this` and endpoint
  selectors are a `for_each` map keyed by selector name (never `count`), so adding a selector never churns
  the set.
- Per this suite's secure-by-default convention, the minimal call keeps the cloud external EPG out of the
  preferred group (`pref_gr_memb` defaults to `false` / `"exclude"`, so a contract stays required for
  reachability) and forces no relation.
- Per this suite's type-is-the-contract convention, every enum field is validated at plan time, and this
  classic keystone's contract-style relations are modeled as explicit `relation_to_*`-named DN inputs
  (`relation_to_provided_contract_dns`, etc.) even though the underlying provider attribute is the flat
  `relation_fv_rs_*` shape — the module-level naming stays consistent across the library while the
  `main.tf` wiring stays faithful to the live (classic) schema.
- Per this suite's identity convention, the cloud external EPG `id` (its DN) is emitted first, followed by
  a map of endpoint-selector DNs, for downstream wiring.
- `aci_cloud_service_endpoint_selector` is deliberately excluded from this module — its required parent
  attribute names a different keystone (Cloud Service EPG), so bolting it on here would break the
  single-keystone convention this suite follows.

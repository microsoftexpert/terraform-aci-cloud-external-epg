output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the cloud external EPG —
    uni/tn-{tenant}/cloudapp-{app}/cloudextepg-{name}. This is the primary
    cross-module reference: pass it as cloud_external_epg_dn to any module that
    binds to this cloud external EPG (e.g. a contract consumption authored from
    the consumer's side).
  EOT
  value       = aci_cloud_external_epg.this.id
}

output "name" {
  description = "The cloud external EPG name (cloudExternalEPg.name)."
  value       = aci_cloud_external_epg.this.name
}

output "endpoint_selector_dns" {
  description = "Map of selector name => selector DN (cloudExtEPSelector) for every managed subnet-based endpoint selector."
  value       = { for k, s in aci_cloud_endpoint_selectorfor_external_epgs.this : k => s.id }
}

variable "kubeconfig_path" {
  type    = string
  default = "../../../talay-cluster/stacks/bootstrap/kubeconfig.yaml"
}

variable "keycloak_domain" {
  type = string
}

variable "postgres_host" {
  type    = string
  default = "postgresql.data.svc.cluster.local"
}

variable "postgres_database" {
  type    = string
  default = "talay"
}

variable "postgres_username" {
  type    = string
  default = "talay"
}

variable "vault_postgresql_key" {
  type    = string
  default = "platform/postgresql"
}

variable "vault_keycloak_key" {
  type    = string
  default = "platform/keycloak"
}

variable "providers_image" {
  description = "Keycloak eklentileri imajı (github.com/cantalay/talay-keycloak-providers, etiket + digest; herkese açık). Boş: eklenti yok."
  type        = string
  default     = "ghcr.io/cantalay/talay-keycloak-providers:sha-7a47850@sha256:9f2fdc87016be3a6ecff82199d6daaa1b48c016abd80f89efef0f24a142a9a67"
}

variable "vault_realm_secrets_key" {
  description = "Realm sırlarının Vault yolu (Keycloak dosya kasası; alanlar <realm>_<anahtar>). Boş: kapalı."
  type        = string
  default     = "platform/keycloak-realm-vault"
}

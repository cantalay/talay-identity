variable "keycloak_url" {
  description = "Keycloak base URL; /auth içermez."
  type        = string
}

variable "platform_realm" {
  description = "Existing realm used for platform administrator SSO."
  type        = string
  default     = "monitoring"
}

variable "platform_admin_username" {
  description = "Existing Keycloak user granted Talay platform administrator access."
  type        = string
  default     = "alicant"
}

variable "argocd_url" {
  type = string
}

variable "vault_url" {
  type = string
}

variable "vault_oidc_client_secret" {
  description = "Vault OIDC confidential client secret. Supply from Vault through TF_VAR_vault_oidc_client_secret."
  type        = string
  sensitive   = true
  ephemeral   = true
}

variable "vault_oidc_client_secret_version" {
  description = "Increment to rotate the write-only Keycloak client secret."
  type        = string
  default     = "1"
}

variable "vitafinder_storefront_url" {
  description = "Public VitaFinder storefront URL."
  type        = string
  default     = "https://vita-pick.com"
}

variable "vitafinder_admin_url" {
  description = "Public VitaFinder admin URL."
  type        = string
  default     = "https://admin.vita-pick.com"
}

variable "todogi_web_url" {
  description = "ToDoGi web adresi (gateway dönüşü /signin/callback ve PKCE yedek istemcisi)."
  type        = string
  default     = "https://todogi.net"
}

variable "todogi_admin_url" {
  description = "ToDoGi yönetim paneli adresi (gateway sosyal giriş dönüşü /signin/callback)."
  type        = string
  default     = "https://admin.todogi.net"
}

variable "gateway_admin_client_secrets" {
  description = "Realm adına göre <realm>-gateway-admin secret'ları (write-only). Vault kv/apps/todogi/keycloak GATEWAY_REALMS_<REALM>_ADMINCLIENTSECRET değerlerinden TF_VAR ile verilir."
  type        = map(string)
  default     = {}
  sensitive   = true
  ephemeral   = true
}

variable "vitafinder_social_login" {
  description = "VitaPick Google / Apple ile giriş (modül social_login). Sırlar Keycloak kasası referansıdır; kimlikler gizli değildir. null: kapalı."
  type = object({
    google = optional(object({
      client_id         = string
      client_secret_ref = string
    }))
    apple = optional(object({
      client_id = string
      team_id   = string
      key_id    = string
      p8_ref    = string
    }))
  })
  # Kimlikler gizli değil; sırlar Keycloak dosya kasasında (Vault kv/platform/keycloak-realm-vault, alan vitafinder_<anahtar>;
  # referans realm önekisiz: $${vault.<anahtar>}). Varsayılan depoda durur ki değişkensiz bir apply sağlayıcıyı silmesin.
  default = {
    google = {
      client_id         = "469478267904-j9g23jonbbcshuqua161722m2eqhq3oa.apps.googleusercontent.com"
      client_secret_ref = "$${vault.googleclientsecret}"
    }
  }
}

variable "todogi_social_login" {
  description = "ToDoGi Google / Apple ile giriş (modül social_login; VitaPick deseni). Sırlar Keycloak kasası referansıdır; kimlikler gizli değildir. null: kapalı."
  type = object({
    google = optional(object({
      client_id         = string
      client_secret_ref = string
    }))
    apple = optional(object({
      client_id = string
      team_id   = string
      key_id    = string
      p8_ref    = string
    }))
  })
  # Kimlikler (Google Cloud "todogi" projesi OAuth web istemcisi; Apple Services ID, Team ID, Key ID) gelince buraya yazılır,
  # sırlar Keycloak dosya kasasına (Vault kv/platform/keycloak-realm-vault, alanlar todogi_googleclientsecret ve todogi_applep8;
  # referans realm öneksiz: $${vault.googleclientsecret}, $${vault.applep8}). Varsayılan depoda durur ki değişkensiz bir apply sağlayıcıları
  # silmesin. Örnek:
  #   google = { client_id = "<id>.apps.googleusercontent.com", client_secret_ref = "$${vault.googleclientsecret}" }
  #   apple  = { client_id = "com.cantalay.todogi.signin", team_id = "<TEAMID>", key_id = "<KEYID>", p8_ref = "$${vault.applep8}" }
  default = {
    google = {
      client_id         = "88900538260-5t2ikgpcir7u1t87eoiofj1th4i2gi35.apps.googleusercontent.com"
      client_secret_ref = "$${vault.googleclientsecret}"
    }
    apple = {
      client_id = "com.cantalay.todogi.signin"
      team_id   = "LPQN4SDJY6"
      key_id    = "3KC33ZB69B"
      p8_ref    = "$${vault.applep8}"
    }
  }
}

variable "todogi_apple_p8" {
  description = "ToDoGi Apple .p8 içeriği (write-only, ephemeral; state'e yazılmaz). Apple eklentisi kasa referansını çözmediğinden zorunlu: Vault kv/platform/keycloak-realm-vault todogi_applep8 alanından TF_VAR_todogi_apple_p8 ile verilir."
  type        = string
  default     = null
  sensitive   = true
  ephemeral   = true
}

variable "todogi_worker_client_secret" {
  description = "todogi-worker (İP-20 hesap silme) client secret'ı (write-only). Vault kv/apps/todogi/worker KEYCLOAK_ADMIN_CLIENT_SECRET'tan TF_VAR ile verilir; state'e yazılmaz."
  type        = string
  default     = null
  sensitive   = true
  ephemeral   = true
}

variable "bscoach_backend_client_secret" {
  description = "bscoach-backend (rol atama + hesap silme) client secret'ı (write-only). Vault kv/apps/bscoach/api KEYCLOAK_ADMIN_CLIENT_SECRET'tan TF_VAR ile verilir; state'e yazılmaz."
  type        = string
  default     = null
  sensitive   = true
  ephemeral   = true
}

variable "tela_web_url" {
  type    = string
  default = "https://telatv.net"
}

variable "tela_social_login" {
  description = "TelaTV Google / Apple ile giriş (modül social_login; ToDoGi deseni). Sırlar Keycloak kasası referansıdır (Vault kv/platform/keycloak-realm-vault tela_googleclientsecret, tela_applep8); kimlikler gizli değildir. null: kapalı."
  type = object({
    google = optional(object({
      client_id         = string
      client_secret_ref = string
    }))
    apple = optional(object({
      client_id   = string
      team_id     = string
      key_id      = string
      p8_ref      = string
      store_token = optional(bool, true)
    }))
  })
  default = {
    google = {
      client_id         = "841442351161-7672c10lpr6u2b3knbafflrms51h6fgq.apps.googleusercontent.com"
      client_secret_ref = "$${vault.googleclientsecret}"
    }
    apple = {
      client_id   = "com.cantalay.tela.signin"
      team_id     = "LPQN4SDJY6"
      key_id      = "4449ULL95U"
      p8_ref      = "$${vault.applep8}"
      store_token = true
    }
  }
}

variable "tela_apple_p8" {
  description = "TelaTV Apple .p8 içeriği (write-only, ephemeral; state'e yazılmaz). Vault kv/platform/keycloak-realm-vault tela_applep8 alanından TF_VAR_tela_apple_p8 ile verilir."
  type        = string
  default     = null
  sensitive   = true
  ephemeral   = true
}

variable "bscoach_web_url" {
  type    = string
  default = "https://bscoach.net"
}

variable "bscoach_social_login" {
  description = "BS Coach Google / Apple ile giriş (modül social_login; ToDoGi deseni). Sırlar Keycloak kasası referansıdır (Vault kv/platform/keycloak-realm-vault bscoach_googleclientsecret, bscoach_applep8); kimlikler gizli değildir. null: kapalı."
  type = object({
    google = optional(object({
      client_id         = string
      client_secret_ref = string
    }))
    apple = optional(object({
      client_id   = string
      team_id     = string
      key_id      = string
      p8_ref      = string
      store_token = optional(bool, true)
    }))
  })
  default = {
    google = {
      client_id         = "163455508608-rjadr8t23q16ckt35hd6nva7v4a39m12.apps.googleusercontent.com"
      client_secret_ref = "$${vault.googleclientsecret}"
    }
    apple = {
      client_id   = "com.cantalay.bscoach.signin"
      team_id     = "LPQN4SDJY6"
      key_id      = "USFFSRN46K"
      p8_ref      = "$${vault.applep8}"
      store_token = true
    }
  }
}

variable "bscoach_apple_p8" {
  description = "BS Coach Apple .p8 içeriği (write-only, ephemeral; state'e yazılmaz). Vault kv/platform/keycloak-realm-vault bscoach_applep8 alanından TF_VAR_bscoach_apple_p8 ile verilir."
  type        = string
  default     = null
  sensitive   = true
  ephemeral   = true
}

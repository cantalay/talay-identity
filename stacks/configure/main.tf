module "keycloak_configuration" {
  source = "../../modules/keycloak-configuration"

  keycloak_url                     = var.keycloak_url
  platform_realm                   = var.platform_realm
  platform_admin_username          = var.platform_admin_username
  argocd_url                       = var.argocd_url
  vault_url                        = var.vault_url
  vault_oidc_client_secret         = var.vault_oidc_client_secret
  vault_oidc_client_secret_version = var.vault_oidc_client_secret_version
}

module "vitafinder_identity" {
  source = "../../modules/application-identity"

  keycloak_url = var.keycloak_url
  realm_name   = "vitafinder"
  display_name = "VitaFinder"
  browser_clients = {
    storefront = {
      root_url = var.vitafinder_storefront_url
    }
    admin = {
      root_url              = var.vitafinder_admin_url
      access_token_lifespan = "180"
    }
  }
  realm_roles = [
    "admin",
    "auditor",
    "catalog_editor",
    "marketing_approver",
    "marketing_editor",
    "pricing_analyst",
    "provider_operator",
    "support",
    "user",
  ]
  gateway_client_enabled      = true
  gateway_admin_client_secret = lookup(var.gateway_admin_client_secrets, "vitafinder", null)
  # Google / Apple ile giriş: web vitrin geri dönüşü ve mobil uygulama şeması (apps/mobile app.config.ts scheme)
  gateway_redirect_uris = ["${var.vitafinder_storefront_url}/giris/geri", "vitapick://auth"]
  social_login          = var.vitafinder_social_login
}

moved {
  from = data.keycloak_realm.platform
  to   = module.keycloak_configuration.data.keycloak_realm.platform
}

moved {
  from = data.keycloak_user.platform_admin
  to   = module.keycloak_configuration.data.keycloak_user.platform_admin
}

moved {
  from = keycloak_group.platform_admins
  to   = module.keycloak_configuration.keycloak_group.platform_admins
}

moved {
  from = keycloak_user_groups.platform_admin
  to   = module.keycloak_configuration.keycloak_user_groups.platform_admin
}

moved {
  from = keycloak_openid_client.argocd
  to   = module.keycloak_configuration.keycloak_openid_client.argocd
}

moved {
  from = keycloak_openid_group_membership_protocol_mapper.argocd_groups
  to   = module.keycloak_configuration.keycloak_openid_group_membership_protocol_mapper.argocd_groups
}

moved {
  from = keycloak_openid_client.vault
  to   = module.keycloak_configuration.keycloak_openid_client.vault
}

moved {
  from = keycloak_openid_group_membership_protocol_mapper.vault_groups
  to   = module.keycloak_configuration.keycloak_openid_group_membership_protocol_mapper.vault_groups
}

# Finance Follower: kişisel kullanım; kayıt kapalı, kullanıcılar admin konsolundan açılır.
# Giriş yalnız auth-gateway (/auth/financefollower/*) üzerinden; tarayıcı (PKCE) client'ı yok.
module "financefollower_identity" {
  source = "../../modules/application-identity"

  keycloak_url                = var.keycloak_url
  realm_name                  = "financefollower"
  display_name                = "Finance Follower"
  browser_clients             = {}
  realm_roles                 = ["admin", "viewer"]
  default_role                = "viewer"
  registration_allowed        = false
  gateway_client_enabled      = true
  gateway_admin_client_secret = lookup(var.gateway_admin_client_secrets, "financefollower", null)
}

# Colony Conquest (mobil oyun): kayıt açık (oyun içi form + misafir hesabı), giriş yalnız auth-gateway
# (/auth/conquest/*); tarayıcı client'ı yok. Hesap silme API'si conquest-gateway-admin servis hesabını kullanır.
# Mobil oturum offline token'dır (auth-gateway GATEWAY_REALMS_CONQUEST_OFFLINEACCESS): kullanıldıkça düşmez, 30 gün
# hareketsizlikte düşer (Keycloak offline oturum varsayılanı); SSO üst sınırı (90 gün) uygulanmaz.
module "conquest_identity" {
  source = "../../modules/application-identity"

  keycloak_url                = var.keycloak_url
  realm_name                  = "conquest"
  display_name                = "Colony Conquest"
  browser_clients             = {}
  realm_roles                 = ["admin", "user"]
  default_role                = "user"
  registration_allowed        = true
  gateway_client_enabled      = true
  gateway_admin_client_secret = lookup(var.gateway_admin_client_secrets, "conquest", null)
  sso_session_idle_timeout    = "720h"
  offline_access_enabled      = true

  # Game Center ile giriş (conquorer docs/62 §12; talay-keycloak-providers). Kullanıcılar misafir hesapları gibi sentetik
  # e-postalı. Play Games, Play Console Games projesi ve OAuth web istemcisi hazır olunca (sır Vault'ta, kasa referansıyla) açılır.
  platform_identity = {
    game_center_bundle_ids = ["com.cantalay.colony"] # iOS paket kimliği; Android com.cantalay.colonyconquest kalır
    email_domain           = "platform.conquest.invalid"
    last_name              = "Conquest"
  }
}

# Notify (merkezi bildirim servisi) yönetim paneli: kayıt kapalı, kullanıcılar admin konsolundan açılır.
# Roller: viewer okur, operator gönderir ve cihaz/mesaj işlemleri yapar, admin yapılandırır.
# Giriş yalnız auth-gateway (/auth/notify/*) üzerinden; tarayıcı (PKCE) client'ı yok.
module "notify_identity" {
  source = "../../modules/application-identity"

  keycloak_url                = var.keycloak_url
  realm_name                  = "notify"
  display_name                = "Notify"
  browser_clients             = {}
  realm_roles                 = ["admin", "operator", "viewer"]
  default_role                = "viewer"
  registration_allowed        = false
  gateway_client_enabled      = true
  gateway_admin_client_secret = lookup(var.gateway_admin_client_secrets, "notify", null)
}

# Tela (IPTV & Social TV & Creator platformu, kod adı; tela-core/talay.yaml): kayıt açık (web/mobil kendi formu), giriş
# yalnız auth-gateway (/auth/tela/*); tarayıcı (PKCE) client'ı yok. İzinler tela-api'de rollere göre (Permissions.java);
# yönetim rolleri Keycloak admin konsolundan atanır. TV'ler kendi cihaz jetonunu kullanır (ADR-T004), Keycloak oturumu değil.
# Mobil oturum 30 gün hareketsizlikte düşer (90 gün üst sınır). Google/Apple: tela_social_login; dönüş web'de
# telatv.net/auth/callback, uygulamada tela://callback. Sağlayıcı ad vermezse Keycloak profil sayfası açılmasın diye ad isteğe bağlı.
module "tela_identity" {
  source = "../../modules/application-identity"

  keycloak_url    = var.keycloak_url
  realm_name      = "tela"
  display_name    = "Tela"
  browser_clients = {}
  realm_roles = ["user", "admin", "policy-editor", "policy-approver", "legal-officer", "incident-commander", "support",
  "auditor", "catalog-editor"]
  default_role                = "user"
  registration_allowed        = true
  gateway_client_enabled      = true
  gateway_redirect_uris       = ["${var.tela_web_url}/auth/callback", "tela://callback"]
  gateway_base_url            = var.tela_web_url
  gateway_admin_client_secret = lookup(var.gateway_admin_client_secrets, "tela", null)
  sso_session_idle_timeout    = "720h"
  social_login                = var.tela_social_login
  social_apple_p8             = var.tela_apple_p8
  person_name_optional        = true
  # Üyelerin çoğu e-postasını onaylamadan kullanıyor: aynı adresle Google/Apple gelince reddetmek yerine birleştir (2026-12-27)
  social_link_existing_accounts = "claim-unverified"
}

# ToDoGi (görev + liste + ev bütçesi; todogi-be/talay.yaml): kayıt açık (uygulamanın kendi formu), giriş auth-gateway
# üzerinden. Realm elle kurulmuştu (gateway'in varsayılan realm'i: /auth/* ve /auth/todogi/*); D19 gereği eski kullanıcılar
# korunmaz ama realm yeniden oluşturulmaz, import edilir. İstemciler mevcut adlarıyla kalır: gateway varsayılan realm ayarı
# KEYCLOAK_CLIENT_ID=auth ve yönetim istemcisi auth-gateway-admin bu adlara bağlı. Mobil oturum offline token (todogi
# gateway'in varsayılan realm'i olduğundan KEYCLOAK_OFFLINE_ACCESS=true, İP-04). E-posta onayı ve parola sıfırlama
# gateway bağlantılarıyla (Keycloak sayfası yok): verify_email false kalır, kullanıcı onaylamadan da girer (prototip A6).
# Realm SMTP'si yalnız yönetim konsolundan elle eylem için: scripts/configure-realm-email.sh. Google/Apple: todogi_social_login.
module "todogi_identity" {
  source = "../../modules/application-identity"

  keycloak_url = var.keycloak_url
  realm_name   = "todogi"
  display_name = "ToDoGi"
  browser_clients = {
    web = {
      root_url = var.todogi_web_url
    }
  }
  # admin: yönetim paneli (admin.todogi.net, todogi-api /v1/admin/*). Varsayılan değil; yalnız elle atanır
  # (yönetim konsolu ya da todogi-be docs/RUNBOOK "Yönetim paneli"). Kayıtla gelen rol yine yalnız user.
  realm_roles             = ["user", "admin"]
  default_role            = "user"
  registration_allowed    = true
  gateway_client_enabled  = true
  gateway_client_id       = "auth"
  gateway_admin_client_id = "auth-gateway-admin"
  # Yönetim paneli Google/Apple girişi aynı gateway istemcisiyle (kc_idp_hint), dönüş admin.todogi.net/signin/callback.
  gateway_redirect_uris = [
    "${var.todogi_web_url}/signin/callback",
    "${var.todogi_admin_url}/signin/callback",
    "todogi://auth",
  ]
  gateway_base_url            = var.todogi_web_url
  gateway_admin_client_secret = lookup(var.gateway_admin_client_secrets, "todogi", null)
  sso_session_idle_timeout    = "720h"
  offline_access_enabled      = true
  verify_email                = false
  social_login                = var.todogi_social_login
  social_apple_p8             = var.todogi_apple_p8
  person_name_optional        = true
}

# Elle kurulmuş realm ve istemcileri (2026-11-22 admin API'den okunan kimlikler). Apply sonrası kaldırılabilir.
import {
  to = module.todogi_identity.keycloak_realm.application
  id = "todogi"
}

import {
  to = module.todogi_identity.keycloak_openid_client.gateway[0]
  id = "todogi/c0da0ed7-c720-417a-bab7-508b9a86bda9"
}

import {
  to = module.todogi_identity.keycloak_openid_client.gateway_admin[0]
  id = "todogi/4beb54a7-dcaf-40fc-abfa-af8c49b6886c"
}

import {
  to = module.todogi_identity.keycloak_default_roles.application
  id = "todogi/9ec75fb6-4fc6-4ca3-a03d-8e415a745917"
}

# ToDoGi worker yönetim istemcisi (İP-20 hesap silme): girişsiz e-posta yolu ve işletim yolunda Keycloak kullanıcısını
# yönetim API'siyle siler (client_credentials). Yalnız realm-management manage-users; gateway yönetim istemcisinden
# (query/view-users) dar. Sır Vault kv/apps/todogi/worker KEYCLOAK_ADMIN_CLIENT_SECRET'tan TF_VAR ile (write-only).
resource "keycloak_openid_client" "todogi_worker" {
  realm_id  = module.todogi_identity.realm
  client_id = "todogi-worker"
  name      = "ToDoGi Worker"
  enabled   = true

  access_type                  = "CONFIDENTIAL"
  service_accounts_enabled     = true
  standard_flow_enabled        = false
  implicit_flow_enabled        = false
  direct_access_grants_enabled = false
  valid_redirect_uris          = []
  web_origins                  = []
  # Yalnız aşağıdaki realm-management rolü token'a girer; ek yetki vermez.
  full_scope_allowed       = true
  client_secret_wo         = var.todogi_worker_client_secret
  client_secret_wo_version = "1"
}

data "keycloak_openid_client" "todogi_realm_management" {
  realm_id  = module.todogi_identity.realm
  client_id = "realm-management"
}

resource "keycloak_openid_client_service_account_role" "todogi_worker" {
  realm_id                = module.todogi_identity.realm
  service_account_user_id = keycloak_openid_client.todogi_worker.service_account_user_id
  client_id               = data.keycloak_openid_client.todogi_realm_management.id
  role                    = "manage-users"
}

# BS Coach (spor kulübü / antrenör uygulaması; ~/home-projects/bs-coach docs/30-kimlik-keycloak.md): kayıt açık (uygulamanın
# kendi formu), giriş yalnız auth-gateway (/auth/bscoach/*); tarayıcı (PKCE) istemcisi yok, web alan adı henüz yok.
# Realm rolleri kaba uygulama türüdür (coach hoca, manager yönetici, guardian veli, athlete sporcu; bir kullanıcıda birden
# çok olabilir). Varsayılan rol YOK: roller uygulama içi davet/onboarding ile bscoach-backend servis hesabı tarafından atanır;
# kulüp bazlı ince yetki uygulama DB'sinde. platform_admin: süper yönetici, yalnız Keycloak admin konsolundan atanır.
# Mobil oturum offline token (auth-gateway GATEWAY_REALMS_BSCOACH_OFFLINEACCESS), 30 gün hareketsizlikte düşer.
# E-posta onayı/parola sıfırlama gateway bağlantılarıyla (Keycloak sayfası yok): verify_email false; gönderici alan adı TODO.
# Google/Apple henüz kapalı (todogi_social_login deseni: bscoach_social_login + bscoach_apple_p8 + gateway_redirect_uris).
module "bscoach_identity" {
  source = "../../modules/application-identity"

  keycloak_url                = var.keycloak_url
  realm_name                  = "bscoach"
  display_name                = "BS Coach"
  browser_clients             = {}
  realm_roles                 = ["coach", "manager", "guardian", "athlete", "platform_admin"]
  default_role                = null
  registration_allowed        = true
  gateway_client_enabled      = true
  gateway_redirect_uris       = ["${var.bscoach_web_url}/signin/callback", "bscoach://auth"]
  gateway_base_url            = var.bscoach_web_url
  gateway_admin_client_secret = lookup(var.gateway_admin_client_secrets, "bscoach", null)
  sso_session_idle_timeout    = "720h"
  # Salonda zayıf internet: yanıtı kaybolan yenileme bir kez daha denenebilir (yoksa koç yeniden giriş yapar).
  refresh_token_max_reuse = 1
  offline_access_enabled  = true
  verify_email            = false
  person_name_optional    = true
  # Google/Apple (İP-76). Yaş kapısı, onaylar ve davet kuralı bscoach-api'de: tamamlanmamış sosyal hesap hiçbir veri görmez.
  # Hesap silinince Apple izni iptal edilir (talay-keycloak-providers apple-token-revoker; store_token).
  social_login    = var.bscoach_social_login
  social_apple_p8 = var.bscoach_apple_p8
}

# BS Coach backend yönetim istemcisi (client_credentials): davet/onboarding'de kullanıcıya realm rolü atar (coach/manager/
# guardian/athlete; platform_admin'i ATAMAZ, uygulama kodu buna izin vermemeli) ve hesap silmede Keycloak kullanıcısını siler.
# Yalnız realm-management manage-users + view-realm (rol eşlemesi için realm rollerini okur). Sır Vault kv/apps/bscoach/api
# KEYCLOAK_ADMIN_CLIENT_SECRET'tan TF_VAR_bscoach_backend_client_secret ile (write-only, state'e yazılmaz).
resource "keycloak_openid_client" "bscoach_backend" {
  realm_id  = module.bscoach_identity.realm
  client_id = "bscoach-backend"
  name      = "BS Coach Backend"
  enabled   = true

  access_type                  = "CONFIDENTIAL"
  service_accounts_enabled     = true
  standard_flow_enabled        = false
  implicit_flow_enabled        = false
  direct_access_grants_enabled = false
  valid_redirect_uris          = []
  web_origins                  = []
  # Yalnız aşağıdaki realm-management rolleri token'a girer; ek yetki vermez.
  full_scope_allowed       = true
  client_secret_wo         = var.bscoach_backend_client_secret
  client_secret_wo_version = "1"
}

data "keycloak_openid_client" "bscoach_realm_management" {
  realm_id  = module.bscoach_identity.realm
  client_id = "realm-management"
  # depends_on = [module.bscoach_identity] YOK (İP-76): modülde herhangi bir değişiklik beklerken okuma apply'a ertelenir,
  # client_id "bilinmiyor" olur ve aşağıdaki roller silinip yeniden oluşturulurdu (hesap silme yetkisi o arada düşer).
}

resource "keycloak_openid_client_service_account_role" "bscoach_backend" {
  for_each = toset(["manage-users", "view-realm"])

  realm_id                = module.bscoach_identity.realm
  service_account_user_id = keycloak_openid_client.bscoach_backend.service_account_user_id
  client_id               = data.keycloak_openid_client.bscoach_realm_management.id
  role                    = each.key
}

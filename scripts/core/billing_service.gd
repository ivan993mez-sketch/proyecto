class_name BillingService
extends RefCounted

# Safe IAP / Billing abstraction prepared for future Google Play Billing & App StoreKit integration.
# During BETA:
#   - NO real payments are processed.
#   - NO fake successful payments are simulated.
#   - NO banking info or payment secrets are stored on the client.
# Post-release: swap provider backend with signed server-side receipt validation.

const BETA_MODE: bool = true

enum PurchaseStatus {
	BETA_LOCKED = 0,
	CANCELLED = 1,
	PENDING = 2,
	FAILED = 3,
}

static func is_vip_purchasable() -> bool:
	return not BETA_MODE

static func get_vip_button_text(lang: String = "ru") -> String:
	return "Скоро после релиза" if lang == "ru" else "Coming after release"

static func request_vip_purchase(_sku_id: String) -> Dictionary:
	# Always blocked safely during beta — never simulates success!
	if BETA_MODE:
		return {
			"ok": false,
			"status": PurchaseStatus.BETA_LOCKED,
			"message_ru": "Оплата VIP откроется после релиза (Google Play / App Store).",
			"message_en": "VIP purchases unlock after release (Google Play / App Store).",
		}
	return {"ok": false, "status": PurchaseStatus.FAILED, "message_ru": "Провайдер оплаты не подключён.", "message_en": "Billing provider not connected."}

static func verify_receipt_stub(_receipt_payload: String) -> bool:
	# Server-side receipt verification hook goes here post-release.
	return false

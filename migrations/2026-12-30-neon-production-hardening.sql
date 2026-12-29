-- JOD X SHOP Neon production hardening
-- Applied to project little-frog-85428477 / branch br-crimson-mouse-bssbegbr / neondb.
-- Keeps Better Auth Data API policies and removes legacy app.is_admin/app.user_id policies.

DROP POLICY IF EXISTS audit_log_admin_only ON jod_app.audit_log;
DROP POLICY IF EXISTS customer_profiles_insert ON jod_app.customer_profiles;
DROP POLICY IF EXISTS customer_profiles_select ON jod_app.customer_profiles;
DROP POLICY IF EXISTS customer_profiles_update ON jod_app.customer_profiles;
DROP POLICY IF EXISTS orders_admin_update ON jod_app.orders;
DROP POLICY IF EXISTS orders_select ON jod_app.orders;
DROP POLICY IF EXISTS support_messages_admin_update ON jod_app.support_messages;
DROP POLICY IF EXISTS support_messages_select ON jod_app.support_messages;
DROP POLICY IF EXISTS wallet_accounts_admin_insert ON jod_app.wallet_accounts;
DROP POLICY IF EXISTS wallet_accounts_admin_update ON jod_app.wallet_accounts;
DROP POLICY IF EXISTS wallet_accounts_insert_self ON jod_app.wallet_accounts;
DROP POLICY IF EXISTS wallet_accounts_select ON jod_app.wallet_accounts;
DROP POLICY IF EXISTS wallet_transactions_admin_insert ON jod_app.wallet_transactions;
DROP POLICY IF EXISTS wallet_transactions_admin_update ON jod_app.wallet_transactions;
DROP POLICY IF EXISTS wallet_transactions_select ON jod_app.wallet_transactions;
DROP POLICY IF EXISTS site_settings_admin_write ON jod_app.site_settings;
DROP POLICY IF EXISTS site_settings_read ON jod_app.site_settings;

GRANT USAGE ON SCHEMA jod_app TO authenticated;
GRANT SELECT ON jod_app.customer_profiles TO authenticated;
GRANT INSERT (user_id, display_name, avatar_url, phone_number)
  ON jod_app.customer_profiles TO authenticated;
GRANT UPDATE (display_name, avatar_url, phone_number, updated_at)
  ON jod_app.customer_profiles TO authenticated;

CREATE INDEX IF NOT EXISTS orders_user_created_idx
  ON jod_app.orders(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS wallet_transactions_user_created_idx
  ON jod_app.wallet_transactions(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS support_messages_user_created_idx
  ON jod_app.support_messages(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS customer_profiles_created_idx
  ON jod_app.customer_profiles(created_at DESC);
CREATE INDEX IF NOT EXISTS user_presence_last_seen_idx
  ON jod_app.user_presence(last_seen_at DESC);
CREATE UNIQUE INDEX IF NOT EXISTS customer_profiles_support_uid_unique
  ON jod_app.customer_profiles(support_uid) WHERE support_uid IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS coupons_code_upper_unique
  ON jod_app.coupons(upper(code));
CREATE UNIQUE INDEX IF NOT EXISTS panel_stock_panel_key_unique
  ON jod_app.panel_stock(panel_key);

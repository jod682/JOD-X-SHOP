-- JOD X SHOP order write-path hardening (2026-12-31)
-- Orders must be created through the authenticated SECURITY DEFINER RPC.
-- Direct Data API INSERT allowed forged pending orders that bypassed the wallet debit
-- and order validation path. The RPC owner retains its internal INSERT privilege.
REVOKE INSERT ON TABLE jod_app.orders FROM authenticated;
DROP POLICY IF EXISTS data_api_orders_insert ON jod_app.orders;

-- Retire the older wallet-only RPC; the current checkout uses create_coupon_order.
REVOKE EXECUTE ON FUNCTION jod_app.create_wallet_order(text,text,text,numeric,text) FROM PUBLIC, authenticated;

-- Keep callable business/admin RPCs scoped to authenticated sessions. Each admin
-- function still performs its own jod_app.is_admin() check in the database.
REVOKE EXECUTE ON FUNCTION jod_app.create_coupon_order(text,text,text,numeric,text,text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION jod_app.create_coupon_order(text,text,text,numeric,text,text,text) TO authenticated;

REVOKE EXECUTE ON FUNCTION jod_app.admin_adjust_wallet(uuid,numeric,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION jod_app.admin_adjust_wallet(uuid,numeric,text) TO authenticated;
REVOKE EXECUTE ON FUNCTION jod_app.admin_create_manual_order(uuid,text,text,text,numeric,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION jod_app.admin_create_manual_order(uuid,text,text,text,numeric,text) TO authenticated;
REVOKE EXECUTE ON FUNCTION jod_app.admin_review_wallet_transaction(uuid,boolean,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION jod_app.admin_review_wallet_transaction(uuid,boolean,text) TO authenticated;
REVOKE EXECUTE ON FUNCTION jod_app.admin_review_withdrawal(uuid,boolean,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION jod_app.admin_review_withdrawal(uuid,boolean,text) TO authenticated;
REVOKE EXECUTE ON FUNCTION jod_app.admin_set_user_ban(uuid,boolean,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION jod_app.admin_set_user_ban(uuid,boolean,text) TO authenticated;
REVOKE EXECUTE ON FUNCTION jod_app.admin_update_order_status(uuid,text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION jod_app.admin_update_order_status(uuid,text,text) TO authenticated;
REVOKE EXECUTE ON FUNCTION jod_app.claim_grandmaster_reward() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION jod_app.claim_grandmaster_reward() TO authenticated;

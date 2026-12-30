-- JOD X SHOP: server-side order validation.
-- Applied to production database neondb on 2026-12-30.
-- UID lookup is served by worker.js and requires Cloudflare secret UPBOT_API_TOKEN.

CREATE OR REPLACE FUNCTION jod_app.create_coupon_order(
  p_service_name text,
  p_package_name text,
  p_player_uid text,
  p_amount numeric,
  p_customer_note text,
  p_coupon_code text,
  p_payment_method text DEFAULT 'manual'
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'jod_app'
AS $function$
DECLARE
  uid uuid;
  bal numeric;
  cp jod_app.coupons%ROWTYPE;
  final_amount numeric;
  disc numeric := 0;
  ord jod_app.orders%ROWTYPE;
  code text;
  trx text;
BEGIN
  uid := auth.uid();
  IF uid IS NULL THEN RAISE EXCEPTION 'authentication_required' USING ERRCODE='42501'; END IF;
  IF jod_app.is_user_banned() THEN RAISE EXCEPTION 'account_banned' USING ERRCODE='42501'; END IF;
  IF p_service_name IS NULL OR length(trim(p_service_name))=0 OR p_amount IS NULL OR p_amount<=0 OR p_amount>1000000 THEN
    RAISE EXCEPTION 'invalid_order';
  END IF;
  IF p_player_uid IS NULL OR p_player_uid !~ '^[0-9]{6,13}$' THEN RAISE EXCEPTION 'invalid_player_uid'; END IF;
  IF p_payment_method IS NULL OR p_payment_method NOT IN ('Wallet','bKash','Nagad') THEN RAISE EXCEPTION 'invalid_payment_method'; END IF;
  IF p_payment_method IN ('bKash','Nagad') THEN
    IF p_customer_note IS NULL OR p_customer_note !~* '^Payment method: (bKash|Nagad); Sender number: 01[3-9][0-9]{8}; Transaction ID: [A-Z0-9]{8,16}$' THEN
      RAISE EXCEPTION 'invalid_payment_details';
    END IF;
    trx := upper(substring(p_customer_note from 'Transaction ID: ([A-Za-z0-9]{8,16})$'));
    IF trx IS NULL OR EXISTS (
      SELECT 1 FROM jod_app.orders o
      WHERE lower(coalesce(o.customer_note,'')) LIKE '%transaction id: ' || lower(trx)
    ) THEN RAISE EXCEPTION 'duplicate_or_invalid_transaction_id'; END IF;
  END IF;
  code := upper(trim(coalesce(p_coupon_code,'')));
  IF code<>'' THEN
    SELECT * INTO cp FROM jod_app.coupons
    WHERE coupons.code=code AND is_active=true
      AND (expires_at IS NULL OR expires_at>now())
      AND (max_uses=0 OR used_count<max_uses) FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'invalid_or_expired_coupon'; END IF;
    disc := least(cp.discount_amount,p_amount);
  END IF;
  final_amount := greatest(0,p_amount-disc);
  IF p_payment_method='Wallet' THEN
    INSERT INTO jod_app.wallet_accounts(user_id,balance) VALUES(uid,0) ON CONFLICT(user_id) DO NOTHING;
    SELECT balance INTO bal FROM jod_app.wallet_accounts WHERE user_id=uid FOR UPDATE;
    IF bal<final_amount THEN RAISE EXCEPTION 'insufficient_wallet_balance'; END IF;
    UPDATE jod_app.wallet_accounts SET balance=balance-final_amount,updated_at=now()
    WHERE user_id=uid RETURNING balance INTO bal;
  END IF;
  INSERT INTO jod_app.orders(
    user_id,order_type,service_name,player_uid,package_name,amount,
    original_amount,discount_amount,coupon_code,status,customer_note
  ) VALUES(
    uid,'shop',p_service_name,p_player_uid,p_package_name,final_amount,
    p_amount,disc,NULLIF(code,''),'pending',p_customer_note
  ) RETURNING * INTO ord;
  IF p_payment_method='Wallet' THEN
    INSERT INTO jod_app.wallet_transactions(user_id,order_id,transaction_type,amount,status,reference)
    VALUES(uid,ord.id,'purchase',final_amount,'completed','Wallet purchase for order '||ord.id::text);
  END IF;
  IF code<>'' THEN UPDATE jod_app.coupons SET used_count=used_count+1 WHERE id=cp.id; END IF;
  RETURN jsonb_build_object(
    'order_id',ord.id,'amount',final_amount,'original_amount',p_amount,
    'discount_amount',disc,'coupon_code',NULLIF(code,''),'balance',bal,'status',ord.status
  );
END;
$function$;

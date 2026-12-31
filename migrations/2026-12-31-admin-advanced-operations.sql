-- JOD X SHOP advanced Admin operations
-- These functions were applied to the Neon production database.
-- Every function checks jod_app.is_admin() inside the database.

CREATE OR REPLACE FUNCTION jod_app.admin_create_manual_order(
 p_user_id uuid,p_service_name text,p_package_name text,p_player_uid text DEFAULT NULL,
 p_amount numeric DEFAULT 0,p_admin_note text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'pg_catalog','jod_app'
AS $$
DECLARE ord jod_app.orders%ROWTYPE;
BEGIN
 IF NOT jod_app.is_admin() THEN RAISE EXCEPTION 'forbidden' USING ERRCODE='42501'; END IF;
 IF p_user_id IS NULL OR NOT EXISTS(SELECT 1 FROM jod_app.customer_profiles WHERE user_id=p_user_id) THEN RAISE EXCEPTION 'user_not_found'; END IF;
 IF p_service_name IS NULL OR length(trim(p_service_name))=0 OR p_package_name IS NULL OR length(trim(p_package_name))=0 THEN RAISE EXCEPTION 'service_and_package_required'; END IF;
 IF p_amount IS NULL OR p_amount<0 OR p_amount>1000000 THEN RAISE EXCEPTION 'invalid_amount'; END IF;
 IF p_player_uid IS NOT NULL AND p_player_uid !~ '^[0-9]{6,13}$' THEN RAISE EXCEPTION 'invalid_player_uid'; END IF;
 INSERT INTO jod_app.orders(user_id,order_type,service_name,player_uid,package_name,amount,original_amount,discount_amount,status,admin_note,customer_note)
 VALUES(p_user_id,'admin_grant',trim(p_service_name),p_player_uid,trim(p_package_name),p_amount,p_amount,0,'processing',left(coalesce(p_admin_note,'Admin granted package'),500),'Direct package grant by Admin')
 RETURNING * INTO ord;
 INSERT INTO jod_app.audit_log(actor_user_id,action,setting_key) VALUES(auth.uid(),'admin_package_granted',ord.id::text);
 RETURN jsonb_build_object('order_id',ord.id,'user_id',p_user_id,'status',ord.status);
END $$;

CREATE OR REPLACE FUNCTION jod_app.admin_review_withdrawal(
 p_request_id uuid,p_approve boolean,p_note text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'pg_catalog','jod_app'
AS $$
DECLARE req jod_app.withdrawal_requests%ROWTYPE;
BEGIN
 IF NOT jod_app.is_admin() THEN RAISE EXCEPTION 'forbidden' USING ERRCODE='42501'; END IF;
 SELECT * INTO req FROM jod_app.withdrawal_requests WHERE id=p_request_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'withdrawal_not_found'; END IF;
 IF req.status<>'pending' THEN RAISE EXCEPTION 'withdrawal_already_reviewed'; END IF;
 UPDATE jod_app.withdrawal_requests SET status=CASE WHEN p_approve THEN 'approved' ELSE 'rejected' END,
 admin_note=left(coalesce(p_note,''),500),updated_at=now() WHERE id=req.id;
 INSERT INTO jod_app.audit_log(actor_user_id,action,setting_key)
 VALUES(auth.uid(),CASE WHEN p_approve THEN 'withdrawal_approved' ELSE 'withdrawal_rejected' END,req.id::text);
 RETURN jsonb_build_object('request_id',req.id,'status',CASE WHEN p_approve THEN 'approved' ELSE 'rejected' END);
END $$;

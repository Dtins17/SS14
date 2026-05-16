-- PHẦN A: PHÂN TÍCH

-- 1. INPUT / OUTPUT
-- Input:
--   p_patient_id INT          -> Mã bệnh nhân
--   p_amount DECIMAL(18,2)    -> Số tiền thanh toán

-- Output:
--   p_message VARCHAR(255)    -> Thông báo trạng thái trả về

-- 2. CHIẾN LƯỢC 1: CHẠY THẲNG + BẮT LỖI
-- Ý tưởng:
--   - Thực hiện UPDATE luôn (trừ tiền ví + giảm công nợ)
--   - Nếu lỗi thì dùng HANDLER để rollback

-- Nhược điểm:
--   - Không kiểm tra trước dữ liệu
--   - Có thể gây âm ví
--   - Không phù hợp hệ thống tài chính
--   - Dữ liệu có thể sai trước khi lỗi xảy ra

-- 3. CHIẾN LƯỢC 2: KIỂM TRA TRƯỚC RỒI XỬ LÝ
-- Ý tưởng:
--   - Kiểm tra số tiền > 0
--   - Kiểm tra số dư ví
--   - Nếu hợp lệ mới thực hiện UPDATE
--   - Nếu sai thì rollback ngay

-- Ưu điểm:
--   - Kiểm soát dữ liệu tốt
--   - Tránh lỗi từ đầu
--   - Đảm bảo không âm tiền
--   - Phù hợp hệ thống thanh toán

-- 4. SO SÁNH
-- Chiến lược 1:
--   + Code nhanh
--   - Không an toàn
--
-- Chiến lược 2:
--   + An toàn cao
--   + Chủ động kiểm soát
--   - Code dài hơn

-- 5. LỰA CHỌN
-- Chọn chiến lược 2 vì đảm bảo tính toàn vẹn dữ liệu
-- và đúng yêu cầu nghiệp vụ thanh toán

-- 6. LUỒNG XỬ LÝ
-- B1: START TRANSACTION
-- B2: Kiểm tra số tiền > 0
-- B3: Lấy số dư ví
-- B4: Nếu không đủ tiền -> ROLLBACK
-- B5: Nếu hợp lệ:
-- - Trừ tiền ví
-- - Giảm công nợ
-- B6: COMMIT
-- B7: Nếu lỗi -> ROLLBACK

-- PHẦN B: TRIỂN KHAI CODE
DROP PROCEDURE IF EXISTS PayHospitalFee;

DELIMITER //

CREATE PROCEDURE PayHospitalFee(
    IN p_patient_id INT,
    IN p_amount DECIMAL(18,2),
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_balance DECIMAL(18,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi hệ thống';
    END;

    START TRANSACTION;

    IF p_amount <= 0 THEN
        SET p_message = 'Lỗi: Số tiền không hợp lệ';
        ROLLBACK;

    ELSE
        SELECT balance INTO v_balance
        FROM Wallets
        WHERE patient_id = p_patient_id;

        IF v_balance < p_amount THEN
            SET p_message = 'Lỗi: Số dư không đủ';
            ROLLBACK;

        ELSE
            UPDATE Wallets
            SET balance = balance - p_amount
            WHERE patient_id = p_patient_id;

            UPDATE Patient_Invoices
            SET total_due = total_due - p_amount
            WHERE patient_id = p_patient_id;

            COMMIT;
            SET p_message = 'Thanh toán thành công';
        END IF;
    END IF;

END //

DELIMITER ;

-- PHẦN C: TEST

CALL PayHospitalFee(1, 200000, @msg);
SELECT @msg;

CALL PayHospitalFee(2, 200000, @msg);
SELECT @msg;

CALL PayHospitalFee(1, -50000, @msg);
SELECT @msg;
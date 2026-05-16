-- PHẦN A – PHÂN TÍCH SỰ CỐ
-- 1. Lệnh CALL để tái hiện lỗi
-- Giả sử procedure cũ tên là PayHospitalFee:
CALL PayHospitalFee(1, 200000);
-- Với patient_id = 1
-- Ví: 500,000
-- Nợ: 1,500,000

-- 2. Kiểm tra dữ liệu sau khi lỗi xảy ra
SELECT * FROM Wallets WHERE patient_id = 1;
SELECT * FROM Patient_Invoices WHERE patient_id = 1;
-- Kết quả có thể gặp:
-- Wallets: bị trừ tiền (còn 300,000)
-- Patient_Invoices: KHÔNG đổi (vẫn 1,500,000)
-- → Sai lệch dữ liệu 

-- 3. Giải thích vi phạm ACID
-- Sự cố này vi phạm tính Atomicity trong ACID.
-- Một transaction đúng phải “all or nothing”.
-- Ở đây hệ thống chỉ chạy 1 nửa (trừ tiền) nhưng không hoàn tất phần còn lại → dữ liệu bị lệch.

-- PHẦN B – SỬA PROCEDURE
-- 1. Xóa procedure cũ
DROP PROCEDURE IF EXISTS PayHospitalFee; 

-- 2. Viết lại procedure có TRANSACTION
DELIMITER //

CREATE PROCEDURE PayHospitalFee(
    IN p_patient_id INT,
    IN p_amount DECIMAL(18,2)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    START TRANSACTION;

    UPDATE Wallets
    SET balance = balance - p_amount
    WHERE patient_id = p_patient_id;

    UPDATE Patient_Invoices
    SET total_due = total_due - p_amount
    WHERE patient_id = p_patient_id;

    COMMIT;

END //

DELIMITER ;

CALL PayHospitalFee(1, 200000);

SELECT * FROM Wallets WHERE patient_id = 1;
SELECT * FROM Patient_Invoices WHERE patient_id = 1;

-- 4. Test rollback

-- Bật dòng này trong procedure:

SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Test loi';
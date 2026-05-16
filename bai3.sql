-- 1. XÁC ĐỊNH INPUT / OUTPUT
-- Input
-- p_patient_id INT -> mã bệnh nhân
-- p_medicine_id INT -> mã thuốc
-- p_quantity INT -> số lượng cấp phát

-- Output
-- Thông báo trạng thái (thành công/lỗi)
-- Loại tham số đề xuất:
-- Dùng OUT parameter:
-- OUT p_message VARCHAR(255)
-- Vì vừa trả được kết quả xử lý, vừa hiển thị ra màn hình cho người dùng

-- 2. GIẢI PHÁP
-- Áp dụng TRANSACTION + kiểm tra điều kiện + rollback
-- Luồng xử lý:
-- Bắt đầu transaction
-- Lấy số lượng tồn kho + giá thuốc
-- Kiểm tra:
-- Nếu stock < quantity -> báo lỗi + rollback
-- Nếu hợp lệ:
-- Trừ kho
-- Cộng công nợ
-- Commit
-- Trả thông báo
-- 3. TRIỂN KHAI MÃ NGUỒN

DELIMITER //

CREATE PROCEDURE DispenseMedicine(
    IN p_patient_id INT,
    IN p_medicine_id INT,
    IN p_quantity INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(18,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi hệ thống';
    END;

    START TRANSACTION;

    SELECT stock, price INTO v_stock, v_price
    FROM Medicines
    WHERE medicine_id = p_medicine_id;

    IF v_stock < p_quantity THEN
        SET p_message = 'Lỗi: Số lượng tồn kho không đủ';
        ROLLBACK;
    ELSE
        UPDATE Medicines
        SET stock = stock - p_quantity
        WHERE medicine_id = p_medicine_id;

        UPDATE Patient_Invoices
        SET total_due = total_due + (p_quantity * v_price)
        WHERE patient_id = p_patient_id;

        COMMIT;
        SET p_message = 'Đã cấp phát thành công';
    END IF;

END //

DELIMITER ;

-- 4. KIỂM THỬ
-- Test: Cấp phát thành công 
CALL DispenseMedicine(1, 1, 2, @msg);
SELECT @msg;

-- Kết quả:
-- Đã cấp phát thành công

-- Test 2: Vượt tồn kho
CALL DispenseMedicine(1, 2, 10, @msg);
SELECT @msg;

-- Vì thuốc id=2 chỉ có 5 cái

-- Kết quả:
-- Lỗi: Số lượng tồn kho không đủ
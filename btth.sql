-- PHẦN A: PHÂN TÍCH

-- Input:
--   p_patient_id INT
--   p_product_id INT
--   p_quantity INT
--
-- Output:
--   p_message VARCHAR(255)
--
-- Sử dụng OUT vì Procedure cần trả về trạng thái xử lý

-- Luồng xử lý:
-- B1: START TRANSACTION
-- B2: Lấy price, stock từ Products
-- B3: Nếu quantity > stock -> ROLLBACK
-- B4: Tính total = quantity * price
-- B5: Lấy balance, status từ Wallets
-- B6: Nếu status = Inactive -> ROLLBACK
-- B7: Nếu balance < total -> ROLLBACK
-- B8: Trừ stock
-- B9: Trừ tiền ví
-- B10: COMMIT

-- Biến sử dụng:
-- v_price, v_stock, v_total, v_balance, v_status


DROP PROCEDURE IF EXISTS ProcessEquipmentPurchase;

DELIMITER //

CREATE PROCEDURE ProcessEquipmentPurchase(
    IN p_patient_id INT,
    IN p_product_id INT,
    IN p_quantity INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_price DECIMAL(18,2);
    DECLARE v_stock INT;
    DECLARE v_total DECIMAL(18,2);
    DECLARE v_balance DECIMAL(18,2);
    DECLARE v_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi hệ thống';
    END;

    START TRANSACTION;

    SELECT price, stock INTO v_price, v_stock
    FROM Products
    WHERE product_id = p_product_id;

    IF p_quantity > v_stock THEN
        SET p_message = 'Thất bại: Kho không đủ sản phẩm';
        ROLLBACK;

    ELSE
        SET v_total = p_quantity * v_price;

        SELECT balance, status INTO v_balance, v_status
        FROM Wallets
        WHERE patient_id = p_patient_id;

        IF v_status = 'Inactive' THEN
            SET p_message = 'Thất bại: Ví đang bị khóa';
            ROLLBACK;

        ELSE
            IF v_balance < v_total THEN
                SET p_message = 'Thất bại: Số dư ví không đủ';
                ROLLBACK;

            ELSE
                UPDATE Products
                SET stock = stock - p_quantity
                WHERE product_id = p_product_id;

                UPDATE Wallets
                SET balance = balance - v_total
                WHERE patient_id = p_patient_id;

                COMMIT;
                SET p_message = 'Thành công: Đã xử lý đơn hàng';
            END IF;
        END IF;
    END IF;

END //

DELIMITER ;


CALL ProcessEquipmentPurchase(1, 1, 1, @msg);
SELECT @msg;

CALL ProcessEquipmentPurchase(1, 1, 1000, @msg);
SELECT @msg;

CALL ProcessEquipmentPurchase(2, 1, 1, @msg);
SELECT @msg;

CALL ProcessEquipmentPurchase(3, 1, 1, @msg);
SELECT @msg;
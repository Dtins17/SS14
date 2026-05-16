-- PHẦN A: PHÂN TÍCH & THIẾT KẾ

-- 1. FLOW XỬ LÝ
-- B1: START TRANSACTION
-- B2: Kiểm tra bệnh nhân đã có giường chưa
-- -> Nếu có -> ROLLBACK + báo lỗi "Bệnh nhân đang lưu trú"
-- B3: Gọi Procedure phụ: tìm giường trống theo khoa
-- B4: Nếu không có giường
-- -> ROLLBACK + báo lỗi "Khoa đã hết giường"
-- B5: Kiểm tra khoa có tồn tại không
-- -> Nếu không -> ROLLBACK + báo lỗi
-- B6: Nếu hợp lệ:
-- - Tạo lịch khám
-- - Gán giường cho bệnh nhân
-- - Update trạng thái giường = occupied
-- B7: COMMIT
-- B8: Nếu lỗi bất kỳ -> ROLLBACK

-- 2. THIẾT KẾ GIAO TIẾP PROCEDURE
-- Procedure phụ: sp_find_available_bed
--   Input:
--     p_dept_id
--   Output:
--     p_bed_id (OUT)
--
-- Procedure master: sp_admit_patient
--   Input:
--     p_patient_id
--     p_doctor_id
--     p_time
--     p_dept_id
--   Output:
--     p_message
--
-- => Dùng OUT parameter để nhận bed_id từ procedure phụ

-- PHẦN B: TRIỂN KHAI CODE`

DELIMITER //

CREATE PROCEDURE sp_find_available_bed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN
    SELECT bed_id INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id
      AND status = 'available'
    LIMIT 1;
END //

CREATE PROCEDURE sp_admit_patient(
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_time DATETIME,
    IN p_dept_id INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_bed_id INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi hệ thống';
    END;

    START TRANSACTION;

    IF EXISTS (
        SELECT 1 FROM Beds
        WHERE patient_id = p_patient_id
          AND status = 'occupied'
    ) THEN
        SET p_message = 'Từ chối: Bệnh nhân đang lưu trú';
        ROLLBACK;

    ELSE
        IF NOT EXISTS (
            SELECT 1 FROM Departments
            WHERE dept_id = p_dept_id
        ) THEN
            SET p_message = 'Từ chối: Khoa không tồn tại';
            ROLLBACK;

        ELSE
            CALL sp_find_available_bed(p_dept_id, v_bed_id);

            IF v_bed_id IS NULL THEN
                SET p_message = 'Từ chối: Khoa hiện đã hết giường';
                ROLLBACK;

            ELSE
                INSERT INTO Appointments(patient_id, doctor_id, appointment_time, dept_id)
                VALUES(p_patient_id, p_doctor_id, p_time, p_dept_id);

                UPDATE Beds
                SET status = 'occupied',
                    patient_id = p_patient_id
                WHERE bed_id = v_bed_id;

                COMMIT;
                SET p_message = 'Nhập viện thành công';
            END IF;

        END IF;

    END IF;

END //

DELIMITER ;

-- PHẦN C: KIỂM THỬ

CALL sp_admit_patient(1, 101, NOW(), 1, @msg);
SELECT @msg;

CALL sp_admit_patient(2, 101, NOW(), 2, @msg);
SELECT @msg;

CALL sp_admit_patient(1, 102, NOW(), 1, @msg);
SELECT @msg;

CALL sp_admit_patient(3, 101, NOW(), 999, @msg);
SELECT @msg;
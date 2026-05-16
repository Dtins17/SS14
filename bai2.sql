-- PHẦN A – PHÂN TÍCH
-- Trường hợp bệnh nhân bị “mất tích” là vi phạm tính Consistency (Tính nhất quán).
-- → Vì dữ liệu sau khi thực hiện không còn đúng với quy tắc hệ thống: mỗi bệnh nhân nội trú phải nằm ở đúng 1 giường.

-- PHẦN B – SỬA MÃ NGUỒN
-- 1. Xóa procedure cũ
DROP PROCEDURE IF EXISTS TransferBed;
-- 2. Tạo lại procedure có TRANSACTION + ROLLBACK
DELIMITER //

CREATE PROCEDURE TransferBed(
    IN p_patient_id INT,
    IN p_new_bed_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    START TRANSACTION;

    UPDATE Beds
    SET patient_id = NULL
    WHERE patient_id = p_patient_id;

    UPDATE Beds
    SET patient_id = p_patient_id
    WHERE bed_id = p_new_bed_id;

    COMMIT;

END //

DELIMITER ;

-- Giải thích:
-- Procedure ban đầu thực hiện 2 bước riêng lẻ nên khi hệ thống lỗi giữa chừng sẽ làm dữ liệu bị sai lệch. 
-- Sau khi bổ sung transaction, nếu có lỗi xảy ra thì toàn bộ thao tác sẽ bị rollback, đảm bảo bệnh nhân không rơi vào trạng thái “không có giường”.


CALL TransferBed(1, 201);

SELECT * FROM Beds;
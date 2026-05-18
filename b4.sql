-- Phân tích
-- Tham số IN: p_patient_id (INT): Mã bệnh nhân
-- Tham số OUT: p_status_message (VARCHAR): Chuỗi thông báo trạng thái giao dịch

-- 1. luồng xử lý
-- B1: (Tiền xử lý): Khai báo Handler bắt lỗi hệ thống.
-- B2: (Khởi tạo): Bắt đầu giao dịch với START TRANSACTION.
-- B3: (Truy xuất): Lấy số dư hiện tại của bệnh nhân từ bảng Wallets.  
-- B4: (Đối chiếu): Nếu Số tiền thanh toán > Số dư -> Kích hoạt ROLLBACK và báo lỗi.
-- B5: (Cập nhật): Nếu hợp lệ, trừ tiền bảng Wallets và giảm nợ bảng Patient_Invoices.  
-- B6: (Xác nhận): Kích hoạt COMMIT để lưu vĩnh viễn và báo thành công.

DELIMITER //

DROP PROCEDURE IF EXISTS OneTouchPayment //

CREATE PROCEDURE OneTouchPayment(
    IN p_patient_id INT,
    IN p_amount DECIMAL(18,2),
    OUT p_status_message VARCHAR(255)
)
BEGIN
    DECLARE v_current_balance DECIMAL(18,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION 
    BEGIN
        ROLLBACK;
        SET p_status_message = 'Lỗi hệ thống: Giao dịch bị gián đoạn và đã được hoàn tác an toàn.';
    END;

    IF p_amount <= 0 THEN
        SET p_status_message = 'Lỗi: Số tiền thanh toán không hợp lệ (Phải lớn hơn 0).';
    ELSE
        START TRANSACTION;

        SELECT balance INTO v_current_balance
        FROM Wallets
        WHERE patient_id = p_patient_id FOR UPDATE;

        IF v_current_balance < p_amount THEN
            ROLLBACK;
            SET p_status_message = 'Lỗi: Số dư ví không đủ để thực hiện thanh toán.';
        ELSE
            UPDATE Wallets 
            SET balance = balance - p_amount 
            WHERE patient_id = p_patient_id;

            UPDATE Patient_Invoices 
            SET total_due = total_due - p_amount 
            WHERE patient_id = p_patient_id;

            COMMIT;
        END IF;
    END IF;

END //

DELIMITER ;
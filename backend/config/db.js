const sql = require("mssql");
require("dotenv").config();

// Cấu hình thông tin kết nối từ cơ sở dữ liệu hoặc file .env
const config = {
  user: process.env.DB_USER || "sa",
  password: process.env.DB_PASSWORD, // Mật khẩu SQL Server của bạn
  server: process.env.DB_SERVER || "localhost",
  database: process.env.DB_DATABASE || "CafeManagement", // ✅ sửa DB_NAME -> DB_DATABASE cho khớp .env
  options: {
    encrypt: false, // Để false nếu chạy dưới local (localhost)
    trustServerCertificate: true, // Bắt buộc khi dùng SQL Server trên máy cục bộ

    // ✅ FIX LỆCH GIỜ HÓA ĐƠN:
    // Mặc định thư viện mssql (useUTC: true) sẽ HIỂU NHẦM mọi giá trị DATETIME
    // lấy từ SQL Server là giờ UTC, dù SQL Server thực chất đang lưu giờ hệ thống
    // Việt Nam (do GETDATE()). Hệ quả: khi trả JSON về, giờ bị "đóng dấu UTC" sai,
    // rồi trình duyệt (new Date(...).toLocaleString("vi-VN")) lại cộng thêm +7 giờ
    // một lần nữa -> giờ in trên hóa đơn bị lệch (thường nhanh hơn ~7 tiếng so với
    // giờ thực tế tại Việt Nam).
    // Đặt useUTC: false để driver hiểu đúng: giá trị DATETIME đọc/ghi là giờ local
    // của máy chạy SQL Server (giờ Việt Nam), không tự ý quy đổi UTC nữa.
    useUTC: false,
  },
};

// Khởi tạo Connection Pool toàn cục
let poolPromise = new sql.ConnectionPool(config)
  .connect()
  .then((pool) => {
    console.log("🔌 Kết nối SQL Server thành công!");
    return pool;
  })
  .catch((err) => {
    console.error("❌ Lỗi kết nối SQL Server chi tiết: ", err);
    process.exit(1);
  });

// Hàm lấy đối tượng kết nối
async function getConnection() {
  return poolPromise;
}

// Bắt buộc phải export đúng cấu trúc object để file server.js đọc được
module.exports = {
  getConnection,
  sql,
};

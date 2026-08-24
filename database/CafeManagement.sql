USE CafeManagement;
GO

-- =====================================================================
-- 1. Xóa các bảng theo đúng thứ tự để tránh lỗi khóa ngoại (Foreign Key)
-- =====================================================================
IF OBJECT_ID('OrderDetails', 'U') IS NOT NULL DROP TABLE OrderDetails;
IF OBJECT_ID('Orders', 'U') IS NOT NULL DROP TABLE Orders;
IF OBJECT_ID('Reservations', 'U') IS NOT NULL DROP TABLE Reservations;
IF OBJECT_ID('Products', 'U') IS NOT NULL DROP TABLE Products;
IF OBJECT_ID('Categories', 'U') IS NOT NULL DROP TABLE Categories;
IF OBJECT_ID('Tables', 'U') IS NOT NULL DROP TABLE Tables;
IF OBJECT_ID('Users', 'U') IS NOT NULL DROP TABLE Users;
IF OBJECT_ID('dbo.FormatVNDateTime', 'FN') IS NOT NULL DROP FUNCTION dbo.FormatVNDateTime;
GO

-- =====================================================================
-- 2. Tạo lại toàn bộ các bảng
-- =====================================================================
CREATE TABLE Categories (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    createdAt DATETIME DEFAULT (CONVERT(datetime, SYSUTCDATETIME() AT TIME ZONE 'UTC' AT TIME ZONE 'SE Asia Standard Time'))
);

CREATE TABLE Products (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    categoryId INT,
    status NVARCHAR(50) DEFAULT 'Active',
    createdAt DATETIME DEFAULT (CONVERT(datetime, SYSUTCDATETIME() AT TIME ZONE 'UTC' AT TIME ZONE 'SE Asia Standard Time')),
    FOREIGN KEY (categoryId) REFERENCES Categories(id) ON DELETE SET NULL
);

CREATE TABLE Users (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    username VARCHAR(100) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role NVARCHAR(50) DEFAULT 'Staff',
    status NVARCHAR(50) DEFAULT 'Active',
    createdAt DATETIME DEFAULT (CONVERT(datetime, SYSUTCDATETIME() AT TIME ZONE 'UTC' AT TIME ZONE 'SE Asia Standard Time'))
);

-- ✅ MỚI: Bảng quản lý bàn trong quán
CREATE TABLE Tables (
    id INT IDENTITY(1,1) PRIMARY KEY,
    table_number NVARCHAR(20) NOT NULL UNIQUE,   -- Ví dụ: "Bàn 01", "Bàn 02"
    capacity INT NOT NULL DEFAULT 4,              -- Sức chứa (số người)
    status NVARCHAR(50) NOT NULL DEFAULT 'Available', -- Available | Reserved | Occupied
    createdAt DATETIME DEFAULT (CONVERT(datetime, SYSUTCDATETIME() AT TIME ZONE 'UTC' AT TIME ZONE 'SE Asia Standard Time'))
);

-- ✅ MỚI: Bảng đặt bàn trước (khách đặt bàn qua web, không cần đăng nhập)
CREATE TABLE Reservations (
    id INT IDENTITY(1,1) PRIMARY KEY,
    table_id INT NOT NULL,
    customer_name NVARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    reservation_time DATETIME NOT NULL,
    number_of_people INT NOT NULL DEFAULT 1,
    note NVARCHAR(255),
    status NVARCHAR(50) NOT NULL DEFAULT 'Pending', -- Pending | Confirmed | Cancelled | Completed
    createdAt DATETIME DEFAULT (CONVERT(datetime, SYSUTCDATETIME() AT TIME ZONE 'UTC' AT TIME ZONE 'SE Asia Standard Time')),
    FOREIGN KEY (table_id) REFERENCES Tables(id) ON DELETE CASCADE
);

CREATE TABLE Orders (
    id INT IDENTITY(1,1) PRIMARY KEY,
    order_date DATETIME DEFAULT (CONVERT(datetime, SYSUTCDATETIME() AT TIME ZONE 'UTC' AT TIME ZONE 'SE Asia Standard Time')),
    total_amount DECIMAL(18,2) NOT NULL,
    table_id INT NULL,                               -- ✅ MỚI: gắn hóa đơn với bàn cụ thể
    status NVARCHAR(50) NOT NULL DEFAULT 'Pending',   -- ✅ MỚI: Pending | Preparing | Served | Paid | Cancelled
    FOREIGN KEY (table_id) REFERENCES Tables(id) ON DELETE SET NULL
);

CREATE TABLE OrderDetails (
    id INT IDENTITY(1,1) PRIMARY KEY,
    order_id INT FOREIGN KEY REFERENCES Orders(id) ON DELETE CASCADE,
    product_id INT FOREIGN KEY REFERENCES Products(id) ON DELETE SET NULL,
    quantity INT NOT NULL,
    price DECIMAL(18,2) NOT NULL
);
GO

-- =====================================================================
-- 2.1 Hàm dùng chung: format DATETIME thành chuỗi hiển thị kiểu Việt Nam
-- (vd: "19:08:41 23/8/2026"), KHÔNG qua JS Date/toLocaleString nữa,
-- vì Node chạy trong Docker container thường có múi giờ hệ thống mặc định
-- là UTC -> nếu để JS tự parse/convert datetime sẽ bị lệch giờ (+7 giờ)
-- khi hiển thị ở trình duyệt. Format sẵn chuỗi ở SQL Server để tránh hẳn
-- vấn đề múi giờ, không phụ thuộc container hay trình duyệt chạy ở đâu.
-- =====================================================================
CREATE FUNCTION dbo.FormatVNDateTime (@dt DATETIME)
RETURNS VARCHAR(30)
AS
BEGIN
    RETURN
        RIGHT('0' + CAST(DATEPART(HOUR, @dt) AS VARCHAR(2)), 2) + ':' +
        RIGHT('0' + CAST(DATEPART(MINUTE, @dt) AS VARCHAR(2)), 2) + ':' +
        RIGHT('0' + CAST(DATEPART(SECOND, @dt) AS VARCHAR(2)), 2) + ' ' +
        CAST(DAY(@dt) AS VARCHAR(2)) + '/' +
        CAST(MONTH(@dt) AS VARCHAR(2)) + '/' +
        CAST(YEAR(@dt) AS VARCHAR(4));
END
GO

-- =====================================================================
-- 3. Chèn dữ liệu mẫu
-- =====================================================================

-- 3.1 Danh mục
INSERT INTO Categories (name) VALUES
(N'Cà Phê'),
(N'Trà Trái Cây'),
(N'Đá Xay (Ice Blended)'),
(N'Trà Sữa'),
(N'Bánh Ngọt & Khách Ăn Kèm');
GO

-- 3.2 Món ăn / thức uống
INSERT INTO Products (name, price, categoryId, status) VALUES
(N'Cà Phê Sữa Đá', 29000, 1, 'Active'),
(N'Cà Phê Đen Đá', 25000, 1, 'Active'),
(N'Bạc Xỉu', 32000, 1, 'Active'),
(N'Espresso Hot', 35000, 1, 'Active'),
(N'Cappuccino', 45000, 1, 'Active'),
(N'Trà Đào Cam Sả', 39000, 2, 'Active'),
(N'Trà Vải Lục Trà', 39000, 2, 'Active'),
(N'Trà Dâu Tây Thượng Hạng', 42000, 2, 'Active'),
(N'Trà Chanh Sả Mật Ong', 35000, 2, 'Active'),
(N'Matcha Đá Xay', 49000, 3, 'Active'),
(N'Choco Cookie Đá Xay', 52000, 3, 'Active'),
(N'Cà Phê Đá Xay Caramel', 49000, 3, 'Active'),
(N'Trà Sữa Trân Châu Truyền Thống', 39000, 4, 'Active'),
(N'Trà Sữa Matcha Đậu Đỏ', 45000, 4, 'Active'),
(N'Oolong Khoai Môn Tươi', 47000, 4, 'Active'),
(N'Bánh Tiramisu', 35000, 5, 'Active'),
(N'Croissant Tỏi Đen', 28000, 5, 'Active');
GO

-- 3.3 Người dùng (mật khẩu đang để thuần cho 4 tài khoản mẫu bên dưới -
-- hệ thống vẫn nhận diện và so sánh đúng nhờ logic trong userService.js;
-- các tài khoản ĐĂNG KÝ MỚI qua web sẽ luôn được hash bằng bcrypt)
INSERT INTO Users (name, username, password, role, status) VALUES
(N'Nguyễn Minh Thuận', 'nguyenminhthuan12055@gmail.com', 'admin123', 'Admin', 'Active'),
(N'Vương Hoàng Thiên Nhi', 'thiennhi@gmail.com', 'nhi123', 'Admin', 'Active'),
(N'Quản Trị Viên', 'admin@gmail.com', '123456', 'Admin', 'Active'),
(N'Nhân Viên A', 'staff1@gmail.com', '123456', 'Staff', 'Active');
GO

-- 3.4 ✅ MỚI: Danh sách bàn mẫu trong quán
INSERT INTO Tables (table_number, capacity, status) VALUES
(N'Bàn 01', 2, 'Available'),
(N'Bàn 02', 2, 'Available'),
(N'Bàn 03', 4, 'Available'),
(N'Bàn 04', 4, 'Available'),
(N'Bàn 05', 4, 'Available'),
(N'Bàn 06', 6, 'Available'),
(N'Bàn 07', 6, 'Available'),
(N'Bàn 08 (Sân vườn)', 8, 'Available');
GO

-- =====================================================================
-- 4. Truy vấn kiểm tra nhanh
-- =====================================================================
SELECT * FROM Categories;
SELECT * FROM Products;
SELECT * FROM Users;
SELECT * FROM Tables;
SELECT * FROM Reservations;
SELECT * FROM Orders;
SELECT * FROM OrderDetails;
GO

SELECT id, order_date, total_amount, table_id, status
FROM Orders
ORDER BY order_date DESC;

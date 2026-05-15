CREATE DATABASE IF NOT EXISTS social_network_db;
USE social_network_db;

-- Bảng người dùng
CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Bảng bài viết
CREATE TABLE posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    content TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_deleted BOOLEAN DEFAULT FALSE, -- Cột nâng cao (Xóa mềm)
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- Bảng lượt thích
CREATE TABLE likes (
    like_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    post_id INT,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);

-- Bảng bình luận
CREATE TABLE comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    post_id INT,
    content TEXT,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);

-- Bảng bạn bè
CREATE TABLE friends (
    user_id INT,
    friend_id INT,
    status ENUM('pending', 'accepted') DEFAULT 'pending',
    PRIMARY KEY (user_id, friend_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (friend_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- Thiết lập Index
CREATE INDEX idx_posts_created_at ON posts(created_at);

-- Chức năng 1: Hiển thị Hồ sơ người dùng an toàn (không có password)
CREATE VIEW view_user_info AS
SELECT user_id, username, email, created_at
FROM users;

-- Chức năng 2 & Mở rộng: Báo cáo thống kê tương tác
CREATE VIEW view_post_statistics AS
SELECT 
    p.post_id,
    p.content,
    u.username AS author,
    COUNT(DISTINCT l.like_id) AS total_likes,
    COUNT(DISTINCT c.comment_id) AS total_comments
FROM posts p
LEFT JOIN users u ON p.user_id = u.user_id
LEFT JOIN likes l ON p.post_id = l.post_id
LEFT JOIN comments c ON p.post_id = c.post_id
WHERE p.is_deleted = FALSE
GROUP BY p.post_id;

DELIMITER //

-- Chức năng 3: Đăng ký tài khoản (Kiểm tra email)
CREATE PROCEDURE sp_add_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN
    IF EXISTS (SELECT 1 FROM users WHERE email = p_email) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        INSERT INTO users (username, password, email) VALUES (p_username, p_password, p_email);
    END IF;
END //

-- Chức năng 4: Đăng bài viết & Lấy ID vừa tạo
CREATE PROCEDURE sp_create_post(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_new_post_id INT
)
BEGIN
    INSERT INTO posts (user_id, content) VALUES (p_user_id, p_content);
    SET p_new_post_id = LAST_INSERT_ID();
END //

-- Chức năng 5: Danh sách Bạn bè phân trang
CREATE PROCEDURE sp_get_friends(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT u.user_id, u.username, u.email
    FROM friends f
    JOIN users u ON f.friend_id = u.user_id
    WHERE f.user_id = p_user_id AND f.status = 'accepted'
    LIMIT p_limit OFFSET p_offset;
END //

DELIMITER ;
-- Thêm người dùng
INSERT INTO users (username, password, email) VALUES 
('nguyenvana', 'pass123', 'a@gmail.com'),
('lethib', 'pass456', 'b@gmail.com'),
('tranvanc', 'pass789', 'c@gmail.com');

-- Thêm bài viết
INSERT INTO posts (user_id, content) VALUES 
(1, 'Chào buổi sáng mọi người!'),
(2, 'Hôm nay trời đẹp quá.'),
(3, 'Đang học SQL tại Rikkei.');

-- Thêm tương tác
INSERT INTO likes (user_id, post_id) VALUES (2, 1), (3, 1), (1, 2);
INSERT INTO comments (user_id, post_id, content) VALUES (2, 1, 'Chào anh A!'), (1, 3, 'Cố lên C ơi!');
INSERT INTO friends (user_id, friend_id, status) VALUES (1, 2, 'accepted'), (1, 3, 'accepted');
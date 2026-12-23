-- users.sql: 예매 앱이 조회하는 예시 데이터 (이름은 예시 값)
CREATE TABLE IF NOT EXISTS users (
  id   INT PRIMARY KEY,
  name VARCHAR(50) NOT NULL
);
INSERT IGNORE INTO users (id, name) VALUES
  (1, 'alice'),
  (2, 'bob'),
  (3, 'carol');

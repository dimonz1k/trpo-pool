-- База данных «Бассейн» (ТРПО, вариант 62). MySQL 8.0+, InnoDB, utf8mb4
CREATE DATABASE IF NOT EXISTS pool CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE pool;

CREATE TABLE accounts (
  id               CHAR(36)     NOT NULL DEFAULT (UUID()) PRIMARY KEY,
  email            VARCHAR(320) NOT NULL UNIQUE,
  password_hash    VARCHAR(255) NOT NULL,
  full_name        VARCHAR(200) NOT NULL,
  role             ENUM('USER','OPERATOR','ADMIN') NOT NULL,
  phone            VARCHAR(20)  NULL,
  email_confirmed  BOOLEAN      NOT NULL DEFAULT FALSE,
  is_logged_in     BOOLEAN      NOT NULL DEFAULT FALSE,
  is_blocked       BOOLEAN      NOT NULL DEFAULT FALSE,
  created_at       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT chk_accounts_email_lower CHECK (email = LOWER(email))
) ENGINE=InnoDB;

CREATE TABLE pool_zones (
  id           CHAR(36)     NOT NULL DEFAULT (UUID()) PRIMARY KEY,
  name         VARCHAR(100) NOT NULL UNIQUE,
  description  VARCHAR(300) NOT NULL,
  lanes_count  TINYINT      NOT NULL,
  CONSTRAINT chk_zones_lanes CHECK (lanes_count > 0)
) ENGINE=InnoDB;

CREATE TABLE session_statuses (
  code       VARCHAR(32)  NOT NULL PRIMARY KEY,
  title      VARCHAR(100) NOT NULL UNIQUE,
  sort_order TINYINT      NOT NULL UNIQUE,
  is_final   BOOLEAN      NOT NULL DEFAULT FALSE
) ENGINE=InnoDB;

CREATE TABLE booking_statuses (
  code       VARCHAR(32)  NOT NULL PRIMARY KEY,
  title      VARCHAR(100) NOT NULL UNIQUE,
  sort_order TINYINT      NOT NULL UNIQUE,
  is_final   BOOLEAN      NOT NULL DEFAULT FALSE
) ENGINE=InnoDB;

CREATE TABLE membership_types (
  code              VARCHAR(32)  NOT NULL PRIMARY KEY,
  title             VARCHAR(100) NOT NULL UNIQUE,
  discount_percent  TINYINT      NOT NULL,
  visits_limit      SMALLINT     NULL,
  duration_days     SMALLINT     NOT NULL,
  sort_order        TINYINT      NOT NULL UNIQUE,
  CONSTRAINT chk_mtypes_discount CHECK (discount_percent BETWEEN 0 AND 100),
  CONSTRAINT chk_mtypes_duration CHECK (duration_days > 0)
) ENGINE=InnoDB;

CREATE TABLE sessions (
  id            CHAR(36)     NOT NULL DEFAULT (UUID()) PRIMARY KEY,
  zone_id       CHAR(36)     NOT NULL,
  status_code   VARCHAR(32)  NOT NULL DEFAULT 'PLANNED',
  session_date  DATE         NOT NULL,
  start_time    TIME         NOT NULL,
  end_time      TIME         NOT NULL,
  capacity      SMALLINT     NOT NULL,
  base_price    DECIMAL(8,2) NOT NULL,
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_sessions_zone FOREIGN KEY (zone_id) REFERENCES pool_zones(id) ON DELETE RESTRICT,
  CONSTRAINT fk_sessions_status FOREIGN KEY (status_code) REFERENCES session_statuses(code),
  CONSTRAINT chk_sessions_time CHECK (end_time > start_time),
  CONSTRAINT chk_sessions_capacity CHECK (capacity > 0),
  CONSTRAINT chk_sessions_price CHECK (base_price > 0),
  UNIQUE KEY uq_sessions_zone_date_start (zone_id, session_date, start_time)
) ENGINE=InnoDB;

CREATE TABLE memberships (
  id           CHAR(36)    NOT NULL DEFAULT (UUID()) PRIMARY KEY,
  account_id   CHAR(36)    NOT NULL,
  type_code    VARCHAR(32) NOT NULL,
  start_date   DATE        NOT NULL,
  end_date     DATE        NOT NULL,
  visits_left  SMALLINT    NULL,
  created_at   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_memberships_account FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
  CONSTRAINT fk_memberships_type FOREIGN KEY (type_code) REFERENCES membership_types(code),
  CONSTRAINT chk_memberships_dates CHECK (end_date >= start_date),
  CONSTRAINT chk_memberships_visits CHECK (visits_left IS NULL OR visits_left >= 0)
) ENGINE=InnoDB;

CREATE TABLE bookings (
  id             CHAR(36)      NOT NULL DEFAULT (UUID()) PRIMARY KEY,
  account_id     CHAR(36)      NOT NULL,
  session_id     CHAR(36)      NOT NULL,
  membership_id  CHAR(36)      NULL,
  status_code    VARCHAR(32)   NOT NULL DEFAULT 'CREATED',
  with_trainer   BOOLEAN       NOT NULL DEFAULT FALSE,
  price          DECIMAL(8,2)  NOT NULL,
  created_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_bookings_account FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
  CONSTRAINT fk_bookings_session FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE RESTRICT,
  CONSTRAINT fk_bookings_membership FOREIGN KEY (membership_id) REFERENCES memberships(id) ON DELETE RESTRICT,
  CONSTRAINT fk_bookings_status FOREIGN KEY (status_code) REFERENCES booking_statuses(code),
  CONSTRAINT chk_bookings_price CHECK (price >= 0)
) ENGINE=InnoDB;

-- Учебные данные «Бассейн» (ТРПО, вариант 62)
USE pool;

INSERT INTO pool_zones (id, name, description, lanes_count) VALUES
  ('22222222-2222-4222-8222-222222222201', 'Большая чаша',
   '25 м, 6 дорожек, глубина 1,8 м', 6),
  ('22222222-2222-4222-8222-222222222202', 'Малая чаша', '12 м, для обучения плаванию',
   4),
  ('22222222-2222-4222-8222-222222222203', 'Детская чаша',
   'Глубина 0,6 м, занятия с родителями', 3),
  ('22222222-2222-4222-8222-222222222204', 'Зона аквааэробики',
   'Групповые занятия в воде', 2);

INSERT INTO session_statuses (code, title, sort_order, is_final) VALUES
  ('PLANNED', 'запланирован', 1, 0),
  ('OPEN', 'открыта запись', 2, 0),
  ('FINISHED', 'завершён', 3, 1),
  ('CANCELLED', 'отменён', 4, 1);

INSERT INTO booking_statuses (code, title, sort_order, is_final) VALUES
  ('CREATED', 'создана', 1, 0),
  ('CONFIRMED', 'подтверждена', 2, 0),
  ('VISITED', 'посещена', 3, 1),
  ('CANCELLED', 'отменена', 4, 1);

INSERT INTO membership_types (code, title, discount_percent, visits_limit, duration_days, sort_order) VALUES
  ('START', 'Старт', 10, 8, 30, 1),
  ('STANDARD', 'Стандарт', 15, 12, 60, 2),
  ('FAMILY', 'Семейный', 20, 16, 45, 3),
  ('PREMIUM', 'Премиум', 30, NULL, 30, 4);

INSERT INTO accounts (id, email, password_hash, full_name, role, phone, email_confirmed, is_logged_in, is_blocked, created_at) VALUES
  ('11111111-1111-4111-8111-111111111101', 'admin@pool.example',
   '$2b$10$gpXomGGEGTyglnP7cu4hCuULP0ct31W359LnEA/ss4Z3.KPgDqRYy',
   'Сидоров Андрей Викторович', 'ADMIN', NULL, 1, 0, 0, '2026-11-01 09:00:00'),
  ('11111111-1111-4111-8111-111111111102', 'operator@pool.example',
   '$2b$10$G1gghe7Ryy5v2m06X8Q6z.G0VMngy1.T35KdThJzyfyDO4PzH3aB.',
   'Кузнецова Ольга Петровна', 'OPERATOR', NULL, 1, 0, 0, '2026-11-01 09:10:00'),
  ('11111111-1111-4111-8111-111111111103', 'operator2@pool.example',
   '$2b$10$G1gghe7Ryy5v2m06X8Q6z.G0VMngy1.T35KdThJzyfyDO4PzH3aB.',
   'Лебедев Максим Игоревич', 'OPERATOR', NULL, 1, 0, 1, '2026-11-02 10:00:00'),
  ('11111111-1111-4111-8111-111111111104', 'ivanov@pool.example',
   '$2b$10$jI9/.Kq.VvhHnBubAaSsGuyqhxJBXK/vlnxkANtO6qD1dA8TNtc3e',
   'Иванов Иван Иванович', 'USER', '+375291234567', 1, 0, 0, '2026-11-05 18:20:00'),
  ('11111111-1111-4111-8111-111111111105', 'petrova@pool.example',
   '$2b$10$jI9/.Kq.VvhHnBubAaSsGuyqhxJBXK/vlnxkANtO6qD1dA8TNtc3e',
   'Петрова Анна Сергеевна', 'USER', '+375447654321', 1, 0, 0, '2026-11-07 12:45:00'),
  ('11111111-1111-4111-8111-111111111106', 'new.user@pool.example',
   '$2b$10$jI9/.Kq.VvhHnBubAaSsGuyqhxJBXK/vlnxkANtO6qD1dA8TNtc3e',
   'Новиков Павел Андреевич', 'USER', NULL, 0, 0, 0, '2026-12-10 20:00:00');

INSERT INTO sessions (id, zone_id, status_code, session_date, start_time, end_time, capacity, base_price, created_at) VALUES
  ('33333333-3333-4333-8333-333333333301', '22222222-2222-4222-8222-222222222201',
   'OPEN', '2026-12-20', '10:00:00', '11:00:00', 12, 12, '2026-12-01 10:00:00'),
  ('33333333-3333-4333-8333-333333333302', '22222222-2222-4222-8222-222222222201',
   'OPEN', '2026-12-20', '18:00:00', '19:30:00', 12, 15, '2026-12-01 10:05:00'),
  ('33333333-3333-4333-8333-333333333303', '22222222-2222-4222-8222-222222222203',
   'OPEN', '2026-12-21', '11:00:00', '11:45:00', 8, 10, '2026-12-01 10:10:00'),
  ('33333333-3333-4333-8333-333333333304', '22222222-2222-4222-8222-222222222204',
   'PLANNED', '2026-12-22', '19:00:00', '20:00:00', 10, 14, '2026-12-02 11:00:00'),
  ('33333333-3333-4333-8333-333333333305', '22222222-2222-4222-8222-222222222202',
   'FINISHED', '2026-12-10', '09:00:00', '10:00:00', 6, 11, '2026-12-01 10:15:00');

INSERT INTO memberships (id, account_id, type_code, start_date, end_date, visits_left, created_at) VALUES
  ('44444444-4444-4444-8444-444444444401', '11111111-1111-4111-8111-111111111104',
   'STANDARD', '2026-12-01', '2027-01-30', 11, '2026-12-01 12:00:00'),
  ('44444444-4444-4444-8444-444444444402', '11111111-1111-4111-8111-111111111105',
   'PREMIUM', '2026-12-05', '2027-01-04', NULL, '2026-12-05 13:00:00'),
  ('44444444-4444-4444-8444-444444444403', '11111111-1111-4111-8111-111111111104',
   'START', '2026-10-01', '2026-10-31', 0, '2026-10-01 10:00:00'),
  ('44444444-4444-4444-8444-444444444404', '11111111-1111-4111-8111-111111111105',
   'FAMILY', '2026-12-10', '2027-01-24', 15, '2026-12-10 17:30:00'),
  ('44444444-4444-4444-8444-444444444405', '11111111-1111-4111-8111-111111111106',
   'START', '2026-12-11', '2027-01-10', 8, '2026-12-11 09:00:00');

INSERT INTO bookings (id, account_id, session_id, membership_id, status_code, with_trainer, price, created_at) VALUES
  ('55555555-5555-4555-8555-555555555501', '11111111-1111-4111-8111-111111111104',
   '33333333-3333-4333-8333-333333333301', '44444444-4444-4444-8444-444444444401',
   'CONFIRMED', 1, 35, '2026-12-15 10:00:00'),
  ('55555555-5555-4555-8555-555555555502', '11111111-1111-4111-8111-111111111105',
   '33333333-3333-4333-8333-333333333301', '44444444-4444-4444-8444-444444444402',
   'CREATED', 0, 8, '2026-12-15 11:00:00'),
  ('55555555-5555-4555-8555-555555555503', '11111111-1111-4111-8111-111111111104',
   '33333333-3333-4333-8333-333333333302', NULL, 'CREATED', 0, 15,
   '2026-12-16 09:00:00'),
  ('55555555-5555-4555-8555-555555555504', '11111111-1111-4111-8111-111111111105',
   '33333333-3333-4333-8333-333333333305', '44444444-4444-4444-8444-444444444404',
   'VISITED', 0, 9, '2026-12-08 12:00:00'),
  ('55555555-5555-4555-8555-555555555505', '11111111-1111-4111-8111-111111111104',
   '33333333-3333-4333-8333-333333333303', NULL, 'CANCELLED', 1, 35,
   '2026-12-14 15:00:00');

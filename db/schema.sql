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

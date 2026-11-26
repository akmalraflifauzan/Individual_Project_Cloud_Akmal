-- Schema for the Equipment Loan API (Amazon RDS for MySQL 8.x)
-- Run once from the EC2 instance:
--   mysql -h <RDS_ENDPOINT> -u admin -p < db/schema.sql

CREATE DATABASE IF NOT EXISTS equipment_loans;
USE equipment_loans;

CREATE TABLE IF NOT EXISTS loans (
  loan_id        CHAR(36)      NOT NULL,
  equipment_name VARCHAR(150)  NOT NULL,
  borrower_name  VARCHAR(100)  NOT NULL,
  borrower_id    VARCHAR(50)   NOT NULL,
  loan_date      DATE          NOT NULL,
  due_date       DATE          NOT NULL,
  return_date    DATE          NULL,
  status         ENUM('BORROWED', 'RETURNED', 'OVERDUE') NOT NULL DEFAULT 'BORROWED',
  notes          VARCHAR(500)  NULL,
  created_at     TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (loan_id),
  INDEX idx_status (status)
);

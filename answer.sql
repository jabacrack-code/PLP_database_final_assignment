-- clinic_system.sql
-- Create database
DROP DATABASE IF EXISTS clinic_system;
CREATE DATABASE clinic_system CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE clinic_system;

-- Table: users (for system login / roles)
CREATE TABLE users (
  user_id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(100) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role ENUM('admin','reception','doctor','nurse') NOT NULL DEFAULT 'reception',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Table: specialties (for many-to-many with doctors)
CREATE TABLE specialties (
  specialty_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE
);

-- Table: doctors
CREATE TABLE doctors (
  doctor_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NULL UNIQUE, -- optional one-to-one relationship with users (a doctor can be a system user)
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  phone VARCHAR(20),
  email VARCHAR(150) UNIQUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_doctor_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE SET NULL
);

-- Many-to-many: doctors <-> specialties
CREATE TABLE doctor_specialties (
  doctor_id INT NOT NULL,
  specialty_id INT NOT NULL,
  PRIMARY KEY (doctor_id, specialty_id),
  CONSTRAINT fk_ds_doctor FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id) ON DELETE CASCADE,
  CONSTRAINT fk_ds_specialty FOREIGN KEY (specialty_id) REFERENCES specialties(specialty_id) ON DELETE CASCADE
);

-- Table: patients
CREATE TABLE patients (
  patient_id INT AUTO_INCREMENT PRIMARY KEY,
  national_id VARCHAR(50) UNIQUE,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  date_of_birth DATE,
  phone VARCHAR(20),
  email VARCHAR(150),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- One-to-one example: patient_insurance (one patient -> one insurance record)
CREATE TABLE patient_insurance (
  patient_id INT PRIMARY KEY,
  provider VARCHAR(150) NOT NULL,
  policy_number VARCHAR(100) NOT NULL UNIQUE,
  valid_until DATE,
  CONSTRAINT fk_insurance_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE
);

-- Table: rooms (clinic rooms)
CREATE TABLE rooms (
  room_id INT AUTO_INCREMENT PRIMARY KEY,
  room_number VARCHAR(20) NOT NULL UNIQUE,
  floor INT DEFAULT 0,
  notes TEXT
);

-- Table: appointments
CREATE TABLE appointments (
  appointment_id INT AUTO_INCREMENT PRIMARY KEY,
  patient_id INT NOT NULL,
  doctor_id INT NOT NULL,
  room_id INT NULL,
  appointment_start DATETIME NOT NULL,
  appointment_end DATETIME NOT NULL,
  status ENUM('scheduled','checked_in','completed','cancelled','no_show') NOT NULL DEFAULT 'scheduled',
  reason TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_appt_patient FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE,
  CONSTRAINT fk_appt_doctor FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id) ON DELETE CASCADE,
  CONSTRAINT fk_appt_room FOREIGN KEY (room_id) REFERENCES rooms(room_id) ON DELETE SET NULL,
  CONSTRAINT chk_valid_time CHECK (appointment_end > appointment_start)
);

-- Table: prescriptions (one-to-many: appointment -> prescriptions)
CREATE TABLE prescriptions (
  prescription_id INT AUTO_INCREMENT PRIMARY KEY,
  appointment_id INT NOT NULL,
  prescribed_by INT NOT NULL, -- doctor_id
  medication VARCHAR(255) NOT NULL,
  dosage VARCHAR(255),
  instructions TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_presc_appt FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE,
  CONSTRAINT fk_presc_doctor FOREIGN KEY (prescribed_by) REFERENCES doctors(doctor_id) ON DELETE SET NULL
);

-- Table: payments (optional)
CREATE TABLE payments (
  payment_id INT AUTO_INCREMENT PRIMARY KEY,
  appointment_id INT NOT NULL UNIQUE, -- one payment per appointment (simplified)
  amount DECIMAL(10,2) NOT NULL,
  paid_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  method ENUM('cash','card','insurance','mobile_money','other') DEFAULT 'cash',
  CONSTRAINT fk_pay_appt FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE
);

-- Indexes to speed up lookups
CREATE INDEX idx_appointments_doctor_start ON appointments (doctor_id, appointment_start);
CREATE INDEX idx_appointments_patient_start ON appointments (patient_id, appointment_start);

-- Seed some initial data (optional)
INSERT INTO specialties (name) VALUES ('General Practice'), ('Pediatrics'), ('Dermatology'), ('Psychiatry');

INSERT INTO users (username, password_hash, role) VALUES
('admin', 'REPLACE_WITH_HASH', 'admin'),
('reception1', 'REPLACE_WITH_HASH', 'reception');

INSERT INTO doctors (user_id, first_name, last_name, phone, email) VALUES
(NULL, 'Alice', 'Mwangi', '0711000001', 'alice.mwangi@example.com'),
(NULL, 'John', 'Kimani', '0711000002', 'john.kimani@example.com');

INSERT INTO doctor_specialties (doctor_id, specialty_id) VALUES (1,1), (2,1), (2,4);

INSERT INTO rooms (room_number, floor) VALUES ('101',1), ('102',1);

INSERT INTO patients (national_id, first_name, last_name, date_of_birth, phone, email) VALUES
('12345678', 'Kelvin', 'Maina', '1997-05-08', '0711000003', 'kelvin@example.com'),
('98765432', 'Jane', 'Doe', '1988-02-14', '0711000004', 'jane@example.com');

INSERT INTO patient_insurance (patient_id, provider, policy_number, valid_until) VALUES
(1, 'Acme Health', 'ACM-1000', '2026-12-31');

-- Sample appointment
INSERT INTO appointments (patient_id, doctor_id, room_id, appointment_start, appointment_end, status, reason)
VALUES (1, 1, 1, '2025-10-01 09:00:00', '2025-10-01 09:30:00', 'scheduled', 'Follow up');
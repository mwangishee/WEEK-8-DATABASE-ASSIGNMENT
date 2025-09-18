-- Clinic Booking System schema (MySQL / InnoDB)

-- 1) Create database
CREATE DATABASE clinic_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE clinic_db;

-- 2) Core tables

-- Patients
CREATE TABLE patients (
    patient_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    date_of_birth DATE NOT NULL,
    gender ENUM('Male','Female','Other') DEFAULT 'Other',
    email VARCHAR(255),
    phone VARCHAR(30),
    national_id VARCHAR(50) UNIQUE,          -- national ID 
    address TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (patient_id)
) ENGINE=InnoDB;

-- Doctors
CREATE TABLE doctors (
    doctor_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    license_number VARCHAR(100) NOT NULL UNIQUE,
    email VARCHAR(255),
    phone VARCHAR(30),
    bio TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (doctor_id)
) ENGINE=InnoDB;

-- Specialties 
CREATE TABLE specialties (
    specialty_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    PRIMARY KEY (specialty_id)
) ENGINE=InnoDB;

-- Many-to-many: doctors <-> specialties
CREATE TABLE doctor_specialties (
    doctor_id INT UNSIGNED NOT NULL,
    specialty_id INT UNSIGNED NOT NULL,
    assigned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (doctor_id, specialty_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (specialty_id) REFERENCES specialties(specialty_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Rooms (for in-clinic appointments)
CREATE TABLE rooms (
    room_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    room_number VARCHAR(20) NOT NULL UNIQUE,
    floor VARCHAR(20),
    notes TEXT,
    PRIMARY KEY (room_id)
) ENGINE=InnoDB;

-- Medications
CREATE TABLE medications (
    medication_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(200) NOT NULL,
    code VARCHAR(100) NOT NULL UNIQUE,
    manufacturer VARCHAR(200),
    PRIMARY KEY (medication_id)
) ENGINE=InnoDB;

-- Treatments (services)
CREATE TABLE treatments (
    treatment_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(200) NOT NULL,
    code VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    standard_fee DECIMAL(10,2) DEFAULT 0.00,
    PRIMARY KEY (treatment_id)
) ENGINE=InnoDB;

-- Appointments
CREATE TABLE appointments (
    appointment_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    patient_id INT UNSIGNED NOT NULL,
    doctor_id INT UNSIGNED NOT NULL,
    appointment_date DATE NOT NULL,
    appointment_start TIME NOT NULL,
    appointment_end TIME,
    mode ENUM('In-Person','Telehealth','Home Visit') DEFAULT 'In-Person',
    room_id INT UNSIGNED,
    status ENUM('Booked','Confirmed','Completed','Cancelled','No-Show') DEFAULT 'Booked',
    reason TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (appointment_id),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (room_id) REFERENCES rooms(room_id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Many-to-many: appointments <-> treatments 
CREATE TABLE appointment_treatments (
    appointment_id INT UNSIGNED NOT NULL,
    treatment_id INT UNSIGNED NOT NULL,
    quantity INT UNSIGNED NOT NULL DEFAULT 1,
    fee_each DECIMAL(10,2) NOT NULL,  -- capture fee at time of appointment
    PRIMARY KEY (appointment_id, treatment_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (treatment_id) REFERENCES treatments(treatment_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Prescriptions (issued per appointment)
CREATE TABLE prescriptions (
    prescription_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    appointment_id INT UNSIGNED NOT NULL,
    medication_id INT UNSIGNED NOT NULL,
    dosage VARCHAR(100) NOT NULL,
    frequency VARCHAR(100),
    duration VARCHAR(100),
    notes TEXT,
    issued_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (prescription_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (medication_id) REFERENCES medications(medication_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Billing / Payments (one appointment can have multiple payment transactions)
CREATE TABLE payments (
    payment_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    appointment_id INT UNSIGNED NOT NULL,
    paid_amount DECIMAL(12,2) NOT NULL,
    payment_method ENUM('Cash','Card','Mobile Money','Insurance') NOT NULL,
    payment_reference VARCHAR(255),
    paid_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (payment_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Insurance providers (optional)
CREATE TABLE insurance_providers (
    provider_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(200) NOT NULL,
    policy_prefix VARCHAR(50),
    contact_info TEXT,
    PRIMARY KEY (provider_id)
) ENGINE=InnoDB;

-- Patient insurance linking (one patient can have many policies)
CREATE TABLE patient_insurances (
    patient_insurance_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    patient_id INT UNSIGNED NOT NULL,
    provider_id INT UNSIGNED NOT NULL,
    policy_number VARCHAR(200) NOT NULL,
    start_date DATE,
    end_date DATE,
    PRIMARY KEY (patient_insurance_id),
    UNIQUE (provider_id, policy_number),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (provider_id) REFERENCES insurance_providers(provider_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Appointment notes (free-text clinical notes)
CREATE TABLE appointment_notes (
    note_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    appointment_id INT UNSIGNED NOT NULL,
    author_doctor_id INT UNSIGNED,
    note_text TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (note_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (author_doctor_id) REFERENCES doctors(doctor_id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Audit table example: track changes for appointments 
CREATE TABLE appointment_audit (
    audit_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    appointment_id INT UNSIGNED,
    changed_by VARCHAR(200),
    old_status ENUM('Booked','Confirmed','Completed','Cancelled','No-Show'),
    new_status ENUM('Booked','Confirmed','Completed','Cancelled','No-Show'),
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (audit_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 3) Useful indexes (non-unique) to speed common lookups
CREATE INDEX idx_appointments_patient_date ON appointments (patient_id, appointment_date);
CREATE INDEX idx_appointments_doctor_date ON appointments (doctor_id, appointment_date);
CREATE INDEX idx_payments_appointment ON payments (appointment_id);
CREATE INDEX idx_prescriptions_appointment ON prescriptions (appointment_id);

-- 4) Example stored procedure (optional): quick check for overlapping appointments for a doctor
--  simple check and assumes same-day non-overlapping time ranges
DROP PROCEDURE IF EXISTS check_doctor_conflict;
DELIMITER $$
CREATE PROCEDURE check_doctor_conflict (
    IN p_doctor_id INT,
    IN p_date DATE,
    IN p_start TIME,
    IN p_end TIME
)
BEGIN
    SELECT appointment_id, appointment_start, appointment_end, status
    FROM appointments
    WHERE doctor_id = p_doctor_id
      AND appointment_date = p_date
      AND status IN ('Booked','Confirmed')
      AND (
            (appointment_start < p_end AND (appointment_end IS NULL OR appointment_end > p_start))
          );
END$$
DELIMITER ;

-- End of schema

CREATE TABLE IF NOT EXISTS rsg_characters (
        citizenid VARCHAR(12) NOT NULL PRIMARY KEY,
        license VARCHAR(60) NOT NULL,
        slot TINYINT NOT NULL,
        data LONGTEXT NOT NULL,
        updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        UNIQUE KEY license_slot (license, slot)
    );

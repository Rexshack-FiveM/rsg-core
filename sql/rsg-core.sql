CREATE TABLE IF NOT EXISTS rsg_characters (
        citizenid VARCHAR(12) NOT NULL PRIMARY KEY,
        license VARCHAR(60) NOT NULL,
        slot TINYINT NOT NULL,
        data LONGTEXT NOT NULL,
        updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        UNIQUE KEY license_slot (license, slot)
    );
CREATE TABLE IF NOT EXISTS rsg_core_settings (
        name VARCHAR(40) NOT NULL PRIMARY KEY,
        value TEXT NOT NULL
    );
CREATE TABLE IF NOT EXISTS rsg_start_money (
        license VARCHAR(60) NOT NULL,
        slot TINYINT NOT NULL,
        given TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        PRIMARY KEY (license, slot)
    );

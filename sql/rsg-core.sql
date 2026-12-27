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
CREATE TABLE IF NOT EXISTS rsg_deaths (
        id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
        created INT UNSIGNED NOT NULL,
        citizenid VARCHAR(12) NOT NULL,
        name VARCHAR(100) NOT NULL,
        charname VARCHAR(100) NOT NULL,
        cause VARCHAR(12) NOT NULL,
        weapon VARCHAR(60) NOT NULL DEFAULT '',
        killer VARCHAR(8) NOT NULL DEFAULT '',
        killer_cid VARCHAR(12) NOT NULL DEFAULT '',
        killer_name VARCHAR(100) NOT NULL DEFAULT '',
        killer_char VARCHAR(100) NOT NULL DEFAULT '',
        confirmed TINYINT NOT NULL DEFAULT 1,
        distance INT NOT NULL DEFAULT -1,
        x FLOAT NOT NULL,
        y FLOAT NOT NULL,
        z FLOAT NOT NULL,
        bucket INT NOT NULL DEFAULT 0,
        KEY created (created),
        KEY citizenid (citizenid)
    );

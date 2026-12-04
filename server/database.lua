DatabaseReady = false

MySQL.ready(function()
    if Config.AutoCreateTables then
        MySQL.query.await([[
            CREATE TABLE IF NOT EXISTS rsg_characters (
                citizenid VARCHAR(12) NOT NULL,
                license VARCHAR(60) NOT NULL,
                slot TINYINT NOT NULL,
                charinfo LONGTEXT NOT NULL,
                money TEXT NOT NULL,
                job TEXT NOT NULL,
                metadata TEXT NOT NULL,
                position TEXT NULL,
                skin LONGTEXT NULL,
                inventory LONGTEXT NULL,
                last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                PRIMARY KEY (citizenid),
                UNIQUE KEY license_slot (license, slot)
            )
        ]])
    end
    DatabaseReady = true
end)

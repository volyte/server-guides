-- Run on BOTH servers. Read-only: it changes nothing.
SELECT SERVERPROPERTY('ProductMajorVersion') AS major_version,
       SERVERPROPERTY('ProductVersion')      AS full_version,
       SERVERPROPERTY('Edition')             AS edition;

-- Run on the OLD server: size of each database, in MB
SELECT DB_NAME(database_id) AS database_name,
       SUM(CASE WHEN type = 0 THEN size END) / 128 AS data_mb,
       SUM(CASE WHEN type = 1 THEN size END) / 128 AS log_mb
FROM sys.master_files
WHERE database_id > 4
GROUP BY database_id;

-- Run on the OLD server: features that not every edition supports
USE [AppDb];
SELECT feature_name FROM sys.dm_db_persisted_sku_features;

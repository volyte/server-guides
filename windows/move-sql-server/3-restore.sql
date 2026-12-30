-- Run on the NEW server.
-- a) Where does this server keep its files?
SELECT SERVERPROPERTY('InstanceDefaultDataPath') AS data_path,
       SERVERPROPERTY('InstanceDefaultLogPath')  AS log_path;

-- b) What are the files inside the backup called? (LogicalName column)
RESTORE FILELISTONLY FROM DISK = N'C:\SQLMove\AppDb.bak';

-- c) Restore. Use the LogicalName values from b) and the paths from a).
RESTORE DATABASE [AppDb]
FROM DISK = N'C:\SQLMove\AppDb.bak'
WITH MOVE N'AppDb'     TO N'C:\Program Files\Microsoft SQL Server\MSSQL17.SQLEXPRESS\MSSQL\DATA\AppDb.mdf',
     MOVE N'AppDb_log' TO N'C:\Program Files\Microsoft SQL Server\MSSQL17.SQLEXPRESS\MSSQL\DATA\AppDb_log.ldf',
     CHECKSUM, STATS = 10;

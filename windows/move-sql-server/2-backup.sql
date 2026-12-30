-- Run on the OLD server, after the app has been stopped.
BACKUP DATABASE [AppDb]
TO DISK = N'C:\SQLMove\AppDb.bak'
WITH COPY_ONLY, CHECKSUM, INIT, STATS = 10;

RESTORE VERIFYONLY
FROM DISK = N'C:\SQLMove\AppDb.bak'
WITH CHECKSUM;

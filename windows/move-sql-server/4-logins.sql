-- Run on the NEW server.
-- a) Database users that have no login on this server
USE [AppDb];
SELECT dp.name AS user_name, dp.type_desc
FROM sys.database_principals AS dp
LEFT JOIN sys.server_principals AS sp ON dp.sid = sp.sid
WHERE sp.sid IS NULL
  AND dp.authentication_type_desc = 'INSTANCE';

-- b) Create the login, then connect the existing user to it
CREATE LOGIN [appuser] WITH PASSWORD = 'Use-a-long-unique-password-here';
ALTER USER [appuser] WITH LOGIN = [appuser];

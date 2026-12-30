# Move a SQL Server database to a new Windows server

Five short SQL scripts for moving a database with a normal backup and restore, including the step most moves miss: the logins. Full guide with every step explained: **[How to Move a SQL Server Database to a New Windows VPS](https://volyte.com/blog/move-sql-server-database-windows-vps)**

The commands were checked against Microsoft's documentation on 29 December 2026, but this exact move was not run for the guide. **Do a practice run before the real move.**

## What's here

| File | Run it on | What it does |
|---|---|---|
| `1-check.sql` | Both servers | Read-only. Version, database sizes, and features that not every edition supports |
| `2-backup.sql` | Old server | Copy-only backup with checksums, then verifies the file |
| `3-restore.sql` | New server | Shows the paths and file names, then restores with `MOVE` |
| `4-logins.sql` | New server | Lists database users without a login, creates the login and connects the user to it |
| `5-verify.sql` | New server, row counts on both | `DBCC CHECKDB` and the row count of every table |

## Before you run them

- **Run one query at a time** in SQL Server Management Studio, not the whole file. The comments say which server each query is for.
- **Change the names:** `AppDb` and `appuser` are examples.
- **`3-restore.sql`:** first run queries a) and b), then put your own paths and logical file names into query c). If b) lists more than two files, add one `MOVE` line for each.
- **`4-logins.sql`:** the password is a placeholder. Use your own long, unique one, and don't save the file with it inside.
- **Version:** the new SQL Server must be the same version or newer. A backup can't be restored on an older one.
- **Size:** SQL Server 2025 Express allows 50 GB per database; 2022 and older Express versions allow 10 GB.
- Take a snapshot of the new server.

On both servers, make a folder that SQL Server can use (PowerShell as Administrator):

```powershell
New-Item -ItemType Directory C:\SQLMove -Force
icacls 'C:\SQLMove' /grant 'NT Service\MSSQL$SQLEXPRESS:(OI)(CI)M'
```

For a default instance (not Express), the service account is `NT Service\MSSQLSERVER`.

## The order

1. `1-check.sql` on both servers, and compare.
2. **Practice run**, a few days early: steps 4, 5, 6 and 7 without stopping the app or locking the old database. Delete the test copy on the new server afterwards.
3. On the day: stop the app and everything else that writes to the database.
4. `2-backup.sql` on the old server. In the real move, then lock the old database: `ALTER DATABASE [AppDb] SET READ_ONLY WITH ROLLBACK IMMEDIATE;` Do this **after** the backup, or the restored copy will be read-only too.
5. Copy `AppDb.bak` straight to the new server over an encrypted connection (the guide uses `scp`), and compare `Get-FileHash` on both sides.
6. `3-restore.sql`, then `4-logins.sql` on the new server.
7. `5-verify.sql`: no errors, and the same row counts on both servers.
8. Change the app's connection string, start it, and test it, including saving something new.

**`dbo` still on the list from `4-logins.sql`?** That's the database owner, not an app user. It can stay there when the old owner's login doesn't exist on the new server. To tidy it up: `ALTER AUTHORIZATION ON DATABASE::[AppDb] TO [sa];`

## Checklist

- [ ] Same or newer SQL Server version, and the database fits
- [ ] Practice run done, users told about the pause
- [ ] App stopped, backup verified, old database read-only
- [ ] File hash is the same on both servers
- [ ] The app's user is no longer listed as a user without a login
- [ ] `DBCC CHECKDB` clean, row counts match
- [ ] App tested on the new server
- [ ] Daily backup set up on the new server, then the `.bak` files from the move deleted
- [ ] Old server kept for a few days

## Going back

Stop the app, run `ALTER DATABASE [AppDb] SET READ_WRITE;` on the old server, and put the old connection string back. Anything saved on the new server since the move isn't in the old database, so decide early.

## Errors

| Message | Fix |
|---|---|
| "The database was backed up on a server running version …" | The new SQL Server is older. Install the same or a newer version |
| "Operating system error 5 (Access is denied)" | SQL Server can't use the folder. Run the `icacls` line above |
| "Directory lookup for the file … failed" | The old path doesn't exist here. Use `MOVE` with the paths from query a) |
| "… would exceed your licensed limit" | The database is bigger than your Express version allows |
| "Login failed for user 'appuser'" | The login is missing, the password is wrong, or the server allows only Windows authentication |
| "Cannot open database … requested by the login" | The login isn't connected to the database user. Run the `ALTER USER` line in `4-logins.sql` |
| "Failed to update database … because the database is read-only" | The app still uses the old server, or the backup was taken after the lock. Check the connection string first |

SQL Server Agent jobs, linked servers and server settings aren't in a database backup either. Write them down on the old server and recreate them.

Need a server? A [Volyte Windows VPS](https://volyte.com/windows-vps) includes the Windows licence, with NVMe storage in Mumbai, Europe or the US. For SQL Server, use the free Express edition or your own licence.

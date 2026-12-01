-- =====================================================================
-- File    : 00_create_database.sql
-- Project : Student Learning Portal System (DCOMP 114 + PROG211)
-- Purpose : Create the database
-- Run on  : PostgreSQL 18, while connected to the default "postgres" database
-- Run order: 00 -> 01 -> 02
-- =====================================================================

-- CREATE DATABASE cannot run inside a transaction block, so it has its own file.
-- If you need to start again from nothing, run this line first:
-- DROP DATABASE IF EXISTS learning_portal_db;

CREATE DATABASE learning_portal_db;

-- After this, open (connect to) learning_portal_db and run 01_create_tables.sql.
-- In pgAdmin: right-click Databases > Refresh, click learning_portal_db, open Query Tool.
-- In psql:    \c learning_portal_db

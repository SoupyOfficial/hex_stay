-- Enable required extensions and partman schema
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE EXTENSION IF NOT EXISTS citext;
CREATE SCHEMA IF NOT EXISTS partman;
CREATE EXTENSION IF NOT EXISTS pg_partman WITH SCHEMA partman;

-- Configure background worker (requires restart to take effect)
ALTER SYSTEM SET shared_preload_libraries = 'pg_partman_bgw';
SELECT pg_reload_conf();

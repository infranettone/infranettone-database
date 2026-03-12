\set ON_ERROR_STOP on
\if :{?target_db}
\else
\set target_db infranettone
\endif
\if :{?target_schema}
\else
\set target_schema infranettone
\endif
\if :{?target_owner}
\else
\set target_owner ''
\endif

-- Optional bootstrap for role/database. Safe to re-run.
SELECT format(
  'CREATE DATABASE %I OWNER %I',
  :'target_db',
  CASE
    WHEN :'target_owner' <> '' AND EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :'target_owner') THEN :'target_owner'
    ELSE current_user
  END
)
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = :'target_db')
\gexec

\connect :target_db

SELECT format(
  'CREATE SCHEMA IF NOT EXISTS %I AUTHORIZATION %I',
  :'target_schema',
  CASE
    WHEN :'target_owner' <> '' AND EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :'target_owner') THEN :'target_owner'
    ELSE current_user
  END
)
\gexec

SET search_path TO :"target_schema", public;

CREATE TABLE IF NOT EXISTS app_names (
  app_name_id varchar NOT NULL
);

CREATE TABLE IF NOT EXISTS aws_accounts (
  aws_account_id varchar(12) NOT NULL,
  aws_account_name varchar,
  aws_account_alias varchar
);

CREATE TABLE IF NOT EXISTS clients (
  client_id varchar(255) NOT NULL,
  client_name varchar
);

CREATE TABLE IF NOT EXISTS cnames (
  cname_id varchar NOT NULL
);

CREATE TABLE IF NOT EXISTS databases (
  database_id varchar NOT NULL
);

CREATE TABLE IF NOT EXISTS domain_names (
  domain_name_id varchar NOT NULL
);

CREATE TABLE IF NOT EXISTS projects (
  project_id varchar(255) NOT NULL
);

CREATE TABLE IF NOT EXISTS youtube_video_urls (
  youtube_video_url_id varchar NOT NULL,
  seen bool DEFAULT false
);

CREATE TABLE IF NOT EXISTS domain_names_cnames (
  domain_name_id varchar NOT NULL,
  cname_id varchar NOT NULL
);

CREATE TABLE IF NOT EXISTS projects_clients (
  project_id varchar(255) NOT NULL,
  client_id varchar(255) NOT NULL
);

-- Column hardening for legacy tables.
ALTER TABLE app_names ADD COLUMN IF NOT EXISTS app_name_id varchar;
ALTER TABLE databases ADD COLUMN IF NOT EXISTS database_id varchar;
ALTER TABLE youtube_video_urls ADD COLUMN IF NOT EXISTS youtube_video_url_id varchar;
ALTER TABLE youtube_video_urls ADD COLUMN IF NOT EXISTS seen bool;
ALTER TABLE aws_accounts ADD COLUMN IF NOT EXISTS aws_account_id varchar(12);
ALTER TABLE aws_accounts ADD COLUMN IF NOT EXISTS aws_account_name varchar;
ALTER TABLE aws_accounts ADD COLUMN IF NOT EXISTS aws_account_alias varchar;

-- Data repair to allow non-destructive constraint creation.
UPDATE app_names
SET app_name_id = 'AUTO_APP_' || substr(md5(random()::text || clock_timestamp()::text), 1, 20)
WHERE app_name_id IS NULL OR btrim(app_name_id) = '';

WITH duplicated AS (
  SELECT ctid, app_name_id, row_number() OVER (PARTITION BY app_name_id ORDER BY ctid) AS rn
  FROM app_names
)
UPDATE app_names t
SET app_name_id = t.app_name_id || '__' || d.rn
FROM duplicated d
WHERE t.ctid = d.ctid AND d.rn > 1;

UPDATE databases
SET database_id = 'AUTO_DB_' || substr(md5(random()::text || clock_timestamp()::text), 1, 21)
WHERE database_id IS NULL OR btrim(database_id) = '';

WITH duplicated AS (
  SELECT ctid, database_id, row_number() OVER (PARTITION BY database_id ORDER BY ctid) AS rn
  FROM databases
)
UPDATE databases t
SET database_id = t.database_id || '__' || d.rn
FROM duplicated d
WHERE t.ctid = d.ctid AND d.rn > 1;

UPDATE youtube_video_urls
SET youtube_video_url_id = 'AUTO_VIDEO_' || substr(md5(random()::text || clock_timestamp()::text), 1, 18)
WHERE youtube_video_url_id IS NULL OR btrim(youtube_video_url_id) = '';

WITH duplicated AS (
  SELECT ctid, youtube_video_url_id, row_number() OVER (PARTITION BY youtube_video_url_id ORDER BY ctid) AS rn
  FROM youtube_video_urls
)
UPDATE youtube_video_urls t
SET youtube_video_url_id = t.youtube_video_url_id || '__' || d.rn
FROM duplicated d
WHERE t.ctid = d.ctid AND d.rn > 1;

UPDATE youtube_video_urls
SET seen = false
WHERE seen IS NULL;

UPDATE aws_accounts
SET aws_account_id = lpad(substr(md5(random()::text || clock_timestamp()::text), 1, 12), 12, '0')
WHERE aws_account_id IS NULL OR btrim(aws_account_id) = '';

WITH duplicated AS (
  SELECT ctid, aws_account_id, row_number() OVER (PARTITION BY aws_account_id ORDER BY ctid) AS rn
  FROM aws_accounts
)
UPDATE aws_accounts t
SET aws_account_id = lpad(substr(md5(random()::text || clock_timestamp()::text), 1, 12), 12, '0')
FROM duplicated d
WHERE t.ctid = d.ctid AND d.rn > 1;

UPDATE clients
SET client_id = 'AUTO_CLIENT_' || substr(md5(random()::text || clock_timestamp()::text), 1, 20)
WHERE client_id IS NULL OR btrim(client_id) = '';

WITH duplicated AS (
  SELECT ctid, client_id, row_number() OVER (PARTITION BY client_id ORDER BY ctid) AS rn
  FROM clients
)
UPDATE clients t
SET client_id = left(t.client_id, 255 - length('__' || d.rn::text)) || '__' || d.rn
FROM duplicated d
WHERE t.ctid = d.ctid AND d.rn > 1;

UPDATE projects
SET project_id = 'AUTO_PROJECT_' || substr(md5(random()::text || clock_timestamp()::text), 1, 19)
WHERE project_id IS NULL OR btrim(project_id) = '';

WITH duplicated AS (
  SELECT ctid, project_id, row_number() OVER (PARTITION BY project_id ORDER BY ctid) AS rn
  FROM projects
)
UPDATE projects t
SET project_id = left(t.project_id, 255 - length('__' || d.rn::text)) || '__' || d.rn
FROM duplicated d
WHERE t.ctid = d.ctid AND d.rn > 1;

UPDATE cnames
SET cname_id = 'AUTO_CNAME_' || substr(md5(random()::text || clock_timestamp()::text), 1, 21)
WHERE cname_id IS NULL OR btrim(cname_id) = '';

WITH duplicated AS (
  SELECT ctid, cname_id, row_number() OVER (PARTITION BY cname_id ORDER BY ctid) AS rn
  FROM cnames
)
UPDATE cnames t
SET cname_id = t.cname_id || '__' || d.rn
FROM duplicated d
WHERE t.ctid = d.ctid AND d.rn > 1;

UPDATE domain_names
SET domain_name_id = 'AUTO_DOMAIN_' || substr(md5(random()::text || clock_timestamp()::text), 1, 20)
WHERE domain_name_id IS NULL OR btrim(domain_name_id) = '';

WITH duplicated AS (
  SELECT ctid, domain_name_id, row_number() OVER (PARTITION BY domain_name_id ORDER BY ctid) AS rn
  FROM domain_names
)
UPDATE domain_names t
SET domain_name_id = t.domain_name_id || '__' || d.rn
FROM duplicated d
WHERE t.ctid = d.ctid AND d.rn > 1;

UPDATE domain_names_cnames
SET domain_name_id = 'AUTO_DOMAIN_REF_' || substr(md5(random()::text || clock_timestamp()::text), 1, 16)
WHERE domain_name_id IS NULL OR btrim(domain_name_id) = '';

UPDATE domain_names_cnames
SET cname_id = 'AUTO_CNAME_REF_' || substr(md5(random()::text || clock_timestamp()::text), 1, 17)
WHERE cname_id IS NULL OR btrim(cname_id) = '';

WITH duplicated AS (
  SELECT ctid, domain_name_id, cname_id, row_number() OVER (PARTITION BY domain_name_id, cname_id ORDER BY ctid) AS rn
  FROM domain_names_cnames
)
UPDATE domain_names_cnames t
SET cname_id = t.cname_id || '__' || d.rn
FROM duplicated d
WHERE t.ctid = d.ctid AND d.rn > 1;

UPDATE projects_clients
SET project_id = 'AUTO_PROJECT_REF_' || substr(md5(random()::text || clock_timestamp()::text), 1, 14)
WHERE project_id IS NULL OR btrim(project_id) = '';

UPDATE projects_clients
SET client_id = 'AUTO_CLIENT_REF_' || substr(md5(random()::text || clock_timestamp()::text), 1, 15)
WHERE client_id IS NULL OR btrim(client_id) = '';

WITH duplicated AS (
  SELECT ctid, project_id, client_id, row_number() OVER (PARTITION BY project_id, client_id ORDER BY ctid) AS rn
  FROM projects_clients
)
UPDATE projects_clients t
SET client_id = left(t.client_id, 255 - length('__' || d.rn::text)) || '__' || d.rn
FROM duplicated d
WHERE t.ctid = d.ctid AND d.rn > 1;

-- Ensure parent rows exist before enforcing FKs.
INSERT INTO domain_names (domain_name_id)
SELECT DISTINCT dnc.domain_name_id
FROM domain_names_cnames dnc
LEFT JOIN domain_names dn ON dn.domain_name_id = dnc.domain_name_id
WHERE dn.domain_name_id IS NULL;

INSERT INTO cnames (cname_id)
SELECT DISTINCT dnc.cname_id
FROM domain_names_cnames dnc
LEFT JOIN cnames c ON c.cname_id = dnc.cname_id
WHERE c.cname_id IS NULL;

INSERT INTO projects (project_id)
SELECT DISTINCT pc.project_id
FROM projects_clients pc
LEFT JOIN projects p ON p.project_id = pc.project_id
WHERE p.project_id IS NULL;

INSERT INTO clients (client_id)
SELECT DISTINCT pc.client_id
FROM projects_clients pc
LEFT JOIN clients c ON c.client_id = pc.client_id
WHERE c.client_id IS NULL;

ALTER TABLE app_names ALTER COLUMN app_name_id SET NOT NULL;
ALTER TABLE databases ALTER COLUMN database_id SET NOT NULL;
ALTER TABLE youtube_video_urls ALTER COLUMN youtube_video_url_id SET NOT NULL;
ALTER TABLE aws_accounts ALTER COLUMN aws_account_id SET NOT NULL;
ALTER TABLE clients ALTER COLUMN client_id SET NOT NULL;
ALTER TABLE projects ALTER COLUMN project_id SET NOT NULL;
ALTER TABLE cnames ALTER COLUMN cname_id SET NOT NULL;
ALTER TABLE domain_names ALTER COLUMN domain_name_id SET NOT NULL;
ALTER TABLE domain_names_cnames ALTER COLUMN domain_name_id SET NOT NULL;
ALTER TABLE domain_names_cnames ALTER COLUMN cname_id SET NOT NULL;
ALTER TABLE projects_clients ALTER COLUMN project_id SET NOT NULL;
ALTER TABLE projects_clients ALTER COLUMN client_id SET NOT NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'app_names_pkey'
      AND conrelid = 'app_names'::regclass
  ) THEN
    ALTER TABLE app_names
      ADD CONSTRAINT app_names_pkey PRIMARY KEY (app_name_id);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'aws_accounts_pkey'
      AND conrelid = 'aws_accounts'::regclass
  ) THEN
    ALTER TABLE aws_accounts
      ADD CONSTRAINT aws_accounts_pkey PRIMARY KEY (aws_account_id);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'aws_accounts_unique'
      AND conrelid = 'aws_accounts'::regclass
  ) THEN
    ALTER TABLE aws_accounts
      ADD CONSTRAINT aws_accounts_unique UNIQUE (aws_account_name, aws_account_id, aws_account_alias);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'clients_pkey'
      AND conrelid = 'clients'::regclass
  ) THEN
    ALTER TABLE clients
      ADD CONSTRAINT clients_pkey PRIMARY KEY (client_id);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'pk_cnames'
      AND conrelid = 'cnames'::regclass
  ) THEN
    ALTER TABLE cnames
      ADD CONSTRAINT pk_cnames PRIMARY KEY (cname_id);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'databases_pkey'
      AND conrelid = 'databases'::regclass
  ) THEN
    ALTER TABLE databases
      ADD CONSTRAINT databases_pkey PRIMARY KEY (database_id);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'domain_names_pk'
      AND conrelid = 'domain_names'::regclass
  ) THEN
    ALTER TABLE domain_names
      ADD CONSTRAINT domain_names_pk PRIMARY KEY (domain_name_id);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'projects_pkey'
      AND conrelid = 'projects'::regclass
  ) THEN
    ALTER TABLE projects
      ADD CONSTRAINT projects_pkey PRIMARY KEY (project_id);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'youtube_video_urls_pkey'
      AND conrelid = 'youtube_video_urls'::regclass
  ) THEN
    ALTER TABLE youtube_video_urls
      ADD CONSTRAINT youtube_video_urls_pkey PRIMARY KEY (youtube_video_url_id);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'pk_domain_name_cnames'
      AND conrelid = 'domain_names_cnames'::regclass
  ) THEN
    ALTER TABLE domain_names_cnames
      ADD CONSTRAINT pk_domain_name_cnames PRIMARY KEY (domain_name_id, cname_id);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'projects_clients_pkey'
      AND conrelid = 'projects_clients'::regclass
  ) THEN
    ALTER TABLE projects_clients
      ADD CONSTRAINT projects_clients_pkey PRIMARY KEY (project_id, client_id);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'fk_domain_name_cnames_cname'
      AND conrelid = 'domain_names_cnames'::regclass
  ) THEN
    ALTER TABLE domain_names_cnames
      ADD CONSTRAINT fk_domain_name_cnames_cname
      FOREIGN KEY (cname_id)
      REFERENCES cnames(cname_id)
      ON DELETE CASCADE;
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'fk_domain_name_cnames_domain_name'
      AND conrelid = 'domain_names_cnames'::regclass
  ) THEN
    ALTER TABLE domain_names_cnames
      ADD CONSTRAINT fk_domain_name_cnames_domain_name
      FOREIGN KEY (domain_name_id)
      REFERENCES domain_names(domain_name_id)
      ON DELETE CASCADE;
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'fk_projects_clients_client'
      AND conrelid = 'projects_clients'::regclass
  ) THEN
    ALTER TABLE projects_clients
      ADD CONSTRAINT fk_projects_clients_client
      FOREIGN KEY (client_id)
      REFERENCES clients(client_id);
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'fk_projects_clients_project'
      AND conrelid = 'projects_clients'::regclass
  ) THEN
    ALTER TABLE projects_clients
      ADD CONSTRAINT fk_projects_clients_project
      FOREIGN KEY (project_id)
      REFERENCES projects(project_id);
  END IF;
END
$$;

-- DROP SCHEMA infranettone;

CREATE SCHEMA infranettone AUTHORIZATION infranettone;
-- infranettone.app_names definition

-- Drop table

-- DROP TABLE infranettone.app_names;

CREATE TABLE infranettone.app_names (
	app_name_id varchar NULL
);


-- infranettone.aws_accounts definition

-- Drop table

-- DROP TABLE infranettone.aws_accounts;

CREATE TABLE infranettone.aws_accounts (
	aws_account_id varchar(12) NOT NULL,
	aws_account_name varchar NULL,
	aws_account_alias varchar NULL,
	CONSTRAINT aws_accounts_unique UNIQUE (aws_account_name, aws_account_id, aws_account_alias)
);


-- infranettone.clients definition

-- Drop table

-- DROP TABLE infranettone.clients;

CREATE TABLE infranettone.clients (
	client_id varchar(255) NOT NULL,
	client_name varchar NULL,
	CONSTRAINT clients_pkey PRIMARY KEY (client_id)
);


-- infranettone.cnames definition

-- Drop table

-- DROP TABLE infranettone.cnames;

CREATE TABLE infranettone.cnames (
	cname_id varchar NOT NULL,
	CONSTRAINT pk_cnames PRIMARY KEY (cname_id)
);


-- infranettone.databases definition

-- Drop table

-- DROP TABLE infranettone.databases;

CREATE TABLE infranettone.databases (
	database_id varchar NULL
);


-- infranettone.domain_names definition

-- Drop table

-- DROP TABLE infranettone.domain_names;

CREATE TABLE infranettone.domain_names (
	domain_name_id varchar NOT NULL,
	CONSTRAINT domain_names_pk PRIMARY KEY (domain_name_id)
);


-- infranettone.projects definition

-- Drop table

-- DROP TABLE infranettone.projects;

CREATE TABLE infranettone.projects (
	project_id varchar(255) NOT NULL,
	CONSTRAINT projects_pkey PRIMARY KEY (project_id)
);


-- infranettone.youtube_video_urls definition

-- Drop table

-- DROP TABLE infranettone.youtube_video_urls;

CREATE TABLE infranettone.youtube_video_urls (
	youtube_video_url_id varchar NULL,
	seen bool NULL
);


-- infranettone.domain_names_cnames definition

-- Drop table

-- DROP TABLE infranettone.domain_names_cnames;

CREATE TABLE infranettone.domain_names_cnames (
	domain_name_id varchar NOT NULL,
	cname_id varchar NOT NULL,
	CONSTRAINT pk_domain_name_cnames PRIMARY KEY (domain_name_id, cname_id),
	CONSTRAINT fk_domain_name_cnames_cname FOREIGN KEY (cname_id) REFERENCES infranettone.cnames(cname_id) ON DELETE CASCADE,
	CONSTRAINT fk_domain_name_cnames_domain_name FOREIGN KEY (domain_name_id) REFERENCES infranettone.domain_names(domain_name_id) ON DELETE CASCADE
);


-- infranettone.projects_clients definition

-- Drop table

-- DROP TABLE infranettone.projects_clients;

CREATE TABLE infranettone.projects_clients (
	project_id varchar(255) NOT NULL,
	client_id varchar(255) NOT NULL,
	CONSTRAINT projects_clients_pkey PRIMARY KEY (project_id, client_id),
	CONSTRAINT fk_projects_clients_client FOREIGN KEY (client_id) REFERENCES infranettone.clients(client_id),
	CONSTRAINT fk_projects_clients_project FOREIGN KEY (project_id) REFERENCES infranettone.projects(project_id)
);
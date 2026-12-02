-- Runs only once, when the postgres database volume is being created in Docker.
-- Each service has its own database and owns its data.

CREATE DATABASE wallet;
CREATE DATABASE auth;
CREATE DATABASE transfer;

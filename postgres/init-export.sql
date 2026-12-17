-- Optional export-schema bootstrap for the local export profile.
\connect novamarket_exports

CREATE TABLE data_export_jobs (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL,
    role VARCHAR(16) NOT NULL CHECK (role IN ('BUYER', 'SELLER')),
    status VARCHAR(16) NOT NULL CHECK (
        status IN ('PENDING', 'PROCESSING', 'UPLOADING', 'RETRYING', 'COMPLETED', 'FAILED', 'EXPIRED')
    ),
    event_id UUID NOT NULL,
    worker_instance_id TEXT,
    lease_expires_at TIMESTAMPTZ,
    stage TEXT,
    progress_percent SMALLINT NOT NULL DEFAULT 0 CHECK (progress_percent BETWEEN 0 AND 100),
    storage_path TEXT,
    file_size_bytes BIGINT,
    sha256 CHAR(64),
    requested_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ,
    error_code VARCHAR(100),
    error_message VARCHAR(1000)
);

CREATE UNIQUE INDEX uq_data_export_jobs_active_user
    ON data_export_jobs (user_id)
    WHERE status IN ('PENDING', 'PROCESSING', 'UPLOADING', 'RETRYING');
CREATE INDEX ix_data_export_jobs_user_requested
    ON data_export_jobs (user_id, requested_at DESC);
CREATE INDEX ix_data_export_jobs_expired
    ON data_export_jobs (expires_at)
    WHERE status = 'COMPLETED';

CREATE TABLE data_export_outbox (
    id UUID PRIMARY KEY,
    export_id UUID NOT NULL REFERENCES data_export_jobs(id) ON DELETE CASCADE,
    event_id UUID NOT NULL UNIQUE,
    payload JSONB NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    published_at TIMESTAMPTZ
);
CREATE INDEX ix_data_export_outbox_pending
    ON data_export_outbox (created_at)
    WHERE published_at IS NULL;

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: SCHEMA public; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA public IS '';


--
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- Name: EXTENSION pg_trgm; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_trgm IS 'text similarity measurement and index searching based on trigrams';


--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: android_mapping_files; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.android_mapping_files (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    uploaded_by_id bigint,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    package_name character varying NOT NULL,
    version_name character varying,
    version_code character varying NOT NULL,
    release character varying,
    checksum_sha256 character varying NOT NULL,
    byte_size bigint NOT NULL,
    content bytea NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: android_mapping_files_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.android_mapping_files_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: android_mapping_files_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.android_mapping_files_id_seq OWNED BY public.android_mapping_files.id;


--
-- Name: api_keys; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.api_keys (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    last_used_at timestamp(6) without time zone,
    name character varying NOT NULL,
    project_id bigint NOT NULL,
    revoked_at timestamp(6) without time zone,
    token_digest character varying NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    user_id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: api_keys_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.api_keys_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: api_keys_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.api_keys_id_seq OWNED BY public.api_keys.id;


--
-- Name: apple_symbol_artifacts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.apple_symbol_artifacts (
    id bigint NOT NULL,
    uuid character varying NOT NULL,
    project_id bigint NOT NULL,
    uploaded_by_id bigint,
    app_identifier character varying NOT NULL,
    version_name character varying,
    version_code character varying NOT NULL,
    release character varying,
    binary_uuid character varying NOT NULL,
    architecture character varying NOT NULL,
    checksum_sha256 character varying NOT NULL,
    byte_size bigint NOT NULL,
    filename character varying NOT NULL,
    content_type character varying,
    storage_key character varying NOT NULL,
    status character varying DEFAULT 'uploaded'::character varying NOT NULL,
    processing_error text,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    processed_at timestamp(6) without time zone,
    expires_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: apple_symbol_artifacts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.apple_symbol_artifacts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: apple_symbol_artifacts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.apple_symbol_artifacts_id_seq OWNED BY public.apple_symbol_artifacts.id;


--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: check_in_monitors; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.check_in_monitors (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    last_event_id bigint,
    slug character varying NOT NULL,
    environment character varying DEFAULT 'production'::character varying NOT NULL,
    expected_interval_seconds integer DEFAULT 300 NOT NULL,
    last_check_in_at timestamp(6) without time zone,
    last_status character varying DEFAULT 'ok'::character varying NOT NULL,
    last_error_at timestamp(6) without time zone,
    consecutive_missed_count integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    last_event_occurred_at timestamp(6) without time zone,
    monitoring_paused_at timestamp(6) without time zone,
    notification_state character varying,
    notification_transition_id uuid,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: check_in_monitors_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.check_in_monitors_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: check_in_monitors_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.check_in_monitors_id_seq OWNED BY public.check_in_monitors.id;


--
-- Name: cli_access_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cli_access_tokens (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id bigint NOT NULL,
    name character varying NOT NULL,
    token_digest character varying NOT NULL,
    scopes jsonb DEFAULT '[]'::jsonb NOT NULL,
    allowed_project_ids jsonb DEFAULT '[]'::jsonb NOT NULL,
    all_projects boolean DEFAULT false NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL,
    revoked_at timestamp(6) without time zone,
    last_used_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: cli_access_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cli_access_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: cli_access_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cli_access_tokens_id_seq OWNED BY public.cli_access_tokens.id;


--
-- Name: cli_device_authorizations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cli_device_authorizations (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    device_code_digest character varying NOT NULL,
    user_code_digest character varying NOT NULL,
    user_code_display character varying NOT NULL,
    client_name character varying NOT NULL,
    status integer DEFAULT 0 NOT NULL,
    requested_scopes jsonb DEFAULT '[]'::jsonb NOT NULL,
    approved_all_projects boolean DEFAULT false NOT NULL,
    approved_project_ids jsonb DEFAULT '[]'::jsonb NOT NULL,
    user_id bigint,
    cli_access_token_id bigint,
    expires_at timestamp(6) without time zone NOT NULL,
    approved_at timestamp(6) without time zone,
    denied_at timestamp(6) without time zone,
    consumed_at timestamp(6) without time zone,
    last_polled_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    requested_ip character varying
);


--
-- Name: cli_device_authorizations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cli_device_authorizations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: cli_device_authorizations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cli_device_authorizations_id_seq OWNED BY public.cli_device_authorizations.id;


--
-- Name: email_notification_deliveries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_notification_deliveries (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id bigint NOT NULL,
    user_id bigint NOT NULL,
    error_group_id bigint,
    notification_kind character varying NOT NULL,
    dedup_key character varying NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    period_start_at timestamp(6) without time zone,
    period_end_at timestamp(6) without time zone,
    sent_at timestamp(6) without time zone,
    last_error text,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: email_notification_deliveries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.email_notification_deliveries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: email_notification_deliveries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.email_notification_deliveries_id_seq OWNED BY public.email_notification_deliveries.id;


--
-- Name: error_group_external_links; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.error_group_external_links (
    id bigint NOT NULL,
    uuid character varying NOT NULL,
    project_id bigint NOT NULL,
    error_group_id bigint NOT NULL,
    created_by_id bigint,
    provider character varying DEFAULT 'github'::character varying NOT NULL,
    link_type character varying DEFAULT 'issue'::character varying NOT NULL,
    url character varying NOT NULL,
    title character varying,
    repository_full_name character varying,
    external_id character varying,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: error_group_external_links_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.error_group_external_links_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: error_group_external_links_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.error_group_external_links_id_seq OWNED BY public.error_group_external_links.id;


--
-- Name: error_groups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.error_groups (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id bigint NOT NULL,
    latest_event_id bigint,
    fingerprint character varying NOT NULL,
    title character varying DEFAULT ''::character varying NOT NULL,
    subtitle character varying,
    stage character varying DEFAULT 'production'::character varying NOT NULL,
    severity character varying DEFAULT 'error'::character varying NOT NULL,
    status integer DEFAULT 0 NOT NULL,
    occurrence_count integer DEFAULT 0 NOT NULL,
    first_seen_at timestamp(6) without time zone,
    last_seen_at timestamp(6) without time zone,
    resolved_at timestamp(6) without time zone,
    ignored_at timestamp(6) without time zone,
    archived_at timestamp(6) without time zone,
    reopen_count integer DEFAULT 0 NOT NULL,
    last_reopened_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    introduced_in_release character varying,
    last_seen_release character varying,
    resolved_in_release character varying,
    regressed_in_release character varying,
    regression_count integer DEFAULT 0 NOT NULL,
    assigned_user_id bigint,
    assigned_by_user_id bigint,
    assigned_at timestamp(6) without time zone,
    latest_event_occurred_at timestamp(6) without time zone,
    grouping_algorithm_version integer DEFAULT 1 NOT NULL,
    grouping_evidence jsonb DEFAULT '{}'::jsonb NOT NULL,
    current_regression jsonb DEFAULT '{}'::jsonb NOT NULL
);


--
-- Name: error_groups_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.error_groups_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: error_groups_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.error_groups_id_seq OWNED BY public.error_groups.id;


--
-- Name: error_occurrences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.error_occurrences (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    error_group_id bigint NOT NULL,
    ingest_event_id bigint NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    ingest_event_occurred_at timestamp(6) without time zone,
    mechanism character varying,
    release character varying,
    session_hash character varying,
    installation_hash character varying,
    user_hash character varying,
    foreground boolean,
    telemetry_schema_version integer,
    dimensions jsonb DEFAULT '{}'::jsonb NOT NULL
);


--
-- Name: error_occurrences_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.error_occurrences_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: error_occurrences_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.error_occurrences_id_seq OWNED BY public.error_occurrences.id;


--
-- Name: evidence_access_audits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.evidence_access_audits (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id bigint NOT NULL,
    user_id bigint NOT NULL,
    ingest_event_uuid character varying NOT NULL,
    ingest_event_occurred_at timestamp(6) without time zone NOT NULL,
    action character varying NOT NULL,
    reason character varying NOT NULL,
    request_metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: evidence_access_audits_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.evidence_access_audits_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: evidence_access_audits_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.evidence_access_audits_id_seq OWNED BY public.evidence_access_audits.id;


--
-- Name: github_installations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.github_installations (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    installation_id bigint NOT NULL,
    account_login character varying NOT NULL,
    account_type character varying,
    repository_selection character varying,
    active boolean DEFAULT true NOT NULL,
    suspended_at timestamp(6) without time zone,
    installed_by_id bigint,
    permissions jsonb DEFAULT '{}'::jsonb NOT NULL,
    events jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: github_installations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.github_installations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: github_installations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.github_installations_id_seq OWNED BY public.github_installations.id;


--
-- Name: github_repositories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.github_repositories (
    id bigint NOT NULL,
    github_installation_id bigint NOT NULL,
    external_id bigint NOT NULL,
    full_name character varying NOT NULL,
    owner_name character varying NOT NULL,
    repo_name character varying NOT NULL,
    default_branch character varying,
    html_url character varying,
    private boolean DEFAULT true NOT NULL,
    archived boolean DEFAULT false NOT NULL,
    active boolean DEFAULT true NOT NULL,
    permissions jsonb DEFAULT '{}'::jsonb NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    last_synced_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: github_repositories_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.github_repositories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: github_repositories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.github_repositories_id_seq OWNED BY public.github_repositories.id;


--
-- Name: ingest_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events (
    id bigint NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
)
PARTITION BY RANGE (occurred_at);


--
-- Name: ingest_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ingest_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ingest_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ingest_events_id_seq OWNED BY public.ingest_events.id;


--
-- Name: ingest_events_partitioned_2026_02; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2026_02 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2026_03; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2026_03 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2026_04; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2026_04 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2026_05; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2026_05 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2026_06; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2026_06 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2026_07; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2026_07 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2026_08; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2026_08 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2026_09; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2026_09 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2026_10; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2026_10 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2026_11; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2026_11 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2026_12; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2026_12 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2027_01; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2027_01 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2027_02; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2027_02 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2027_03; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2027_03 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2027_04; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2027_04 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2027_05; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2027_05 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_2027_06; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_2027_06 (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_partitioned_default; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_partitioned_default (
    id bigint DEFAULT nextval('public.ingest_events_id_seq'::regclass) NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    error_group_id bigint,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: ingest_events_unpartitioned_backup; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingest_events_unpartitioned_backup (
    id bigint NOT NULL,
    api_key_id bigint NOT NULL,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    event_type integer NOT NULL,
    fingerprint character varying,
    level character varying,
    message text NOT NULL,
    occurred_at timestamp(6) without time zone NOT NULL,
    project_id bigint NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    error_group_id bigint
);


--
-- Name: installation_steps; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.installation_steps (
    id bigint NOT NULL,
    installation_id bigint NOT NULL,
    key character varying NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    configuration_fingerprint character varying,
    last_verified_at timestamp(6) without time zone,
    last_verified_by_user_id bigint,
    details jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: installation_steps_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.installation_steps_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: installation_steps_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.installation_steps_id_seq OWNED BY public.installation_steps.id;


--
-- Name: installations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.installations (
    id bigint NOT NULL,
    singleton_key character varying DEFAULT 'primary'::character varying NOT NULL,
    claimed_by_user_id bigint,
    claimed_at timestamp(6) without time zone,
    completed_at timestamp(6) without time zone,
    setup_version integer DEFAULT 1 NOT NULL,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    onboarding_required boolean DEFAULT false NOT NULL,
    self_monitoring_project_id bigint,
    self_monitoring_api_key_id bigint
);


--
-- Name: installations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.installations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: installations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.installations_id_seq OWNED BY public.installations.id;


--
-- Name: instance_setting_changes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.instance_setting_changes (
    id bigint NOT NULL,
    key character varying NOT NULL,
    action character varying NOT NULL,
    source character varying DEFAULT 'admin_ui'::character varying NOT NULL,
    actor_id bigint,
    request_id character varying,
    details jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: instance_setting_changes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.instance_setting_changes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: instance_setting_changes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.instance_setting_changes_id_seq OWNED BY public.instance_setting_changes.id;


--
-- Name: instance_setting_drafts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.instance_setting_drafts (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    task character varying NOT NULL,
    key character varying NOT NULL,
    encrypted_value text NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: instance_setting_drafts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.instance_setting_drafts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: instance_setting_drafts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.instance_setting_drafts_id_seq OWNED BY public.instance_setting_drafts.id;


--
-- Name: instance_setting_previous_values; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.instance_setting_previous_values (
    id bigint NOT NULL,
    scope character varying NOT NULL,
    key character varying NOT NULL,
    encrypted_value text,
    saved_by_user_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: instance_setting_previous_values_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.instance_setting_previous_values_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: instance_setting_previous_values_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.instance_setting_previous_values_id_seq OWNED BY public.instance_setting_previous_values.id;


--
-- Name: instance_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.instance_settings (
    id bigint NOT NULL,
    key character varying NOT NULL,
    encrypted_value text NOT NULL,
    updated_by_user_id bigint,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: instance_settings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.instance_settings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: instance_settings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.instance_settings_id_seq OWNED BY public.instance_settings.id;


--
-- Name: mobile_event_enrichments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mobile_event_enrichments (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id bigint NOT NULL,
    event_uuid uuid NOT NULL,
    event_occurred_at timestamp(6) without time zone NOT NULL,
    platform character varying NOT NULL,
    kind character varying NOT NULL,
    status character varying NOT NULL,
    input_sha256 character varying NOT NULL,
    artifact_type character varying,
    artifact_uuid uuid,
    artifact_checksum_sha256 character varying,
    tool_name character varying NOT NULL,
    tool_version character varying NOT NULL,
    data jsonb DEFAULT '{}'::jsonb NOT NULL,
    processing_error text,
    processed_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: mobile_event_enrichments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.mobile_event_enrichments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: mobile_event_enrichments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.mobile_event_enrichments_id_seq OWNED BY public.mobile_event_enrichments.id;


--
-- Name: mobile_ingest_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mobile_ingest_tokens (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id bigint NOT NULL,
    api_key_id bigint NOT NULL,
    token_digest character varying NOT NULL,
    platform character varying NOT NULL,
    service character varying NOT NULL,
    environment character varying NOT NULL,
    release character varying,
    session_id character varying,
    allowed_event_types jsonb DEFAULT '[]'::jsonb NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL,
    revoked_at timestamp(6) without time zone,
    last_used_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: mobile_ingest_tokens_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.mobile_ingest_tokens_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: mobile_ingest_tokens_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.mobile_ingest_tokens_id_seq OWNED BY public.mobile_ingest_tokens.id;


--
-- Name: notification_evaluations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_evaluations (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    error_group_id bigint NOT NULL,
    kind character varying NOT NULL,
    bucket character varying NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    observation_count integer DEFAULT 0 NOT NULL,
    processing_observation_count integer DEFAULT 0 NOT NULL,
    available_at timestamp(6) without time zone NOT NULL,
    last_observed_at timestamp(6) without time zone,
    started_at timestamp(6) without time zone,
    completed_at timestamp(6) without time zone,
    last_error text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT notification_evaluations_counts_nonnegative CHECK (((attempts >= 0) AND (observation_count >= 0) AND (processing_observation_count >= 0)))
);


--
-- Name: notification_evaluations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.notification_evaluations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: notification_evaluations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.notification_evaluations_id_seq OWNED BY public.notification_evaluations.id;


--
-- Name: notification_intents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_intents (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    error_group_id bigint,
    check_in_monitor_id bigint,
    kind character varying NOT NULL,
    dedup_key character varying NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    available_at timestamp(6) without time zone NOT NULL,
    started_at timestamp(6) without time zone,
    enqueued_at timestamp(6) without time zone,
    lease_token uuid,
    last_error text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT notification_intents_attempts_nonnegative CHECK ((attempts >= 0)),
    CONSTRAINT notification_intents_enqueued_at CHECK ((((status)::text <> 'enqueued'::text) OR (enqueued_at IS NOT NULL))),
    CONSTRAINT notification_intents_exactly_one_subject CHECK (((error_group_id IS NOT NULL) <> (check_in_monitor_id IS NOT NULL))),
    CONSTRAINT notification_intents_kind CHECK (((kind)::text = ANY (ARRAY[('first_occurrence'::character varying)::text, ('regression'::character varying)::text, ('error_milestone'::character varying)::text, ('monitor_missed'::character varying)::text, ('monitor_recovered'::character varying)::text]))),
    CONSTRAINT notification_intents_processing_lease CHECK ((((status)::text = 'processing'::text) = ((lease_token IS NOT NULL) AND (started_at IS NOT NULL)))),
    CONSTRAINT notification_intents_status CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('processing'::character varying)::text, ('enqueued'::character varying)::text])))
);


--
-- Name: notification_intents_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.notification_intents_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: notification_intents_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.notification_intents_id_seq OWNED BY public.notification_intents.id;


--
-- Name: project_deployments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_deployments (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id bigint NOT NULL,
    project_source_repository_id bigint,
    github_repository_id bigint,
    provider character varying DEFAULT 'github'::character varying NOT NULL,
    repository_full_name character varying NOT NULL,
    environment character varying DEFAULT 'production'::character varying NOT NULL,
    release character varying NOT NULL,
    commit_sha character varying NOT NULL,
    branch character varying,
    deployed_at timestamp(6) without time zone,
    source character varying DEFAULT 'api'::character varying NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: project_deployments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_deployments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_deployments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_deployments_id_seq OWNED BY public.project_deployments.id;


--
-- Name: project_github_installations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_github_installations (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id bigint NOT NULL,
    github_installation_id bigint NOT NULL,
    linked_by_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: project_github_installations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_github_installations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_github_installations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_github_installations_id_seq OWNED BY public.project_github_installations.id;


--
-- Name: project_integration_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_integration_settings (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    provider character varying NOT NULL,
    enabled boolean DEFAULT false NOT NULL,
    account_id character varying,
    external_project_id character varying,
    external_project_name character varying,
    credential_reference character varying,
    last_imported_at timestamp(6) without time zone,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: project_integration_settings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_integration_settings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_integration_settings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_integration_settings_id_seq OWNED BY public.project_integration_settings.id;


--
-- Name: project_link_audits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_link_audits (
    id bigint NOT NULL,
    source_project_id bigint NOT NULL,
    target_project_id bigint NOT NULL,
    actor_id bigint,
    action character varying NOT NULL,
    environment_pairs jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: project_link_audits_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_link_audits_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_link_audits_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_link_audits_id_seq OWNED BY public.project_link_audits.id;


--
-- Name: project_links; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_links (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    source_project_id bigint NOT NULL,
    target_project_id bigint NOT NULL,
    created_by_id bigint,
    relation character varying DEFAULT 'calls'::character varying NOT NULL,
    environment_pairs jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT project_links_distinct_projects CHECK ((source_project_id <> target_project_id)),
    CONSTRAINT project_links_known_relation CHECK (((relation)::text = 'calls'::text))
);


--
-- Name: project_links_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_links_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_links_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_links_id_seq OWNED BY public.project_links.id;


--
-- Name: project_memberships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_memberships (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id bigint NOT NULL,
    user_id bigint NOT NULL,
    role integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: project_memberships_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_memberships_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_memberships_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_memberships_id_seq OWNED BY public.project_memberships.id;


--
-- Name: project_notification_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_notification_preferences (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id bigint NOT NULL,
    user_id bigint NOT NULL,
    first_occurrence_enabled boolean DEFAULT true NOT NULL,
    digest_frequency character varying DEFAULT 'none'::character varying NOT NULL,
    digest_send_hour integer DEFAULT 9 NOT NULL,
    time_zone character varying DEFAULT 'UTC'::character varying NOT NULL,
    send_empty_digest boolean DEFAULT false NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    regression_enabled boolean DEFAULT true NOT NULL,
    frequent_error_enabled boolean DEFAULT false NOT NULL,
    frequent_error_threshold_count integer DEFAULT 25 NOT NULL,
    frequent_error_window_minutes integer DEFAULT 60 NOT NULL,
    milestone_alerts_enabled boolean DEFAULT false NOT NULL,
    workflow_mode character varying DEFAULT 'assigned_to_me'::character varying NOT NULL,
    monitor_alerts_enabled boolean DEFAULT true NOT NULL,
    project_spike_enabled boolean DEFAULT false NOT NULL,
    project_spike_threshold_count integer DEFAULT 100 NOT NULL,
    project_spike_window_minutes integer DEFAULT 15 NOT NULL,
    performance_alerts_enabled boolean DEFAULT false NOT NULL,
    performance_p95_threshold_ms integer DEFAULT 1000 NOT NULL,
    release_notifications_enabled boolean DEFAULT false NOT NULL,
    usage_notifications_enabled boolean DEFAULT true NOT NULL,
    retention_notifications_enabled boolean DEFAULT true NOT NULL,
    environment_filter character varying DEFAULT 'all'::character varying NOT NULL,
    severity_filter character varying DEFAULT 'all'::character varying NOT NULL,
    status_filter character varying DEFAULT 'unresolved'::character varying NOT NULL,
    immediate_email_limit_per_hour integer DEFAULT 10 NOT NULL,
    quiet_hours_enabled boolean DEFAULT false NOT NULL,
    quiet_hours_start integer DEFAULT 22 NOT NULL,
    quiet_hours_end integer DEFAULT 7 NOT NULL,
    mobile_source_filter character varying DEFAULT 'all'::character varying NOT NULL,
    mobile_diagnostic_kind_filter character varying DEFAULT 'all'::character varying NOT NULL,
    mobile_build_filter character varying DEFAULT 'all'::character varying NOT NULL,
    mobile_channel_filter character varying DEFAULT 'all'::character varying NOT NULL,
    mobile_artifact_state_filter character varying DEFAULT 'all'::character varying NOT NULL,
    late_arrival_policy character varying DEFAULT 'notify_on_receipt'::character varying NOT NULL,
    mobile_health_notifications_enabled boolean DEFAULT false NOT NULL
);


--
-- Name: project_notification_preferences_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_notification_preferences_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_notification_preferences_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_notification_preferences_id_seq OWNED BY public.project_notification_preferences.id;


--
-- Name: project_purge_steps; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_purge_steps (
    id bigint NOT NULL,
    project_purge_id bigint NOT NULL,
    store_name character varying NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    "position" integer NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    started_at timestamp(6) without time zone,
    completed_at timestamp(6) without time zone,
    failed_at timestamp(6) without time zone,
    last_error_at timestamp(6) without time zone,
    last_error_class character varying,
    last_error_message text,
    result jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT project_purge_steps_counts CHECK ((("position" >= 0) AND (attempts >= 0))),
    CONSTRAINT project_purge_steps_status CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('running'::character varying)::text, ('awaiting_external'::character varying)::text, ('completed'::character varying)::text, ('skipped'::character varying)::text, ('failed'::character varying)::text]))),
    CONSTRAINT project_purge_steps_store CHECK (((store_name)::text = ANY (ARRAY[('archives'::character varying)::text, ('postgresql'::character varying)::text, ('clickhouse'::character varying)::text, ('redis'::character varying)::text]))),
    CONSTRAINT project_purge_steps_store_position CHECK (((((store_name)::text = 'archives'::text) AND ("position" = 0)) OR (((store_name)::text = 'clickhouse'::text) AND ("position" = 1)) OR (((store_name)::text = 'postgresql'::text) AND ("position" = 2)) OR (((store_name)::text = 'redis'::text) AND ("position" = 3))))
);


--
-- Name: project_purge_steps_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_purge_steps_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_purge_steps_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_purge_steps_id_seq OWNED BY public.project_purge_steps.id;


--
-- Name: project_purges; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_purges (
    id bigint NOT NULL,
    project_id bigint,
    requested_by_id bigint,
    project_uuid uuid NOT NULL,
    source_project_id bigint NOT NULL,
    project_name character varying NOT NULL,
    idempotency_key character varying NOT NULL,
    status character varying DEFAULT 'requested'::character varying NOT NULL,
    current_step character varying,
    attempts integer DEFAULT 0 NOT NULL,
    requested_at timestamp(6) without time zone NOT NULL,
    tombstoned_at timestamp(6) without time zone,
    started_at timestamp(6) without time zone,
    completed_at timestamp(6) without time zone,
    failed_at timestamp(6) without time zone,
    last_error_at timestamp(6) without time zone,
    last_error_class character varying,
    last_error_message text,
    configuration_snapshot jsonb DEFAULT '{}'::jsonb NOT NULL,
    audit_log jsonb DEFAULT '[]'::jsonb NOT NULL,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT project_purges_attempts CHECK (((source_project_id > 0) AND (attempts >= 0))),
    CONSTRAINT project_purges_status CHECK (((status)::text = ANY (ARRAY[('requested'::character varying)::text, ('tombstoned'::character varying)::text, ('running'::character varying)::text, ('awaiting_external'::character varying)::text, ('verifying'::character varying)::text, ('completed'::character varying)::text, ('failed'::character varying)::text])))
);


--
-- Name: project_purges_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_purges_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_purges_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_purges_id_seq OWNED BY public.project_purges.id;


--
-- Name: project_retention_policies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_retention_policies (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    hot_retention_days integer DEFAULT 30 NOT NULL,
    trace_retention_days integer DEFAULT 30 NOT NULL,
    error_retention_days integer,
    archive_enabled boolean DEFAULT false NOT NULL,
    archive_before_delete boolean DEFAULT false NOT NULL,
    last_archive_run_at timestamp(6) without time zone,
    last_retention_run_at timestamp(6) without time zone,
    last_retention_result jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: project_retention_policies_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_retention_policies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_retention_policies_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_retention_policies_id_seq OWNED BY public.project_retention_policies.id;


--
-- Name: project_retention_runs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_retention_runs (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    run_key character varying NOT NULL,
    trigger_kind character varying DEFAULT 'scheduled'::character varying NOT NULL,
    dry_run boolean DEFAULT false NOT NULL,
    scheduled_for timestamp(6) without time zone NOT NULL,
    status character varying DEFAULT 'queued'::character varying NOT NULL,
    phase character varying DEFAULT 'planning'::character varying NOT NULL,
    current_scope character varying,
    attempts integer DEFAULT 0 NOT NULL,
    fence_version bigint DEFAULT 0 NOT NULL,
    attempt_token uuid,
    objects_total integer DEFAULT 0 NOT NULL,
    objects_completed integer DEFAULT 0 NOT NULL,
    rows_total bigint DEFAULT 0 NOT NULL,
    rows_completed bigint DEFAULT 0 NOT NULL,
    available_at timestamp(6) without time zone,
    started_at timestamp(6) without time zone,
    heartbeat_at timestamp(6) without time zone,
    last_checkpoint_at timestamp(6) without time zone,
    recovery_enqueued_at timestamp(6) without time zone,
    completed_at timestamp(6) without time zone,
    failed_at timestamp(6) without time zone,
    cancelled_at timestamp(6) without time zone,
    last_error_at timestamp(6) without time zone,
    last_error_class character varying,
    last_error_message text,
    policy_snapshot jsonb DEFAULT '{}'::jsonb NOT NULL,
    cutoff_snapshot jsonb DEFAULT '{}'::jsonb NOT NULL,
    result jsonb DEFAULT '{}'::jsonb NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    lock_version integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT project_retention_runs_counts CHECK (((attempts >= 0) AND (fence_version >= 0) AND (objects_total >= 0) AND (objects_completed >= 0) AND (rows_total >= 0) AND (rows_completed >= 0))),
    CONSTRAINT project_retention_runs_phase CHECK (((phase)::text = ANY (ARRAY[('planning'::character varying)::text, ('enumerating'::character varying)::text, ('uploading'::character varying)::text, ('verifying'::character varying)::text, ('cleaning'::character varying)::text, ('finalizing'::character varying)::text]))),
    CONSTRAINT project_retention_runs_progress CHECK (((objects_completed <= objects_total) AND (rows_completed <= rows_total))),
    CONSTRAINT project_retention_runs_status CHECK (((status)::text = ANY (ARRAY[('queued'::character varying)::text, ('running'::character varying)::text, ('waiting'::character varying)::text, ('retrying'::character varying)::text, ('completed'::character varying)::text, ('failed'::character varying)::text, ('cancelled'::character varying)::text, ('superseded'::character varying)::text]))),
    CONSTRAINT project_retention_runs_trigger CHECK (((trigger_kind)::text = ANY (ARRAY[('scheduled'::character varying)::text, ('manual'::character varying)::text, ('recovery'::character varying)::text, ('legacy'::character varying)::text])))
);


--
-- Name: project_retention_runs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_retention_runs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_retention_runs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_retention_runs_id_seq OWNED BY public.project_retention_runs.id;


--
-- Name: project_setup_steps; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_setup_steps (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    key character varying NOT NULL,
    status character varying DEFAULT 'skipped'::character varying NOT NULL,
    decided_by_user_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT project_setup_steps_known_status CHECK (((status)::text = 'skipped'::text))
);


--
-- Name: project_setup_steps_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_setup_steps_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_setup_steps_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_setup_steps_id_seq OWNED BY public.project_setup_steps.id;


--
-- Name: project_source_repositories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.project_source_repositories (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    github_installation_id bigint,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    provider character varying DEFAULT 'github'::character varying NOT NULL,
    external_id bigint,
    full_name character varying NOT NULL,
    owner_name character varying NOT NULL,
    repo_name character varying NOT NULL,
    default_branch character varying,
    runtime_root character varying,
    source_root character varying,
    enabled boolean DEFAULT true NOT NULL,
    last_synced_at timestamp(6) without time zone,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    github_repository_id bigint
);


--
-- Name: project_source_repositories_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.project_source_repositories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: project_source_repositories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.project_source_repositories_id_seq OWNED BY public.project_source_repositories.id;


--
-- Name: projects; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.projects (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    description text,
    name character varying NOT NULL,
    slug character varying NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    user_id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    integration_kind character varying DEFAULT 'ruby'::character varying NOT NULL,
    archived_at timestamp(6) without time zone,
    public_api_rate_limit_requests_override integer,
    public_api_rate_limit_period_seconds_override integer,
    public_api_auth_failure_rate_limit_requests_override integer,
    purge_requested_at timestamp(6) without time zone,
    cross_project_correlations_enabled boolean DEFAULT false NOT NULL
);


--
-- Name: projects_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.projects_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: projects_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.projects_id_seq OWNED BY public.projects.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: telemetry_archive_objects; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telemetry_archive_objects (
    id bigint NOT NULL,
    telemetry_archive_id bigint NOT NULL,
    sequence integer NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    object_key character varying NOT NULL,
    content_type character varying DEFAULT 'application/jsonl+gzip'::character varying NOT NULL,
    checksum_sha256 character varying NOT NULL,
    checksum_md5_base64 character varying NOT NULL,
    expected_rows integer NOT NULL,
    expected_bytes bigint NOT NULL,
    verified_rows integer DEFAULT 0 NOT NULL,
    verified_bytes bigint DEFAULT 0 NOT NULL,
    source_min_id bigint NOT NULL,
    source_max_id bigint NOT NULL,
    source_references jsonb DEFAULT '[]'::jsonb NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    uploaded_at timestamp(6) without time zone,
    verified_at timestamp(6) without time zone,
    deleted_at timestamp(6) without time zone,
    error_message text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    storage_generation character varying,
    storage_locator jsonb DEFAULT '{}'::jsonb NOT NULL,
    object_version_id character varying,
    source_cleanup_status character varying DEFAULT 'pending'::character varying NOT NULL,
    source_cleanup_attempts integer DEFAULT 0 NOT NULL,
    source_deleted_rows integer DEFAULT 0 NOT NULL,
    source_cleanup_started_at timestamp(6) without time zone,
    source_cleanup_verified_at timestamp(6) without time zone,
    source_cleanup_completed_at timestamp(6) without time zone,
    source_cleanup_failed_at timestamp(6) without time zone,
    source_cleanup_checksum_sha256 character varying,
    source_cleanup_error text,
    CONSTRAINT telemetry_archive_objects_cleanup_counts CHECK (((source_cleanup_attempts >= 0) AND (source_deleted_rows >= 0) AND (source_deleted_rows <= expected_rows))),
    CONSTRAINT telemetry_archive_objects_cleanup_status CHECK (((source_cleanup_status)::text = ANY (ARRAY[('pending'::character varying)::text, ('cleaning'::character varying)::text, ('completed'::character varying)::text, ('blocked'::character varying)::text, ('failed'::character varying)::text, ('not_required'::character varying)::text]))),
    CONSTRAINT telemetry_archive_objects_counts CHECK (((expected_rows >= 0) AND (expected_bytes >= 0) AND (verified_rows >= 0) AND (verified_bytes >= 0) AND (attempts >= 0))),
    CONSTRAINT telemetry_archive_objects_source_range CHECK ((source_min_id <= source_max_id)),
    CONSTRAINT telemetry_archive_objects_status CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('uploading'::character varying)::text, ('uploaded'::character varying)::text, ('verifying'::character varying)::text, ('verified'::character varying)::text, ('failed'::character varying)::text, ('deleted'::character varying)::text])))
);


--
-- Name: telemetry_archive_objects_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.telemetry_archive_objects_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: telemetry_archive_objects_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.telemetry_archive_objects_id_seq OWNED BY public.telemetry_archive_objects.id;


--
-- Name: telemetry_archives; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telemetry_archives (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    record_type character varying NOT NULL,
    scope character varying NOT NULL,
    status character varying DEFAULT 'completed'::character varying NOT NULL,
    before_at timestamp(6) without time zone NOT NULL,
    after_at timestamp(6) without time zone,
    rows integer DEFAULT 0 NOT NULL,
    bytes bigint DEFAULT 0 NOT NULL,
    objects jsonb DEFAULT '[]'::jsonb NOT NULL,
    dry_run boolean DEFAULT false NOT NULL,
    error_message text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    manifest_version integer DEFAULT 1 NOT NULL,
    expected_rows integer DEFAULT 0 NOT NULL,
    expected_bytes bigint DEFAULT 0 NOT NULL,
    verified_rows integer DEFAULT 0 NOT NULL,
    verified_bytes bigint DEFAULT 0 NOT NULL,
    checksum_sha256 character varying,
    source_min_id bigint,
    source_max_id bigint,
    exported_at timestamp(6) without time zone,
    upload_started_at timestamp(6) without time zone,
    uploaded_at timestamp(6) without time zone,
    verification_started_at timestamp(6) without time zone,
    verified_at timestamp(6) without time zone,
    completed_at timestamp(6) without time zone,
    failed_at timestamp(6) without time zone,
    restored_at timestamp(6) without time zone,
    source_deleted_at timestamp(6) without time zone,
    source_deleted_rows integer DEFAULT 0 NOT NULL,
    retry_count integer DEFAULT 0 NOT NULL,
    lifecycle_metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    project_retention_run_id bigint,
    CONSTRAINT telemetry_archives_lifecycle_counts CHECK (((expected_rows >= 0) AND (expected_bytes >= 0) AND (verified_rows >= 0) AND (verified_bytes >= 0) AND (retry_count >= 0))),
    CONSTRAINT telemetry_archives_lifecycle_status CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('uploading'::character varying)::text, ('verifying'::character varying)::text, ('completed'::character varying)::text, ('failed'::character varying)::text, ('restoring'::character varying)::text, ('restored'::character varying)::text, ('deleting'::character varying)::text, ('deleted'::character varying)::text])))
);


--
-- Name: telemetry_archives_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.telemetry_archives_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: telemetry_archives_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.telemetry_archives_id_seq OWNED BY public.telemetry_archives.id;


--
-- Name: telemetry_deliveries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telemetry_deliveries (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id bigint NOT NULL,
    telemetry_outbox_event_id bigint NOT NULL,
    destination character varying NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    available_at timestamp(6) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    leased_at timestamp(6) without time zone,
    lease_expires_at timestamp(6) without time zone,
    lease_token uuid,
    batch_key character varying,
    completed_at timestamp(6) without time zone,
    terminal_failed_at timestamp(6) without time zone,
    last_error_at timestamp(6) without time zone,
    last_error_class character varying,
    last_error_message text,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT telemetry_deliveries_attempts_nonnegative CHECK ((attempts >= 0))
);


--
-- Name: telemetry_deliveries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.telemetry_deliveries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: telemetry_deliveries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.telemetry_deliveries_id_seq OWNED BY public.telemetry_deliveries.id;


--
-- Name: telemetry_idempotency_keys; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telemetry_idempotency_keys (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    client_identifier uuid NOT NULL,
    signal character varying NOT NULL,
    record_type character varying NOT NULL,
    record_id bigint NOT NULL,
    recorded_at timestamp(6) without time zone NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    acceptance_metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    source_retired_at timestamp(6) without time zone
);


--
-- Name: telemetry_idempotency_keys_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.telemetry_idempotency_keys_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: telemetry_idempotency_keys_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.telemetry_idempotency_keys_id_seq OWNED BY public.telemetry_idempotency_keys.id;


--
-- Name: telemetry_outbox_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telemetry_outbox_events (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    project_id bigint NOT NULL,
    telemetry_idempotency_key_id bigint NOT NULL,
    client_identifier uuid NOT NULL,
    signal character varying NOT NULL,
    record_type character varying NOT NULL,
    record_id bigint NOT NULL,
    recorded_at timestamp(6) without time zone NOT NULL,
    accepted_at timestamp(6) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: telemetry_outbox_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.telemetry_outbox_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: telemetry_outbox_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.telemetry_outbox_events_id_seq OWNED BY public.telemetry_outbox_events.id;


--
-- Name: telemetry_projection_batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telemetry_projection_batches (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    destination character varying NOT NULL,
    batch_key character varying NOT NULL,
    delivery_ids bigint[] NOT NULL,
    compressed_payload bytea NOT NULL,
    payload_sha256 character varying NOT NULL,
    payload_bytes integer NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT telemetry_projection_batches_bounds CHECK (((cardinality(delivery_ids) >= 1) AND (cardinality(delivery_ids) <= 200) AND ((payload_bytes >= 1) AND (payload_bytes <= 1048577))))
);


--
-- Name: telemetry_projection_batches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.telemetry_projection_batches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: telemetry_projection_batches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.telemetry_projection_batches_id_seq OWNED BY public.telemetry_projection_batches.id;


--
-- Name: telemetry_projection_watermarks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telemetry_projection_watermarks (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    signal character varying NOT NULL,
    destination character varying NOT NULL,
    bucket_start_at timestamp(6) without time zone NOT NULL,
    accepted_count bigint DEFAULT 0 NOT NULL,
    delivered_count bigint DEFAULT 0 NOT NULL,
    terminal_failure_count bigint DEFAULT 0 NOT NULL,
    accepted_checksum numeric(78,0) DEFAULT 0.0 NOT NULL,
    delivered_checksum numeric(78,0) DEFAULT 0.0 NOT NULL,
    last_accepted_at timestamp(6) without time zone,
    last_delivered_at timestamp(6) without time zone,
    complete_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT telemetry_watermark_counts_nonnegative CHECK (((accepted_count >= 0) AND (delivered_count >= 0) AND (terminal_failure_count >= 0)))
);


--
-- Name: telemetry_projection_watermarks_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.telemetry_projection_watermarks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: telemetry_projection_watermarks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.telemetry_projection_watermarks_id_seq OWNED BY public.telemetry_projection_watermarks.id;


--
-- Name: telemetry_store_generations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telemetry_store_generations (
    id bigint NOT NULL,
    store_kind character varying NOT NULL,
    generation_id character varying NOT NULL,
    locator jsonb DEFAULT '{}'::jsonb NOT NULL,
    first_seen_at timestamp(6) without time zone NOT NULL,
    last_seen_at timestamp(6) without time zone NOT NULL,
    retired_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: telemetry_store_generations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.telemetry_store_generations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: telemetry_store_generations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.telemetry_store_generations_id_seq OWNED BY public.telemetry_store_generations.id;


--
-- Name: trace_spans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trace_spans (
    id bigint NOT NULL,
    project_id bigint NOT NULL,
    api_key_id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    trace_id character varying NOT NULL,
    span_id character varying NOT NULL,
    parent_span_id character varying,
    name character varying NOT NULL,
    kind character varying DEFAULT 'internal'::character varying NOT NULL,
    status character varying,
    duration_ms double precision DEFAULT 0.0 NOT NULL,
    started_at timestamp(6) without time zone NOT NULL,
    ended_at timestamp(6) without time zone,
    context jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: trace_spans_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.trace_spans_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: trace_spans_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.trace_spans_id_seq OWNED BY public.trace_spans.id;


--
-- Name: user_notification_dismissals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_notification_dismissals (
    id bigint NOT NULL,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id bigint NOT NULL,
    notification_key character varying NOT NULL,
    dismissed_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: user_notification_dismissals_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.user_notification_dismissals_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: user_notification_dismissals_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.user_notification_dismissals_id_seq OWNED BY public.user_notification_dismissals.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    email character varying DEFAULT ''::character varying NOT NULL,
    encrypted_password character varying DEFAULT ''::character varying NOT NULL,
    remember_created_at timestamp(6) without time zone,
    reset_password_sent_at timestamp(6) without time zone,
    reset_password_token character varying,
    updated_at timestamp(6) without time zone NOT NULL,
    confirmation_token character varying,
    confirmed_at timestamp(6) without time zone,
    confirmation_sent_at timestamp(6) without time zone,
    unconfirmed_email character varying,
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying,
    application_admin boolean DEFAULT false NOT NULL,
    failed_attempts integer DEFAULT 0 NOT NULL,
    unlock_token character varying,
    locked_at timestamp(6) without time zone
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: ingest_events_partitioned_2026_02; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2026_02 FOR VALUES FROM ('2026-02-01 00:00:00') TO ('2026-03-01 00:00:00');


--
-- Name: ingest_events_partitioned_2026_03; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2026_03 FOR VALUES FROM ('2026-03-01 00:00:00') TO ('2026-04-01 00:00:00');


--
-- Name: ingest_events_partitioned_2026_04; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2026_04 FOR VALUES FROM ('2026-04-01 00:00:00') TO ('2026-05-01 00:00:00');


--
-- Name: ingest_events_partitioned_2026_05; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2026_05 FOR VALUES FROM ('2026-05-01 00:00:00') TO ('2026-06-01 00:00:00');


--
-- Name: ingest_events_partitioned_2026_06; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2026_06 FOR VALUES FROM ('2026-06-01 00:00:00') TO ('2026-07-01 00:00:00');


--
-- Name: ingest_events_partitioned_2026_07; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2026_07 FOR VALUES FROM ('2026-07-01 00:00:00') TO ('2026-08-01 00:00:00');


--
-- Name: ingest_events_partitioned_2026_08; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2026_08 FOR VALUES FROM ('2026-08-01 00:00:00') TO ('2026-09-01 00:00:00');


--
-- Name: ingest_events_partitioned_2026_09; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2026_09 FOR VALUES FROM ('2026-09-01 00:00:00') TO ('2026-10-01 00:00:00');


--
-- Name: ingest_events_partitioned_2026_10; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2026_10 FOR VALUES FROM ('2026-10-01 00:00:00') TO ('2026-11-01 00:00:00');


--
-- Name: ingest_events_partitioned_2026_11; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2026_11 FOR VALUES FROM ('2026-11-01 00:00:00') TO ('2026-12-01 00:00:00');


--
-- Name: ingest_events_partitioned_2026_12; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2026_12 FOR VALUES FROM ('2026-12-01 00:00:00') TO ('2027-01-01 00:00:00');


--
-- Name: ingest_events_partitioned_2027_01; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2027_01 FOR VALUES FROM ('2027-01-01 00:00:00') TO ('2027-02-01 00:00:00');


--
-- Name: ingest_events_partitioned_2027_02; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2027_02 FOR VALUES FROM ('2027-02-01 00:00:00') TO ('2027-03-01 00:00:00');


--
-- Name: ingest_events_partitioned_2027_03; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2027_03 FOR VALUES FROM ('2027-03-01 00:00:00') TO ('2027-04-01 00:00:00');


--
-- Name: ingest_events_partitioned_2027_04; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2027_04 FOR VALUES FROM ('2027-04-01 00:00:00') TO ('2027-05-01 00:00:00');


--
-- Name: ingest_events_partitioned_2027_05; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2027_05 FOR VALUES FROM ('2027-05-01 00:00:00') TO ('2027-06-01 00:00:00');


--
-- Name: ingest_events_partitioned_2027_06; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_2027_06 FOR VALUES FROM ('2027-06-01 00:00:00') TO ('2027-07-01 00:00:00');


--
-- Name: ingest_events_partitioned_default; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ATTACH PARTITION public.ingest_events_partitioned_default DEFAULT;


--
-- Name: android_mapping_files id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.android_mapping_files ALTER COLUMN id SET DEFAULT nextval('public.android_mapping_files_id_seq'::regclass);


--
-- Name: api_keys id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_keys ALTER COLUMN id SET DEFAULT nextval('public.api_keys_id_seq'::regclass);


--
-- Name: apple_symbol_artifacts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.apple_symbol_artifacts ALTER COLUMN id SET DEFAULT nextval('public.apple_symbol_artifacts_id_seq'::regclass);


--
-- Name: check_in_monitors id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_in_monitors ALTER COLUMN id SET DEFAULT nextval('public.check_in_monitors_id_seq'::regclass);


--
-- Name: cli_access_tokens id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cli_access_tokens ALTER COLUMN id SET DEFAULT nextval('public.cli_access_tokens_id_seq'::regclass);


--
-- Name: cli_device_authorizations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cli_device_authorizations ALTER COLUMN id SET DEFAULT nextval('public.cli_device_authorizations_id_seq'::regclass);


--
-- Name: email_notification_deliveries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_notification_deliveries ALTER COLUMN id SET DEFAULT nextval('public.email_notification_deliveries_id_seq'::regclass);


--
-- Name: error_group_external_links id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_group_external_links ALTER COLUMN id SET DEFAULT nextval('public.error_group_external_links_id_seq'::regclass);


--
-- Name: error_groups id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_groups ALTER COLUMN id SET DEFAULT nextval('public.error_groups_id_seq'::regclass);


--
-- Name: error_occurrences id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_occurrences ALTER COLUMN id SET DEFAULT nextval('public.error_occurrences_id_seq'::regclass);


--
-- Name: evidence_access_audits id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_access_audits ALTER COLUMN id SET DEFAULT nextval('public.evidence_access_audits_id_seq'::regclass);


--
-- Name: github_installations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.github_installations ALTER COLUMN id SET DEFAULT nextval('public.github_installations_id_seq'::regclass);


--
-- Name: github_repositories id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.github_repositories ALTER COLUMN id SET DEFAULT nextval('public.github_repositories_id_seq'::regclass);


--
-- Name: ingest_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events ALTER COLUMN id SET DEFAULT nextval('public.ingest_events_id_seq'::regclass);


--
-- Name: installation_steps id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.installation_steps ALTER COLUMN id SET DEFAULT nextval('public.installation_steps_id_seq'::regclass);


--
-- Name: installations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.installations ALTER COLUMN id SET DEFAULT nextval('public.installations_id_seq'::regclass);


--
-- Name: instance_setting_changes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_setting_changes ALTER COLUMN id SET DEFAULT nextval('public.instance_setting_changes_id_seq'::regclass);


--
-- Name: instance_setting_drafts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_setting_drafts ALTER COLUMN id SET DEFAULT nextval('public.instance_setting_drafts_id_seq'::regclass);


--
-- Name: instance_setting_previous_values id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_setting_previous_values ALTER COLUMN id SET DEFAULT nextval('public.instance_setting_previous_values_id_seq'::regclass);


--
-- Name: instance_settings id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_settings ALTER COLUMN id SET DEFAULT nextval('public.instance_settings_id_seq'::regclass);


--
-- Name: mobile_event_enrichments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mobile_event_enrichments ALTER COLUMN id SET DEFAULT nextval('public.mobile_event_enrichments_id_seq'::regclass);


--
-- Name: mobile_ingest_tokens id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mobile_ingest_tokens ALTER COLUMN id SET DEFAULT nextval('public.mobile_ingest_tokens_id_seq'::regclass);


--
-- Name: notification_evaluations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_evaluations ALTER COLUMN id SET DEFAULT nextval('public.notification_evaluations_id_seq'::regclass);


--
-- Name: notification_intents id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_intents ALTER COLUMN id SET DEFAULT nextval('public.notification_intents_id_seq'::regclass);


--
-- Name: project_deployments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_deployments ALTER COLUMN id SET DEFAULT nextval('public.project_deployments_id_seq'::regclass);


--
-- Name: project_github_installations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_github_installations ALTER COLUMN id SET DEFAULT nextval('public.project_github_installations_id_seq'::regclass);


--
-- Name: project_integration_settings id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_integration_settings ALTER COLUMN id SET DEFAULT nextval('public.project_integration_settings_id_seq'::regclass);


--
-- Name: project_link_audits id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_link_audits ALTER COLUMN id SET DEFAULT nextval('public.project_link_audits_id_seq'::regclass);


--
-- Name: project_links id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_links ALTER COLUMN id SET DEFAULT nextval('public.project_links_id_seq'::regclass);


--
-- Name: project_memberships id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_memberships ALTER COLUMN id SET DEFAULT nextval('public.project_memberships_id_seq'::regclass);


--
-- Name: project_notification_preferences id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_notification_preferences ALTER COLUMN id SET DEFAULT nextval('public.project_notification_preferences_id_seq'::regclass);


--
-- Name: project_purge_steps id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_purge_steps ALTER COLUMN id SET DEFAULT nextval('public.project_purge_steps_id_seq'::regclass);


--
-- Name: project_purges id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_purges ALTER COLUMN id SET DEFAULT nextval('public.project_purges_id_seq'::regclass);


--
-- Name: project_retention_policies id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_retention_policies ALTER COLUMN id SET DEFAULT nextval('public.project_retention_policies_id_seq'::regclass);


--
-- Name: project_retention_runs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_retention_runs ALTER COLUMN id SET DEFAULT nextval('public.project_retention_runs_id_seq'::regclass);


--
-- Name: project_setup_steps id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_setup_steps ALTER COLUMN id SET DEFAULT nextval('public.project_setup_steps_id_seq'::regclass);


--
-- Name: project_source_repositories id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_source_repositories ALTER COLUMN id SET DEFAULT nextval('public.project_source_repositories_id_seq'::regclass);


--
-- Name: projects id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects ALTER COLUMN id SET DEFAULT nextval('public.projects_id_seq'::regclass);


--
-- Name: telemetry_archive_objects id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_archive_objects ALTER COLUMN id SET DEFAULT nextval('public.telemetry_archive_objects_id_seq'::regclass);


--
-- Name: telemetry_archives id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_archives ALTER COLUMN id SET DEFAULT nextval('public.telemetry_archives_id_seq'::regclass);


--
-- Name: telemetry_deliveries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_deliveries ALTER COLUMN id SET DEFAULT nextval('public.telemetry_deliveries_id_seq'::regclass);


--
-- Name: telemetry_idempotency_keys id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_idempotency_keys ALTER COLUMN id SET DEFAULT nextval('public.telemetry_idempotency_keys_id_seq'::regclass);


--
-- Name: telemetry_outbox_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_outbox_events ALTER COLUMN id SET DEFAULT nextval('public.telemetry_outbox_events_id_seq'::regclass);


--
-- Name: telemetry_projection_batches id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_projection_batches ALTER COLUMN id SET DEFAULT nextval('public.telemetry_projection_batches_id_seq'::regclass);


--
-- Name: telemetry_projection_watermarks id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_projection_watermarks ALTER COLUMN id SET DEFAULT nextval('public.telemetry_projection_watermarks_id_seq'::regclass);


--
-- Name: telemetry_store_generations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_store_generations ALTER COLUMN id SET DEFAULT nextval('public.telemetry_store_generations_id_seq'::regclass);


--
-- Name: trace_spans id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trace_spans ALTER COLUMN id SET DEFAULT nextval('public.trace_spans_id_seq'::regclass);


--
-- Name: user_notification_dismissals id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_notification_dismissals ALTER COLUMN id SET DEFAULT nextval('public.user_notification_dismissals_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: android_mapping_files android_mapping_files_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.android_mapping_files
    ADD CONSTRAINT android_mapping_files_pkey PRIMARY KEY (id);


--
-- Name: api_keys api_keys_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT api_keys_pkey PRIMARY KEY (id);


--
-- Name: apple_symbol_artifacts apple_symbol_artifacts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.apple_symbol_artifacts
    ADD CONSTRAINT apple_symbol_artifacts_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: check_in_monitors check_in_monitors_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_in_monitors
    ADD CONSTRAINT check_in_monitors_pkey PRIMARY KEY (id);


--
-- Name: cli_access_tokens cli_access_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cli_access_tokens
    ADD CONSTRAINT cli_access_tokens_pkey PRIMARY KEY (id);


--
-- Name: cli_device_authorizations cli_device_authorizations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cli_device_authorizations
    ADD CONSTRAINT cli_device_authorizations_pkey PRIMARY KEY (id);


--
-- Name: email_notification_deliveries email_notification_deliveries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_notification_deliveries
    ADD CONSTRAINT email_notification_deliveries_pkey PRIMARY KEY (id);


--
-- Name: error_group_external_links error_group_external_links_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_group_external_links
    ADD CONSTRAINT error_group_external_links_pkey PRIMARY KEY (id);


--
-- Name: error_groups error_groups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_groups
    ADD CONSTRAINT error_groups_pkey PRIMARY KEY (id);


--
-- Name: error_occurrences error_occurrences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_occurrences
    ADD CONSTRAINT error_occurrences_pkey PRIMARY KEY (id);


--
-- Name: evidence_access_audits evidence_access_audits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_access_audits
    ADD CONSTRAINT evidence_access_audits_pkey PRIMARY KEY (id);


--
-- Name: github_installations github_installations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.github_installations
    ADD CONSTRAINT github_installations_pkey PRIMARY KEY (id);


--
-- Name: github_repositories github_repositories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.github_repositories
    ADD CONSTRAINT github_repositories_pkey PRIMARY KEY (id);


--
-- Name: ingest_events ingest_events_partitioned_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events
    ADD CONSTRAINT ingest_events_partitioned_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_02 ingest_events_partitioned_2026_02_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2026_02
    ADD CONSTRAINT ingest_events_partitioned_2026_02_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_03 ingest_events_partitioned_2026_03_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2026_03
    ADD CONSTRAINT ingest_events_partitioned_2026_03_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_04 ingest_events_partitioned_2026_04_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2026_04
    ADD CONSTRAINT ingest_events_partitioned_2026_04_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_05 ingest_events_partitioned_2026_05_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2026_05
    ADD CONSTRAINT ingest_events_partitioned_2026_05_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_06 ingest_events_partitioned_2026_06_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2026_06
    ADD CONSTRAINT ingest_events_partitioned_2026_06_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_07 ingest_events_partitioned_2026_07_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2026_07
    ADD CONSTRAINT ingest_events_partitioned_2026_07_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_08 ingest_events_partitioned_2026_08_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2026_08
    ADD CONSTRAINT ingest_events_partitioned_2026_08_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_09 ingest_events_partitioned_2026_09_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2026_09
    ADD CONSTRAINT ingest_events_partitioned_2026_09_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_10 ingest_events_partitioned_2026_10_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2026_10
    ADD CONSTRAINT ingest_events_partitioned_2026_10_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_11 ingest_events_partitioned_2026_11_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2026_11
    ADD CONSTRAINT ingest_events_partitioned_2026_11_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_12 ingest_events_partitioned_2026_12_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2026_12
    ADD CONSTRAINT ingest_events_partitioned_2026_12_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_01 ingest_events_partitioned_2027_01_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2027_01
    ADD CONSTRAINT ingest_events_partitioned_2027_01_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_02 ingest_events_partitioned_2027_02_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2027_02
    ADD CONSTRAINT ingest_events_partitioned_2027_02_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_03 ingest_events_partitioned_2027_03_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2027_03
    ADD CONSTRAINT ingest_events_partitioned_2027_03_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_04 ingest_events_partitioned_2027_04_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2027_04
    ADD CONSTRAINT ingest_events_partitioned_2027_04_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_05 ingest_events_partitioned_2027_05_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2027_05
    ADD CONSTRAINT ingest_events_partitioned_2027_05_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_06 ingest_events_partitioned_2027_06_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_2027_06
    ADD CONSTRAINT ingest_events_partitioned_2027_06_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_partitioned_default ingest_events_partitioned_default_id_occurred_at_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_partitioned_default
    ADD CONSTRAINT ingest_events_partitioned_default_id_occurred_at_key UNIQUE (id, occurred_at);


--
-- Name: ingest_events_unpartitioned_backup ingest_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_unpartitioned_backup
    ADD CONSTRAINT ingest_events_pkey PRIMARY KEY (id);


--
-- Name: installation_steps installation_steps_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.installation_steps
    ADD CONSTRAINT installation_steps_pkey PRIMARY KEY (id);


--
-- Name: installations installations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.installations
    ADD CONSTRAINT installations_pkey PRIMARY KEY (id);


--
-- Name: instance_setting_changes instance_setting_changes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_setting_changes
    ADD CONSTRAINT instance_setting_changes_pkey PRIMARY KEY (id);


--
-- Name: instance_setting_drafts instance_setting_drafts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_setting_drafts
    ADD CONSTRAINT instance_setting_drafts_pkey PRIMARY KEY (id);


--
-- Name: instance_setting_previous_values instance_setting_previous_values_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_setting_previous_values
    ADD CONSTRAINT instance_setting_previous_values_pkey PRIMARY KEY (id);


--
-- Name: instance_settings instance_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_settings
    ADD CONSTRAINT instance_settings_pkey PRIMARY KEY (id);


--
-- Name: mobile_event_enrichments mobile_event_enrichments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mobile_event_enrichments
    ADD CONSTRAINT mobile_event_enrichments_pkey PRIMARY KEY (id);


--
-- Name: mobile_ingest_tokens mobile_ingest_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mobile_ingest_tokens
    ADD CONSTRAINT mobile_ingest_tokens_pkey PRIMARY KEY (id);


--
-- Name: notification_evaluations notification_evaluations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_evaluations
    ADD CONSTRAINT notification_evaluations_pkey PRIMARY KEY (id);


--
-- Name: notification_intents notification_intents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_intents
    ADD CONSTRAINT notification_intents_pkey PRIMARY KEY (id);


--
-- Name: project_deployments project_deployments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_deployments
    ADD CONSTRAINT project_deployments_pkey PRIMARY KEY (id);


--
-- Name: project_github_installations project_github_installations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_github_installations
    ADD CONSTRAINT project_github_installations_pkey PRIMARY KEY (id);


--
-- Name: project_integration_settings project_integration_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_integration_settings
    ADD CONSTRAINT project_integration_settings_pkey PRIMARY KEY (id);


--
-- Name: project_link_audits project_link_audits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_link_audits
    ADD CONSTRAINT project_link_audits_pkey PRIMARY KEY (id);


--
-- Name: project_links project_links_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_links
    ADD CONSTRAINT project_links_pkey PRIMARY KEY (id);


--
-- Name: project_memberships project_memberships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_memberships
    ADD CONSTRAINT project_memberships_pkey PRIMARY KEY (id);


--
-- Name: project_notification_preferences project_notification_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_notification_preferences
    ADD CONSTRAINT project_notification_preferences_pkey PRIMARY KEY (id);


--
-- Name: project_purge_steps project_purge_steps_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_purge_steps
    ADD CONSTRAINT project_purge_steps_pkey PRIMARY KEY (id);


--
-- Name: project_purges project_purges_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_purges
    ADD CONSTRAINT project_purges_pkey PRIMARY KEY (id);


--
-- Name: project_retention_policies project_retention_policies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_retention_policies
    ADD CONSTRAINT project_retention_policies_pkey PRIMARY KEY (id);


--
-- Name: project_retention_runs project_retention_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_retention_runs
    ADD CONSTRAINT project_retention_runs_pkey PRIMARY KEY (id);


--
-- Name: project_setup_steps project_setup_steps_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_setup_steps
    ADD CONSTRAINT project_setup_steps_pkey PRIMARY KEY (id);


--
-- Name: project_source_repositories project_source_repositories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_source_repositories
    ADD CONSTRAINT project_source_repositories_pkey PRIMARY KEY (id);


--
-- Name: projects projects_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT projects_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: telemetry_archive_objects telemetry_archive_objects_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_archive_objects
    ADD CONSTRAINT telemetry_archive_objects_pkey PRIMARY KEY (id);


--
-- Name: telemetry_archives telemetry_archives_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_archives
    ADD CONSTRAINT telemetry_archives_pkey PRIMARY KEY (id);


--
-- Name: telemetry_deliveries telemetry_deliveries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_deliveries
    ADD CONSTRAINT telemetry_deliveries_pkey PRIMARY KEY (id);


--
-- Name: telemetry_idempotency_keys telemetry_idempotency_keys_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_idempotency_keys
    ADD CONSTRAINT telemetry_idempotency_keys_pkey PRIMARY KEY (id);


--
-- Name: telemetry_outbox_events telemetry_outbox_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_outbox_events
    ADD CONSTRAINT telemetry_outbox_events_pkey PRIMARY KEY (id);


--
-- Name: telemetry_projection_batches telemetry_projection_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_projection_batches
    ADD CONSTRAINT telemetry_projection_batches_pkey PRIMARY KEY (id);


--
-- Name: telemetry_projection_watermarks telemetry_projection_watermarks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_projection_watermarks
    ADD CONSTRAINT telemetry_projection_watermarks_pkey PRIMARY KEY (id);


--
-- Name: telemetry_store_generations telemetry_store_generations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_store_generations
    ADD CONSTRAINT telemetry_store_generations_pkey PRIMARY KEY (id);


--
-- Name: trace_spans trace_spans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trace_spans
    ADD CONSTRAINT trace_spans_pkey PRIMARY KEY (id);


--
-- Name: user_notification_dismissals user_notification_dismissals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_notification_dismissals
    ADD CONSTRAINT user_notification_dismissals_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: idx_android_mappings_release_identity; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_android_mappings_release_identity ON public.android_mapping_files USING btree (project_id, package_name, version_code);


--
-- Name: idx_api_keys_project_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_api_keys_project_created_at ON public.api_keys USING btree (project_id, created_at DESC);


--
-- Name: idx_api_keys_project_updated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_api_keys_project_updated_at ON public.api_keys USING btree (project_id, updated_at DESC);


--
-- Name: idx_apple_symbols_build_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_apple_symbols_build_status ON public.apple_symbol_artifacts USING btree (project_id, version_code, status);


--
-- Name: idx_apple_symbols_identity_checksum; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_apple_symbols_identity_checksum ON public.apple_symbol_artifacts USING btree (project_id, binary_uuid, architecture, checksum_sha256);


--
-- Name: idx_apple_symbols_project_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_apple_symbols_project_created ON public.apple_symbol_artifacts USING btree (project_id, created_at DESC, id DESC);


--
-- Name: idx_apple_symbols_status_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_apple_symbols_status_created ON public.apple_symbol_artifacts USING btree (project_id, status, created_at);


--
-- Name: idx_archive_objects_cleanup_progress; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_archive_objects_cleanup_progress ON public.telemetry_archive_objects USING btree (telemetry_archive_id, source_cleanup_status, sequence);


--
-- Name: idx_archive_objects_storage_generation; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_archive_objects_storage_generation ON public.telemetry_archive_objects USING btree (storage_generation);


--
-- Name: idx_check_in_monitors_last_event_partition_ref; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_check_in_monitors_last_event_partition_ref ON public.check_in_monitors USING btree (last_event_id, last_event_occurred_at) WHERE (last_event_id IS NOT NULL);


--
-- Name: idx_check_in_monitors_project_updated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_check_in_monitors_project_updated_at ON public.check_in_monitors USING btree (project_id, updated_at DESC);


--
-- Name: idx_check_in_monitors_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_check_in_monitors_uniqueness ON public.check_in_monitors USING btree (project_id, slug, environment);


--
-- Name: idx_cli_deployments_project_time_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cli_deployments_project_time_uuid ON public.project_deployments USING btree (project_id, COALESCE(deployed_at, created_at) DESC, uuid DESC);


--
-- Name: idx_cli_entry_traces_project_millis_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cli_entry_traces_project_millis_uuid ON public.trace_spans USING btree (project_id, date_trunc('milliseconds'::text, started_at) DESC, uuid DESC) WHERE ((kind)::text = ANY (ARRAY[('server'::character varying)::text, ('browser'::character varying)::text]));


--
-- Name: idx_cli_monitors_project_updated_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cli_monitors_project_updated_uuid ON public.check_in_monitors USING btree (project_id, updated_at DESC, uuid DESC);


--
-- Name: idx_cli_root_traces_project_started_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_cli_root_traces_project_started_uuid ON public.trace_spans USING btree (project_id, started_at DESC, uuid DESC) WHERE (((kind)::text = ANY (ARRAY[('server'::character varying)::text, ('browser'::character varying)::text])) AND ((parent_span_id IS NULL) OR ((parent_span_id)::text = ''::text)));


--
-- Name: idx_deployments_lane_recency; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deployments_lane_recency ON public.project_deployments USING btree (project_id, repository_full_name, environment, COALESCE(deployed_at, updated_at) DESC, id DESC) WHERE (deployed_at IS NOT NULL);


--
-- Name: idx_deployments_lane_undated; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deployments_lane_undated ON public.project_deployments USING btree (project_id, repository_full_name, environment, COALESCE(deployed_at, updated_at) DESC, id DESC) WHERE (deployed_at IS NULL);


--
-- Name: idx_email_deliveries_digest_lookup; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_email_deliveries_digest_lookup ON public.email_notification_deliveries USING btree (user_id, project_id, notification_kind, period_start_at);


--
-- Name: idx_email_deliveries_status_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_email_deliveries_status_created_at ON public.email_notification_deliveries USING btree (status, created_at);


--
-- Name: idx_error_groups_assignee_status_last_seen; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_assignee_status_last_seen ON public.error_groups USING btree (assigned_user_id, status, last_seen_at DESC);


--
-- Name: idx_error_groups_latest_event_partition_ref; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_latest_event_partition_ref ON public.error_groups USING btree (latest_event_id, latest_event_occurred_at) WHERE (latest_event_id IS NOT NULL);


--
-- Name: idx_error_groups_lower_fingerprint_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_lower_fingerprint_trgm ON public.error_groups USING gin (lower((fingerprint)::text) public.gin_trgm_ops);


--
-- Name: idx_error_groups_lower_stage_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_lower_stage_trgm ON public.error_groups USING gin (lower((stage)::text) public.gin_trgm_ops);


--
-- Name: idx_error_groups_lower_subtitle_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_lower_subtitle_trgm ON public.error_groups USING gin (lower((COALESCE(subtitle, ''::character varying))::text) public.gin_trgm_ops);


--
-- Name: idx_error_groups_lower_title_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_lower_title_trgm ON public.error_groups USING gin (lower((title)::text) public.gin_trgm_ops);


--
-- Name: idx_error_groups_project_assignee_seen_cursor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_project_assignee_seen_cursor ON public.error_groups USING btree (project_id, assigned_user_id, status, last_seen_at DESC, id DESC);


--
-- Name: idx_error_groups_project_assignee_status_last_seen; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_project_assignee_status_last_seen ON public.error_groups USING btree (project_id, assigned_user_id, status, last_seen_at DESC);


--
-- Name: idx_error_groups_project_retention; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_project_retention ON public.error_groups USING btree (project_id, status, last_seen_at, id);


--
-- Name: idx_error_groups_project_status_assignee_last_seen; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_project_status_assignee_last_seen ON public.error_groups USING btree (project_id, status, assigned_user_id, last_seen_at DESC);


--
-- Name: idx_error_groups_project_status_first_seen; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_project_status_first_seen ON public.error_groups USING btree (project_id, status, first_seen_at DESC);


--
-- Name: idx_error_groups_project_status_last_seen; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_project_status_last_seen ON public.error_groups USING btree (project_id, status, last_seen_at DESC);


--
-- Name: idx_error_groups_project_updated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_groups_project_updated_at ON public.error_groups USING btree (project_id, updated_at DESC);


--
-- Name: idx_error_occurrences_cursor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_occurrences_cursor ON public.error_occurrences USING btree (error_group_id, occurred_at, id);


--
-- Name: idx_error_occurrences_event_partition_ref; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_occurrences_event_partition_ref ON public.error_occurrences USING btree (ingest_event_id, ingest_event_occurred_at);


--
-- Name: idx_error_occurrences_group_received; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_error_occurrences_group_received ON public.error_occurrences USING btree (error_group_id, created_at DESC, id DESC);


--
-- Name: idx_evidence_access_event_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_evidence_access_event_created ON public.evidence_access_audits USING btree (project_id, ingest_event_uuid, created_at);


--
-- Name: idx_evidence_access_project_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_evidence_access_project_created ON public.evidence_access_audits USING btree (project_id, created_at);


--
-- Name: idx_ie_cli_created_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_uuid ON ONLY public.ingest_events USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2026_02; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2026_02 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2026_03; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2026_03 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2026_04; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2026_04 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2026_05; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2026_05 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2026_06; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2026_06 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2026_07; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2026_07 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2026_08; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2026_08 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2026_09; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2026_09 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2026_10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2026_10 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2026_11; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2026_11 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2026_12; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2026_12 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2027_01; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2027_01 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2027_02; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2027_02 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2027_03; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2027_03 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2027_04; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2027_04 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2027_05; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2027_05 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_2027_06; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_2027_06 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_created_default; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_created_default ON public.ingest_events_partitioned_default USING btree (project_id, created_at, uuid);


--
-- Name: idx_ie_cli_error_level_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_occurred ON ONLY public.ingest_events USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2026_02; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2026_02 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2026_03; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2026_03 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2026_04; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2026_04 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2026_05; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2026_05 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2026_06; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2026_06 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2026_07; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2026_07 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2026_08; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2026_08 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2026_09; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2026_09 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2026_10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2026_10 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2026_11; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2026_11 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2026_12; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2026_12 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2027_01; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2027_01 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2027_02; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2027_02 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2027_03; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2027_03 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2027_04; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2027_04 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2027_05; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2027_05 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_2027_06; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_2027_06 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_error_level_default; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_error_level_default ON public.ingest_events_partitioned_default USING btree (project_id, occurred_at DESC, uuid DESC) WHERE (((level)::text = 'error'::text) OR ((level)::text = 'fatal'::text));


--
-- Name: idx_ie_cli_occurred_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occurred_uuid ON ONLY public.ingest_events USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2026_02; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2026_02 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2026_03; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2026_03 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2026_04; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2026_04 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2026_05; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2026_05 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2026_06; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2026_06 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2026_07; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2026_07 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2026_08; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2026_08 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2026_09; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2026_09 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2026_10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2026_10 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2026_11; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2026_11 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2026_12; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2026_12 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2027_01; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2027_01 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2027_02; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2027_02 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2027_03; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2027_03 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2027_04; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2027_04 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2027_05; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2027_05 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_2027_06; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_2027_06 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ie_cli_occ_default; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_cli_occ_default ON public.ingest_events_partitioned_default USING btree (project_id, occurred_at DESC, uuid DESC);


--
-- Name: idx_ingest_events_project_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_uuid ON ONLY public.ingest_events USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2026_02; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2026_02 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2026_03; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2026_03 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2026_04; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2026_04 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2026_05; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2026_05 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2026_06; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2026_06 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2026_07; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2026_07 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2026_08; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2026_08 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2026_09; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2026_09 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2026_10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2026_10 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2026_11; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2026_11 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2026_12; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2026_12 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2027_01; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2027_01 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2027_02; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2027_02 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2027_03; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2027_03 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2027_04; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2027_04 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2027_05; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2027_05 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_2027_06; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_2027_06 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, uuid);


--
-- Name: idx_ie_project_uuid_default; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_project_uuid_default ON public.ingest_events_partitioned_default USING btree (project_id, uuid);


--
-- Name: idx_ingest_events_release_health_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_release_health_occurred ON ONLY public.ingest_events USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2026_02; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2026_02 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2026_03; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2026_03 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2026_04; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2026_04 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2026_05; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2026_05 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2026_06; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2026_06 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2026_07; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2026_07 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2026_08; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2026_08 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2026_09; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2026_09 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2026_10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2026_10 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2026_11; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2026_11 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2026_12; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2026_12 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2027_01; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2027_01 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2027_02; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2027_02 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2027_03; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2027_03 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2027_04; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2027_04 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2027_05; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2027_05 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_2027_06; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_2027_06 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ie_release_health_default; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ie_release_health_default ON public.ingest_events_partitioned_default USING btree (project_id, occurred_at DESC, ((context ->> 'release'::text))) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ingest_events_activity_env_cursor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_activity_env_cursor ON public.ingest_events_unpartitioned_backup USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: idx_ingest_events_activity_release_cursor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_activity_release_cursor ON public.ingest_events_unpartitioned_backup USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: idx_ingest_events_cf_pages_deployment_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_cf_pages_deployment_occurred ON public.ingest_events_unpartitioned_backup USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: idx_ingest_events_context_path_ops; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_context_path_ops ON public.ingest_events_unpartitioned_backup USING gin (context jsonb_path_ops);


--
-- Name: idx_ingest_events_part_activity_cursor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_activity_cursor ON ONLY public.ingest_events USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: idx_ingest_events_part_activity_env_cursor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_activity_env_cursor ON ONLY public.ingest_events USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: idx_ingest_events_part_activity_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_activity_occurred ON ONLY public.ingest_events USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: idx_ingest_events_part_activity_release_cursor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_activity_release_cursor ON ONLY public.ingest_events USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: idx_ingest_events_part_cf_pages_deployment; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_cf_pages_deployment ON ONLY public.ingest_events USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: idx_ingest_events_part_context_path_ops; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_context_path_ops ON ONLY public.ingest_events USING gin (context jsonb_path_ops);


--
-- Name: idx_ingest_events_part_db_query_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_db_query_occurred ON ONLY public.ingest_events USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: idx_ingest_events_part_environment_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_environment_occurred ON ONLY public.ingest_events USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: idx_ingest_events_part_metric_message; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_metric_message ON ONLY public.ingest_events USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: idx_ingest_events_part_occurred_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_occurred_type ON ONLY public.ingest_events USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: idx_ingest_events_part_platform_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_platform_occurred ON ONLY public.ingest_events USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: idx_ingest_events_part_release_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_release_occurred ON ONLY public.ingest_events USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ingest_events_part_retention_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_retention_created ON ONLY public.ingest_events USING btree (created_at, id);


--
-- Name: idx_ingest_events_part_service_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_service_occurred ON ONLY public.ingest_events USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: idx_ingest_events_part_transactions; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_transactions ON ONLY public.ingest_events USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: idx_ingest_events_part_type_retention; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_type_retention ON ONLY public.ingest_events USING btree (project_id, event_type, occurred_at, id);


--
-- Name: idx_ingest_events_part_updated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_part_updated_at ON ONLY public.ingest_events USING btree (project_id, updated_at DESC);


--
-- Name: idx_ingest_events_project_activity_cursor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_activity_cursor ON public.ingest_events_unpartitioned_backup USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: idx_ingest_events_project_activity_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_activity_occurred ON public.ingest_events_unpartitioned_backup USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: idx_ingest_events_project_db_query_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_db_query_occurred ON public.ingest_events_unpartitioned_backup USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: idx_ingest_events_project_environment_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_environment_occurred ON public.ingest_events_unpartitioned_backup USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: idx_ingest_events_project_metric_message_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_metric_message_occurred ON public.ingest_events_unpartitioned_backup USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: idx_ingest_events_project_occurred_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_occurred_type ON public.ingest_events_unpartitioned_backup USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: idx_ingest_events_project_platform_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_platform_occurred ON public.ingest_events_unpartitioned_backup USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: idx_ingest_events_project_release_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_release_occurred ON public.ingest_events_unpartitioned_backup USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: idx_ingest_events_project_service_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_service_occurred ON public.ingest_events_unpartitioned_backup USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: idx_ingest_events_project_transactions_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_transactions_occurred ON public.ingest_events_unpartitioned_backup USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: idx_ingest_events_project_type_retention; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_type_retention ON public.ingest_events_unpartitioned_backup USING btree (project_id, event_type, occurred_at, id);


--
-- Name: idx_ingest_events_project_updated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_project_updated_at ON public.ingest_events_unpartitioned_backup USING btree (project_id, updated_at DESC);


--
-- Name: idx_ingest_events_retention_created_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_ingest_events_retention_created_id ON public.ingest_events_unpartitioned_backup USING btree (created_at, id);


--
-- Name: idx_mobile_enrichments_artifact; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mobile_enrichments_artifact ON public.mobile_event_enrichments USING btree (project_id, artifact_uuid);


--
-- Name: idx_mobile_enrichments_event_kind; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_mobile_enrichments_event_kind ON public.mobile_event_enrichments USING btree (project_id, event_uuid, kind);


--
-- Name: idx_mobile_enrichments_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_mobile_enrichments_status ON public.mobile_event_enrichments USING btree (project_id, platform, kind, status);


--
-- Name: idx_on_enabled_last_imported_at_ae810e9f88; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_on_enabled_last_imported_at_ae810e9f88 ON public.project_integration_settings USING btree (enabled, last_imported_at);


--
-- Name: idx_on_error_group_id_installation_hash_65876378ac; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_on_error_group_id_installation_hash_65876378ac ON public.error_occurrences USING btree (error_group_id, installation_hash);


--
-- Name: idx_on_project_id_provider_full_name_6dea472798; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_project_id_provider_full_name_6dea472798 ON public.project_source_repositories USING btree (project_id, provider, full_name);


--
-- Name: idx_on_project_id_provider_link_type_d4cae99367; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_on_project_id_provider_link_type_d4cae99367 ON public.error_group_external_links USING btree (project_id, provider, link_type);


--
-- Name: idx_on_project_id_release_environment_84f39b9a75; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_on_project_id_release_environment_84f39b9a75 ON public.project_deployments USING btree (project_id, release, environment);


--
-- Name: idx_on_store_kind_last_seen_at_272faf8dab; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_on_store_kind_last_seen_at_272faf8dab ON public.telemetry_store_generations USING btree (store_kind, last_seen_at);


--
-- Name: idx_project_github_installations_project_installation; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_project_github_installations_project_installation ON public.project_github_installations USING btree (project_id, github_installation_id);


--
-- Name: idx_project_integrations_provider_enabled_imported; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_project_integrations_provider_enabled_imported ON public.project_integration_settings USING btree (provider, enabled, last_imported_at);


--
-- Name: idx_project_memberships_user_project; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_project_memberships_user_project ON public.project_memberships USING btree (user_id, project_id);


--
-- Name: idx_project_notification_preferences_digest_due; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_project_notification_preferences_digest_due ON public.project_notification_preferences USING btree (digest_frequency, digest_send_hour);


--
-- Name: idx_project_notification_preferences_monitors; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_project_notification_preferences_monitors ON public.project_notification_preferences USING btree (project_id, monitor_alerts_enabled);


--
-- Name: idx_project_notification_preferences_regression; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_project_notification_preferences_regression ON public.project_notification_preferences USING btree (project_id, regression_enabled);


--
-- Name: idx_project_notification_preferences_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_project_notification_preferences_uniqueness ON public.project_notification_preferences USING btree (project_id, user_id);


--
-- Name: idx_project_purge_steps_ledger_position; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_project_purge_steps_ledger_position ON public.project_purge_steps USING btree (project_purge_id, "position");


--
-- Name: idx_project_purge_steps_ledger_store; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_project_purge_steps_ledger_store ON public.project_purge_steps USING btree (project_purge_id, store_name);


--
-- Name: idx_project_purge_steps_status_updated; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_project_purge_steps_status_updated ON public.project_purge_steps USING btree (status, updated_at);


--
-- Name: idx_projects_user_archived_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_projects_user_archived_at ON public.projects USING btree (user_id, archived_at);


--
-- Name: idx_projects_user_archived_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_projects_user_archived_created_at ON public.projects USING btree (user_id, archived_at, created_at DESC);


--
-- Name: idx_projects_user_archived_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_projects_user_archived_name ON public.projects USING btree (user_id, archived_at, name);


--
-- Name: idx_request_entries_project_started_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_request_entries_project_started_uuid ON public.trace_spans USING btree (project_id, started_at DESC, uuid DESC) WHERE ((kind)::text = ANY (ARRAY[('server'::character varying)::text, ('browser'::character varying)::text]));


--
-- Name: idx_retention_runs_one_active_project; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_retention_runs_one_active_project ON public.project_retention_runs USING btree (project_id) WHERE ((dry_run = false) AND ((status)::text = ANY (ARRAY[('queued'::character varying)::text, ('running'::character varying)::text, ('waiting'::character varying)::text, ('retrying'::character varying)::text])));


--
-- Name: idx_retention_runs_project_status_schedule; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_retention_runs_project_status_schedule ON public.project_retention_runs USING btree (project_id, status, scheduled_for);


--
-- Name: idx_retention_runs_status_available; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_retention_runs_status_available ON public.project_retention_runs USING btree (status, available_at);


--
-- Name: idx_retention_runs_status_heartbeat; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_retention_runs_status_heartbeat ON public.project_retention_runs USING btree (status, heartbeat_at);


--
-- Name: idx_telemetry_archive_objects_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_telemetry_archive_objects_key ON public.telemetry_archive_objects USING btree (object_key);


--
-- Name: idx_telemetry_archive_objects_manifest_sequence; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_telemetry_archive_objects_manifest_sequence ON public.telemetry_archive_objects USING btree (telemetry_archive_id, sequence);


--
-- Name: idx_telemetry_archive_objects_manifest_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_archive_objects_manifest_status ON public.telemetry_archive_objects USING btree (telemetry_archive_id, status);


--
-- Name: idx_telemetry_archives_project_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_archives_project_created_at ON public.telemetry_archives USING btree (project_id, created_at DESC);


--
-- Name: idx_telemetry_archives_project_scope_status_before; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_archives_project_scope_status_before ON public.telemetry_archives USING btree (project_id, scope, status, before_at DESC);


--
-- Name: idx_telemetry_archives_source_cleanup; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_archives_source_cleanup ON public.telemetry_archives USING btree (project_id, status, source_deleted_at);


--
-- Name: idx_telemetry_deliveries_active_group; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_deliveries_active_group ON public.telemetry_deliveries USING btree (project_id, destination, available_at, id) WHERE (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('retrying'::character varying)::text, ('processing'::character varying)::text])) AND (attempts < 8) AND (batch_key IS NULL));


--
-- Name: idx_telemetry_deliveries_active_order; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_deliveries_active_order ON public.telemetry_deliveries USING btree (available_at, id) WHERE (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('retrying'::character varying)::text, ('processing'::character varying)::text])) AND (attempts < 8));


--
-- Name: idx_telemetry_deliveries_due; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_deliveries_due ON public.telemetry_deliveries USING btree (status, available_at, id);


--
-- Name: idx_telemetry_deliveries_intent; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_telemetry_deliveries_intent ON public.telemetry_deliveries USING btree (telemetry_outbox_event_id, destination);


--
-- Name: idx_telemetry_deliveries_project_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_deliveries_project_status ON public.telemetry_deliveries USING btree (project_id, destination, status);


--
-- Name: idx_telemetry_deliveries_stale_leases; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_deliveries_stale_leases ON public.telemetry_deliveries USING btree (status, lease_expires_at);


--
-- Name: idx_telemetry_idempotency_project_client; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_telemetry_idempotency_project_client ON public.telemetry_idempotency_keys USING btree (project_id, client_identifier);


--
-- Name: idx_telemetry_idempotency_record; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_idempotency_record ON public.telemetry_idempotency_keys USING btree (record_type, record_id, recorded_at);


--
-- Name: idx_telemetry_keys_source_retired; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_keys_source_retired ON public.telemetry_idempotency_keys USING btree (project_id, source_retired_at) WHERE (source_retired_at IS NOT NULL);


--
-- Name: idx_telemetry_outbox_idempotency; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_telemetry_outbox_idempotency ON public.telemetry_outbox_events USING btree (telemetry_idempotency_key_id);


--
-- Name: idx_telemetry_outbox_project_signal_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_outbox_project_signal_time ON public.telemetry_outbox_events USING btree (project_id, signal, recorded_at);


--
-- Name: idx_telemetry_outbox_record; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_outbox_record ON public.telemetry_outbox_events USING btree (record_type, record_id, recorded_at);


--
-- Name: idx_telemetry_projection_batches_identity; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_telemetry_projection_batches_identity ON public.telemetry_projection_batches USING btree (project_id, destination, batch_key);


--
-- Name: idx_telemetry_store_generations_logical_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_telemetry_store_generations_logical_key ON public.telemetry_store_generations USING btree (store_kind, generation_id);


--
-- Name: idx_telemetry_watermarks_bucket; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_telemetry_watermarks_bucket ON public.telemetry_projection_watermarks USING btree (project_id, signal, destination, bucket_start_at);


--
-- Name: idx_telemetry_watermarks_destination_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_telemetry_watermarks_destination_time ON public.telemetry_projection_watermarks USING btree (destination, bucket_start_at);


--
-- Name: idx_trace_spans_project_retention; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_trace_spans_project_retention ON public.trace_spans USING btree (project_id, started_at, id);


--
-- Name: idx_trace_spans_project_root_duration; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_trace_spans_project_root_duration ON public.trace_spans USING btree (project_id, duration_ms DESC, started_at DESC) WHERE (((kind)::text = ANY (ARRAY[('server'::character varying)::text, ('browser'::character varying)::text])) AND ((parent_span_id IS NULL) OR ((parent_span_id)::text = ''::text)));


--
-- Name: idx_trace_spans_project_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_trace_spans_project_uuid ON public.trace_spans USING btree (project_id, uuid);


--
-- Name: idx_trace_spans_retention_created_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_trace_spans_retention_created_id ON public.trace_spans USING btree (created_at, id);


--
-- Name: idx_trace_spans_trace_parent; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_trace_spans_trace_parent ON public.trace_spans USING btree (project_id, trace_id, parent_span_id);


--
-- Name: idx_user_notification_dismissals_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_user_notification_dismissals_uniqueness ON public.user_notification_dismissals USING btree (user_id, notification_key);


--
-- Name: idx_users_created_cursor; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_created_cursor ON public.users USING btree (created_at DESC, id DESC);


--
-- Name: index_android_mapping_files_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_android_mapping_files_on_project_id ON public.android_mapping_files USING btree (project_id);


--
-- Name: index_android_mapping_files_on_project_id_and_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_android_mapping_files_on_project_id_and_created_at ON public.android_mapping_files USING btree (project_id, created_at);


--
-- Name: index_android_mapping_files_on_uploaded_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_android_mapping_files_on_uploaded_by_id ON public.android_mapping_files USING btree (uploaded_by_id);


--
-- Name: index_android_mapping_files_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_android_mapping_files_on_uuid ON public.android_mapping_files USING btree (uuid);


--
-- Name: index_api_keys_on_last_used_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_api_keys_on_last_used_at ON public.api_keys USING btree (last_used_at);


--
-- Name: index_api_keys_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_api_keys_on_project_id ON public.api_keys USING btree (project_id);


--
-- Name: index_api_keys_on_revoked_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_api_keys_on_revoked_at ON public.api_keys USING btree (revoked_at);


--
-- Name: index_api_keys_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_api_keys_on_token_digest ON public.api_keys USING btree (token_digest);


--
-- Name: index_api_keys_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_api_keys_on_user_id ON public.api_keys USING btree (user_id);


--
-- Name: index_api_keys_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_api_keys_on_uuid ON public.api_keys USING btree (uuid);


--
-- Name: index_apple_symbol_artifacts_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_apple_symbol_artifacts_on_project_id ON public.apple_symbol_artifacts USING btree (project_id);


--
-- Name: index_apple_symbol_artifacts_on_uploaded_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_apple_symbol_artifacts_on_uploaded_by_id ON public.apple_symbol_artifacts USING btree (uploaded_by_id);


--
-- Name: index_apple_symbol_artifacts_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_apple_symbol_artifacts_on_uuid ON public.apple_symbol_artifacts USING btree (uuid);


--
-- Name: index_check_in_monitors_on_last_error_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_check_in_monitors_on_last_error_at ON public.check_in_monitors USING btree (last_error_at);


--
-- Name: index_check_in_monitors_on_last_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_check_in_monitors_on_last_event_id ON public.check_in_monitors USING btree (last_event_id);


--
-- Name: index_check_in_monitors_on_notification_transition_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_check_in_monitors_on_notification_transition_id ON public.check_in_monitors USING btree (notification_transition_id);


--
-- Name: index_check_in_monitors_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_check_in_monitors_on_project_id ON public.check_in_monitors USING btree (project_id);


--
-- Name: index_check_in_monitors_on_project_id_and_last_check_in_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_check_in_monitors_on_project_id_and_last_check_in_at ON public.check_in_monitors USING btree (project_id, last_check_in_at);


--
-- Name: index_check_in_monitors_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_check_in_monitors_on_uuid ON public.check_in_monitors USING btree (uuid);


--
-- Name: index_cli_access_tokens_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_cli_access_tokens_on_token_digest ON public.cli_access_tokens USING btree (token_digest);


--
-- Name: index_cli_access_tokens_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_cli_access_tokens_on_user_id ON public.cli_access_tokens USING btree (user_id);


--
-- Name: index_cli_access_tokens_on_user_id_and_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_cli_access_tokens_on_user_id_and_expires_at ON public.cli_access_tokens USING btree (user_id, expires_at);


--
-- Name: index_cli_access_tokens_on_user_id_and_revoked_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_cli_access_tokens_on_user_id_and_revoked_at ON public.cli_access_tokens USING btree (user_id, revoked_at);


--
-- Name: index_cli_access_tokens_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_cli_access_tokens_on_uuid ON public.cli_access_tokens USING btree (uuid);


--
-- Name: index_cli_device_authorizations_on_cli_access_token_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_cli_device_authorizations_on_cli_access_token_id ON public.cli_device_authorizations USING btree (cli_access_token_id);


--
-- Name: index_cli_device_authorizations_on_device_code_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_cli_device_authorizations_on_device_code_digest ON public.cli_device_authorizations USING btree (device_code_digest);


--
-- Name: index_cli_device_authorizations_on_status_and_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_cli_device_authorizations_on_status_and_expires_at ON public.cli_device_authorizations USING btree (status, expires_at);


--
-- Name: index_cli_device_authorizations_on_user_code_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_cli_device_authorizations_on_user_code_digest ON public.cli_device_authorizations USING btree (user_code_digest);


--
-- Name: index_cli_device_authorizations_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_cli_device_authorizations_on_user_id ON public.cli_device_authorizations USING btree (user_id);


--
-- Name: index_cli_device_authorizations_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_cli_device_authorizations_on_uuid ON public.cli_device_authorizations USING btree (uuid);


--
-- Name: index_email_notification_deliveries_on_dedup_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_email_notification_deliveries_on_dedup_key ON public.email_notification_deliveries USING btree (dedup_key);


--
-- Name: index_email_notification_deliveries_on_error_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_email_notification_deliveries_on_error_group_id ON public.email_notification_deliveries USING btree (error_group_id);


--
-- Name: index_email_notification_deliveries_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_email_notification_deliveries_on_project_id ON public.email_notification_deliveries USING btree (project_id);


--
-- Name: index_email_notification_deliveries_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_email_notification_deliveries_on_user_id ON public.email_notification_deliveries USING btree (user_id);


--
-- Name: index_email_notification_deliveries_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_email_notification_deliveries_on_uuid ON public.email_notification_deliveries USING btree (uuid);


--
-- Name: index_error_group_external_links_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_group_external_links_on_created_by_id ON public.error_group_external_links USING btree (created_by_id);


--
-- Name: index_error_group_external_links_on_error_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_group_external_links_on_error_group_id ON public.error_group_external_links USING btree (error_group_id);


--
-- Name: index_error_group_external_links_on_error_group_id_and_url; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_error_group_external_links_on_error_group_id_and_url ON public.error_group_external_links USING btree (error_group_id, url);


--
-- Name: index_error_group_external_links_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_group_external_links_on_project_id ON public.error_group_external_links USING btree (project_id);


--
-- Name: index_error_group_external_links_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_error_group_external_links_on_uuid ON public.error_group_external_links USING btree (uuid);


--
-- Name: index_error_groups_on_archived_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_archived_at ON public.error_groups USING btree (archived_at);


--
-- Name: index_error_groups_on_assigned_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_assigned_by_user_id ON public.error_groups USING btree (assigned_by_user_id);


--
-- Name: index_error_groups_on_assigned_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_assigned_user_id ON public.error_groups USING btree (assigned_user_id);


--
-- Name: index_error_groups_on_ignored_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_ignored_at ON public.error_groups USING btree (ignored_at);


--
-- Name: index_error_groups_on_last_reopened_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_last_reopened_at ON public.error_groups USING btree (last_reopened_at);


--
-- Name: index_error_groups_on_latest_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_latest_event_id ON public.error_groups USING btree (latest_event_id);


--
-- Name: index_error_groups_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_project_id ON public.error_groups USING btree (project_id);


--
-- Name: index_error_groups_on_project_id_and_fingerprint; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_error_groups_on_project_id_and_fingerprint ON public.error_groups USING btree (project_id, fingerprint);


--
-- Name: index_error_groups_on_project_id_and_first_seen_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_project_id_and_first_seen_at ON public.error_groups USING btree (project_id, first_seen_at);


--
-- Name: index_error_groups_on_project_id_and_introduced_in_release; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_project_id_and_introduced_in_release ON public.error_groups USING btree (project_id, introduced_in_release);


--
-- Name: index_error_groups_on_project_id_and_last_seen_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_project_id_and_last_seen_at ON public.error_groups USING btree (project_id, last_seen_at);


--
-- Name: index_error_groups_on_project_id_and_regressed_in_release; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_project_id_and_regressed_in_release ON public.error_groups USING btree (project_id, regressed_in_release);


--
-- Name: index_error_groups_on_project_id_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_project_id_and_status ON public.error_groups USING btree (project_id, status);


--
-- Name: index_error_groups_on_resolved_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_groups_on_resolved_at ON public.error_groups USING btree (resolved_at);


--
-- Name: index_error_groups_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_error_groups_on_uuid ON public.error_groups USING btree (uuid);


--
-- Name: index_error_occurrences_on_dimensions; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_occurrences_on_dimensions ON public.error_occurrences USING gin (dimensions);


--
-- Name: index_error_occurrences_on_error_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_occurrences_on_error_group_id ON public.error_occurrences USING btree (error_group_id);


--
-- Name: index_error_occurrences_on_error_group_id_and_ingest_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_error_occurrences_on_error_group_id_and_ingest_event_id ON public.error_occurrences USING btree (error_group_id, ingest_event_id);


--
-- Name: index_error_occurrences_on_error_group_id_and_mechanism; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_occurrences_on_error_group_id_and_mechanism ON public.error_occurrences USING btree (error_group_id, mechanism);


--
-- Name: index_error_occurrences_on_error_group_id_and_occurred_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_occurrences_on_error_group_id_and_occurred_at ON public.error_occurrences USING btree (error_group_id, occurred_at);


--
-- Name: index_error_occurrences_on_error_group_id_and_release; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_occurrences_on_error_group_id_and_release ON public.error_occurrences USING btree (error_group_id, release);


--
-- Name: index_error_occurrences_on_error_group_id_and_session_hash; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_occurrences_on_error_group_id_and_session_hash ON public.error_occurrences USING btree (error_group_id, session_hash);


--
-- Name: index_error_occurrences_on_ingest_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_error_occurrences_on_ingest_event_id ON public.error_occurrences USING btree (ingest_event_id);


--
-- Name: index_error_occurrences_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_error_occurrences_on_uuid ON public.error_occurrences USING btree (uuid);


--
-- Name: index_evidence_access_audits_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_evidence_access_audits_on_project_id ON public.evidence_access_audits USING btree (project_id);


--
-- Name: index_evidence_access_audits_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_evidence_access_audits_on_user_id ON public.evidence_access_audits USING btree (user_id);


--
-- Name: index_evidence_access_audits_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_evidence_access_audits_on_uuid ON public.evidence_access_audits USING btree (uuid);


--
-- Name: index_github_installations_on_account_login; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_github_installations_on_account_login ON public.github_installations USING btree (account_login);


--
-- Name: index_github_installations_on_installation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_github_installations_on_installation_id ON public.github_installations USING btree (installation_id);


--
-- Name: index_github_installations_on_installed_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_github_installations_on_installed_by_id ON public.github_installations USING btree (installed_by_id);


--
-- Name: index_github_installations_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_github_installations_on_uuid ON public.github_installations USING btree (uuid);


--
-- Name: index_github_repositories_on_external_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_github_repositories_on_external_id ON public.github_repositories USING btree (external_id);


--
-- Name: index_github_repositories_on_full_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_github_repositories_on_full_name ON public.github_repositories USING btree (full_name);


--
-- Name: index_github_repositories_on_github_installation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_github_repositories_on_github_installation_id ON public.github_repositories USING btree (github_installation_id);


--
-- Name: index_github_repositories_on_github_installation_id_and_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_github_repositories_on_github_installation_id_and_active ON public.github_repositories USING btree (github_installation_id, active);


--
-- Name: index_ingest_events_on_api_key_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingest_events_on_api_key_id ON public.ingest_events_unpartitioned_backup USING btree (api_key_id);


--
-- Name: index_ingest_events_on_error_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingest_events_on_error_group_id ON public.ingest_events_unpartitioned_backup USING btree (error_group_id);


--
-- Name: index_ingest_events_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingest_events_on_project_id ON public.ingest_events_unpartitioned_backup USING btree (project_id);


--
-- Name: index_ingest_events_on_project_id_and_event_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingest_events_on_project_id_and_event_type ON public.ingest_events_unpartitioned_backup USING btree (project_id, event_type);


--
-- Name: index_ingest_events_on_project_id_and_occurred_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingest_events_on_project_id_and_occurred_at ON public.ingest_events_unpartitioned_backup USING btree (project_id, occurred_at);


--
-- Name: index_ingest_events_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_ingest_events_on_uuid ON public.ingest_events_unpartitioned_backup USING btree (uuid);


--
-- Name: index_ingest_events_part_api_key_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingest_events_part_api_key_id ON ONLY public.ingest_events USING btree (api_key_id);


--
-- Name: index_ingest_events_part_error_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingest_events_part_error_group_id ON ONLY public.ingest_events USING btree (error_group_id);


--
-- Name: index_ingest_events_part_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingest_events_part_project_id ON ONLY public.ingest_events USING btree (project_id);


--
-- Name: index_ingest_events_part_project_occurred; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingest_events_part_project_occurred ON ONLY public.ingest_events USING btree (project_id, occurred_at);


--
-- Name: index_ingest_events_part_project_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingest_events_part_project_type ON ONLY public.ingest_events USING btree (project_id, event_type);


--
-- Name: index_ingest_events_part_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingest_events_part_uuid ON ONLY public.ingest_events USING btree (uuid);


--
-- Name: index_installation_steps_on_installation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_installation_steps_on_installation_id ON public.installation_steps USING btree (installation_id);


--
-- Name: index_installation_steps_on_installation_id_and_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_installation_steps_on_installation_id_and_key ON public.installation_steps USING btree (installation_id, key);


--
-- Name: index_installation_steps_on_last_verified_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_installation_steps_on_last_verified_by_user_id ON public.installation_steps USING btree (last_verified_by_user_id);


--
-- Name: index_installations_on_claimed_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_installations_on_claimed_by_user_id ON public.installations USING btree (claimed_by_user_id);


--
-- Name: index_installations_on_self_monitoring_api_key_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_installations_on_self_monitoring_api_key_id ON public.installations USING btree (self_monitoring_api_key_id);


--
-- Name: index_installations_on_self_monitoring_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_installations_on_self_monitoring_project_id ON public.installations USING btree (self_monitoring_project_id);


--
-- Name: index_installations_on_singleton_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_installations_on_singleton_key ON public.installations USING btree (singleton_key);


--
-- Name: index_instance_setting_changes_on_actor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_instance_setting_changes_on_actor_id ON public.instance_setting_changes USING btree (actor_id);


--
-- Name: index_instance_setting_changes_on_key_and_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_instance_setting_changes_on_key_and_created_at ON public.instance_setting_changes USING btree (key, created_at);


--
-- Name: index_instance_setting_drafts_on_updated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_instance_setting_drafts_on_updated_at ON public.instance_setting_drafts USING btree (updated_at);


--
-- Name: index_instance_setting_drafts_on_user_id_and_task_and_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_instance_setting_drafts_on_user_id_and_task_and_key ON public.instance_setting_drafts USING btree (user_id, task, key);


--
-- Name: index_instance_setting_previous_values_on_saved_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_instance_setting_previous_values_on_saved_by_user_id ON public.instance_setting_previous_values USING btree (saved_by_user_id);


--
-- Name: index_instance_setting_previous_values_on_scope_and_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_instance_setting_previous_values_on_scope_and_key ON public.instance_setting_previous_values USING btree (scope, key);


--
-- Name: index_instance_settings_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_instance_settings_on_key ON public.instance_settings USING btree (key);


--
-- Name: index_instance_settings_on_updated_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_instance_settings_on_updated_by_user_id ON public.instance_settings USING btree (updated_by_user_id);


--
-- Name: index_mobile_event_enrichments_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_mobile_event_enrichments_on_project_id ON public.mobile_event_enrichments USING btree (project_id);


--
-- Name: index_mobile_event_enrichments_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_mobile_event_enrichments_on_uuid ON public.mobile_event_enrichments USING btree (uuid);


--
-- Name: index_mobile_ingest_tokens_on_api_key_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_mobile_ingest_tokens_on_api_key_id ON public.mobile_ingest_tokens USING btree (api_key_id);


--
-- Name: index_mobile_ingest_tokens_on_api_key_id_and_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_mobile_ingest_tokens_on_api_key_id_and_expires_at ON public.mobile_ingest_tokens USING btree (api_key_id, expires_at);


--
-- Name: index_mobile_ingest_tokens_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_mobile_ingest_tokens_on_project_id ON public.mobile_ingest_tokens USING btree (project_id);


--
-- Name: index_mobile_ingest_tokens_on_project_id_and_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_mobile_ingest_tokens_on_project_id_and_expires_at ON public.mobile_ingest_tokens USING btree (project_id, expires_at);


--
-- Name: index_mobile_ingest_tokens_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_mobile_ingest_tokens_on_token_digest ON public.mobile_ingest_tokens USING btree (token_digest);


--
-- Name: index_mobile_ingest_tokens_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_mobile_ingest_tokens_on_uuid ON public.mobile_ingest_tokens USING btree (uuid);


--
-- Name: index_notification_evaluations_on_error_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notification_evaluations_on_error_group_id ON public.notification_evaluations USING btree (error_group_id);


--
-- Name: index_notification_evaluations_on_logical_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_notification_evaluations_on_logical_key ON public.notification_evaluations USING btree (kind, error_group_id, bucket);


--
-- Name: index_notification_evaluations_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notification_evaluations_on_project_id ON public.notification_evaluations USING btree (project_id);


--
-- Name: index_notification_evaluations_on_status_and_available_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notification_evaluations_on_status_and_available_at ON public.notification_evaluations USING btree (status, available_at);


--
-- Name: index_notification_intents_on_check_in_monitor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notification_intents_on_check_in_monitor_id ON public.notification_intents USING btree (check_in_monitor_id);


--
-- Name: index_notification_intents_on_dedup_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_notification_intents_on_dedup_key ON public.notification_intents USING btree (dedup_key);


--
-- Name: index_notification_intents_on_error_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notification_intents_on_error_group_id ON public.notification_intents USING btree (error_group_id);


--
-- Name: index_notification_intents_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notification_intents_on_project_id ON public.notification_intents USING btree (project_id);


--
-- Name: index_notification_intents_on_project_id_and_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notification_intents_on_project_id_and_created_at ON public.notification_intents USING btree (project_id, created_at);


--
-- Name: index_notification_intents_on_status_and_available_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notification_intents_on_status_and_available_at ON public.notification_intents USING btree (status, available_at);


--
-- Name: index_notification_intents_on_status_and_started_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notification_intents_on_status_and_started_at ON public.notification_intents USING btree (status, started_at);


--
-- Name: index_project_deployments_on_github_repository_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_deployments_on_github_repository_id ON public.project_deployments USING btree (github_repository_id);


--
-- Name: index_project_deployments_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_deployments_on_project_id ON public.project_deployments USING btree (project_id);


--
-- Name: index_project_deployments_on_project_id_and_commit_sha; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_deployments_on_project_id_and_commit_sha ON public.project_deployments USING btree (project_id, commit_sha);


--
-- Name: index_project_deployments_on_project_repo_env_release; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_deployments_on_project_repo_env_release ON public.project_deployments USING btree (project_id, repository_full_name, environment, release);


--
-- Name: index_project_deployments_on_project_source_repository_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_deployments_on_project_source_repository_id ON public.project_deployments USING btree (project_source_repository_id);


--
-- Name: index_project_deployments_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_deployments_on_uuid ON public.project_deployments USING btree (uuid);


--
-- Name: index_project_github_installations_on_github_installation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_github_installations_on_github_installation_id ON public.project_github_installations USING btree (github_installation_id);


--
-- Name: index_project_github_installations_on_linked_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_github_installations_on_linked_by_id ON public.project_github_installations USING btree (linked_by_id);


--
-- Name: index_project_github_installations_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_github_installations_on_project_id ON public.project_github_installations USING btree (project_id);


--
-- Name: index_project_github_installations_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_github_installations_on_uuid ON public.project_github_installations USING btree (uuid);


--
-- Name: index_project_integration_settings_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_integration_settings_on_project_id ON public.project_integration_settings USING btree (project_id);


--
-- Name: index_project_integration_settings_on_project_id_and_provider; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_integration_settings_on_project_id_and_provider ON public.project_integration_settings USING btree (project_id, provider);


--
-- Name: index_project_integration_settings_on_provider_and_enabled; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_integration_settings_on_provider_and_enabled ON public.project_integration_settings USING btree (provider, enabled);


--
-- Name: index_project_integration_settings_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_integration_settings_on_uuid ON public.project_integration_settings USING btree (uuid);


--
-- Name: index_project_link_audits_on_actor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_link_audits_on_actor_id ON public.project_link_audits USING btree (actor_id);


--
-- Name: index_project_link_audits_on_source_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_link_audits_on_source_project_id ON public.project_link_audits USING btree (source_project_id);


--
-- Name: index_project_link_audits_on_target_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_link_audits_on_target_project_id ON public.project_link_audits USING btree (target_project_id);


--
-- Name: index_project_links_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_links_on_created_by_id ON public.project_links USING btree (created_by_id);


--
-- Name: index_project_links_on_source_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_links_on_source_project_id ON public.project_links USING btree (source_project_id);


--
-- Name: index_project_links_on_target_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_links_on_target_project_id ON public.project_links USING btree (target_project_id);


--
-- Name: index_project_links_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_links_on_uuid ON public.project_links USING btree (uuid);


--
-- Name: index_project_links_unique_pair; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_links_unique_pair ON public.project_links USING btree (source_project_id, target_project_id, relation);


--
-- Name: index_project_memberships_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_memberships_on_project_id ON public.project_memberships USING btree (project_id);


--
-- Name: index_project_memberships_on_project_id_and_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_memberships_on_project_id_and_user_id ON public.project_memberships USING btree (project_id, user_id);


--
-- Name: index_project_memberships_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_memberships_on_user_id ON public.project_memberships USING btree (user_id);


--
-- Name: index_project_memberships_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_memberships_on_uuid ON public.project_memberships USING btree (uuid);


--
-- Name: index_project_notification_preferences_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_notification_preferences_on_project_id ON public.project_notification_preferences USING btree (project_id);


--
-- Name: index_project_notification_preferences_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_notification_preferences_on_user_id ON public.project_notification_preferences USING btree (user_id);


--
-- Name: index_project_notification_preferences_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_notification_preferences_on_uuid ON public.project_notification_preferences USING btree (uuid);


--
-- Name: index_project_purges_on_idempotency_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_purges_on_idempotency_key ON public.project_purges USING btree (idempotency_key);


--
-- Name: index_project_purges_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_purges_on_project_id ON public.project_purges USING btree (project_id);


--
-- Name: index_project_purges_on_project_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_purges_on_project_uuid ON public.project_purges USING btree (project_uuid);


--
-- Name: index_project_purges_on_requested_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_purges_on_requested_by_id ON public.project_purges USING btree (requested_by_id);


--
-- Name: index_project_purges_on_source_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_purges_on_source_project_id ON public.project_purges USING btree (source_project_id);


--
-- Name: index_project_purges_on_status_and_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_purges_on_status_and_created_at ON public.project_purges USING btree (status, created_at);


--
-- Name: index_project_retention_policies_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_retention_policies_on_project_id ON public.project_retention_policies USING btree (project_id);


--
-- Name: index_project_retention_runs_on_run_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_retention_runs_on_run_key ON public.project_retention_runs USING btree (run_key);


--
-- Name: index_project_setup_steps_on_decided_by_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_setup_steps_on_decided_by_user_id ON public.project_setup_steps USING btree (decided_by_user_id);


--
-- Name: index_project_setup_steps_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_setup_steps_on_project_id ON public.project_setup_steps USING btree (project_id);


--
-- Name: index_project_setup_steps_unique_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_setup_steps_unique_key ON public.project_setup_steps USING btree (project_id, key);


--
-- Name: index_project_source_repositories_on_github_installation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_source_repositories_on_github_installation_id ON public.project_source_repositories USING btree (github_installation_id);


--
-- Name: index_project_source_repositories_on_github_repository_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_source_repositories_on_github_repository_id ON public.project_source_repositories USING btree (github_repository_id);


--
-- Name: index_project_source_repositories_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_source_repositories_on_project_id ON public.project_source_repositories USING btree (project_id);


--
-- Name: index_project_source_repositories_on_project_id_and_enabled; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_source_repositories_on_project_id_and_enabled ON public.project_source_repositories USING btree (project_id, enabled);


--
-- Name: index_project_source_repositories_on_provider_and_external_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_project_source_repositories_on_provider_and_external_id ON public.project_source_repositories USING btree (provider, external_id) WHERE (external_id IS NOT NULL);


--
-- Name: index_project_source_repositories_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_project_source_repositories_on_uuid ON public.project_source_repositories USING btree (uuid);


--
-- Name: index_projects_on_integration_kind; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_projects_on_integration_kind ON public.projects USING btree (integration_kind);


--
-- Name: index_projects_on_purge_requested_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_projects_on_purge_requested_at ON public.projects USING btree (purge_requested_at) WHERE (purge_requested_at IS NOT NULL);


--
-- Name: index_projects_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_projects_on_user_id ON public.projects USING btree (user_id);


--
-- Name: index_projects_on_user_id_and_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_projects_on_user_id_and_slug ON public.projects USING btree (user_id, slug);


--
-- Name: index_projects_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_projects_on_uuid ON public.projects USING btree (uuid);


--
-- Name: index_telemetry_archives_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_archives_on_project_id ON public.telemetry_archives USING btree (project_id);


--
-- Name: index_telemetry_archives_on_project_retention_run_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_archives_on_project_retention_run_id ON public.telemetry_archives USING btree (project_retention_run_id);


--
-- Name: index_telemetry_deliveries_on_batch_key; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_deliveries_on_batch_key ON public.telemetry_deliveries USING btree (batch_key);


--
-- Name: index_telemetry_deliveries_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_deliveries_on_project_id ON public.telemetry_deliveries USING btree (project_id);


--
-- Name: index_telemetry_deliveries_on_telemetry_outbox_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_deliveries_on_telemetry_outbox_event_id ON public.telemetry_deliveries USING btree (telemetry_outbox_event_id);


--
-- Name: index_telemetry_deliveries_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_telemetry_deliveries_on_uuid ON public.telemetry_deliveries USING btree (uuid);


--
-- Name: index_telemetry_idempotency_keys_on_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_idempotency_keys_on_expires_at ON public.telemetry_idempotency_keys USING btree (expires_at);


--
-- Name: index_telemetry_idempotency_keys_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_idempotency_keys_on_project_id ON public.telemetry_idempotency_keys USING btree (project_id);


--
-- Name: index_telemetry_outbox_events_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_outbox_events_on_project_id ON public.telemetry_outbox_events USING btree (project_id);


--
-- Name: index_telemetry_outbox_events_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_telemetry_outbox_events_on_uuid ON public.telemetry_outbox_events USING btree (uuid);


--
-- Name: index_telemetry_projection_watermarks_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_telemetry_projection_watermarks_on_project_id ON public.telemetry_projection_watermarks USING btree (project_id);


--
-- Name: index_trace_spans_on_api_key_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trace_spans_on_api_key_id ON public.trace_spans USING btree (api_key_id);


--
-- Name: index_trace_spans_on_context; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trace_spans_on_context ON public.trace_spans USING gin (context jsonb_path_ops);


--
-- Name: index_trace_spans_on_project_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trace_spans_on_project_id ON public.trace_spans USING btree (project_id);


--
-- Name: index_trace_spans_on_project_id_and_kind_and_started_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trace_spans_on_project_id_and_kind_and_started_at ON public.trace_spans USING btree (project_id, kind, started_at DESC);


--
-- Name: index_trace_spans_on_project_id_and_started_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trace_spans_on_project_id_and_started_at ON public.trace_spans USING btree (project_id, started_at DESC);


--
-- Name: index_trace_spans_on_project_id_and_trace_id_and_span_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_trace_spans_on_project_id_and_trace_id_and_span_id ON public.trace_spans USING btree (project_id, trace_id, span_id);


--
-- Name: index_trace_spans_on_project_id_and_trace_id_and_started_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trace_spans_on_project_id_and_trace_id_and_started_at ON public.trace_spans USING btree (project_id, trace_id, started_at DESC);


--
-- Name: index_user_notification_dismissals_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_notification_dismissals_on_user_id ON public.user_notification_dismissals USING btree (user_id);


--
-- Name: index_user_notification_dismissals_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_user_notification_dismissals_on_uuid ON public.user_notification_dismissals USING btree (uuid);


--
-- Name: index_users_on_confirmation_sent_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_confirmation_sent_at ON public.users USING btree (confirmation_sent_at);


--
-- Name: index_users_on_confirmation_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_confirmation_token ON public.users USING btree (confirmation_token);


--
-- Name: index_users_on_confirmed_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_confirmed_at ON public.users USING btree (confirmed_at);


--
-- Name: index_users_on_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_email ON public.users USING btree (email);


--
-- Name: index_users_on_remember_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_remember_created_at ON public.users USING btree (remember_created_at);


--
-- Name: index_users_on_reset_password_sent_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_reset_password_sent_at ON public.users USING btree (reset_password_sent_at);


--
-- Name: index_users_on_reset_password_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_reset_password_token ON public.users USING btree (reset_password_token);


--
-- Name: index_users_on_unlock_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_unlock_token ON public.users USING btree (unlock_token);


--
-- Name: index_users_on_uuid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_uuid ON public.users USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026_02_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_api_key_id_idx ON public.ingest_events_partitioned_2026_02 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2026_02_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_context_idx ON public.ingest_events_partitioned_2026_02 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2026_02_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_created_at_id_idx ON public.ingest_events_partitioned_2026_02 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2026_02_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_error_group_id_idx ON public.ingest_events_partitioned_2026_02 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2026_02_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_project_id_event_type_idx ON public.ingest_events_partitioned_2026_02 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2026_02_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_project_id_idx ON public.ingest_events_partitioned_2026_02 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2026_02_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2026_02 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_02_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_project_id_occurred_at_idx ON public.ingest_events_partitioned_2026_02 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_02_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2026_02_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2026_02_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_02_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_project_id_updated_at_idx ON public.ingest_events_partitioned_2026_02 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2026_02_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_02_uuid_idx ON public.ingest_events_partitioned_2026_02 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026_03_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_api_key_id_idx ON public.ingest_events_partitioned_2026_03 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2026_03_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_context_idx ON public.ingest_events_partitioned_2026_03 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2026_03_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_created_at_id_idx ON public.ingest_events_partitioned_2026_03 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2026_03_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_error_group_id_idx ON public.ingest_events_partitioned_2026_03 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2026_03_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_project_id_event_type_idx ON public.ingest_events_partitioned_2026_03 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2026_03_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_project_id_idx ON public.ingest_events_partitioned_2026_03 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2026_03_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2026_03 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_03_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_project_id_occurred_at_idx ON public.ingest_events_partitioned_2026_03 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_03_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2026_03_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2026_03_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_03_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_project_id_updated_at_idx ON public.ingest_events_partitioned_2026_03 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2026_03_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_03_uuid_idx ON public.ingest_events_partitioned_2026_03 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026_04_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_api_key_id_idx ON public.ingest_events_partitioned_2026_04 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2026_04_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_context_idx ON public.ingest_events_partitioned_2026_04 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2026_04_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_created_at_id_idx ON public.ingest_events_partitioned_2026_04 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2026_04_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_error_group_id_idx ON public.ingest_events_partitioned_2026_04 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2026_04_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_project_id_event_type_idx ON public.ingest_events_partitioned_2026_04 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2026_04_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_project_id_idx ON public.ingest_events_partitioned_2026_04 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2026_04_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2026_04 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_04_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_project_id_occurred_at_idx ON public.ingest_events_partitioned_2026_04 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_04_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2026_04_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2026_04_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_04_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_project_id_updated_at_idx ON public.ingest_events_partitioned_2026_04 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2026_04_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_04_uuid_idx ON public.ingest_events_partitioned_2026_04 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026_05_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_api_key_id_idx ON public.ingest_events_partitioned_2026_05 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2026_05_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_context_idx ON public.ingest_events_partitioned_2026_05 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2026_05_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_created_at_id_idx ON public.ingest_events_partitioned_2026_05 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2026_05_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_error_group_id_idx ON public.ingest_events_partitioned_2026_05 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2026_05_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_project_id_event_type_idx ON public.ingest_events_partitioned_2026_05 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2026_05_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_project_id_idx ON public.ingest_events_partitioned_2026_05 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2026_05_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2026_05 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_05_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_project_id_occurred_at_idx ON public.ingest_events_partitioned_2026_05 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_05_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2026_05_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2026_05_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_05_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_project_id_updated_at_idx ON public.ingest_events_partitioned_2026_05 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2026_05_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_05_uuid_idx ON public.ingest_events_partitioned_2026_05 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026_06_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_api_key_id_idx ON public.ingest_events_partitioned_2026_06 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2026_06_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_context_idx ON public.ingest_events_partitioned_2026_06 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2026_06_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_created_at_id_idx ON public.ingest_events_partitioned_2026_06 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2026_06_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_error_group_id_idx ON public.ingest_events_partitioned_2026_06 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2026_06_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_project_id_event_type_idx ON public.ingest_events_partitioned_2026_06 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2026_06_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_project_id_idx ON public.ingest_events_partitioned_2026_06 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2026_06_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2026_06 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_06_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_project_id_occurred_at_idx ON public.ingest_events_partitioned_2026_06 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_06_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2026_06_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2026_06_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_06_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_project_id_updated_at_idx ON public.ingest_events_partitioned_2026_06 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2026_06_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_06_uuid_idx ON public.ingest_events_partitioned_2026_06 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026_07_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_api_key_id_idx ON public.ingest_events_partitioned_2026_07 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2026_07_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_context_idx ON public.ingest_events_partitioned_2026_07 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2026_07_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_created_at_id_idx ON public.ingest_events_partitioned_2026_07 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2026_07_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_error_group_id_idx ON public.ingest_events_partitioned_2026_07 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2026_07_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_project_id_event_type_idx ON public.ingest_events_partitioned_2026_07 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2026_07_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_project_id_idx ON public.ingest_events_partitioned_2026_07 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2026_07_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2026_07 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_07_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_project_id_occurred_at_idx ON public.ingest_events_partitioned_2026_07 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_07_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2026_07_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2026_07_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_07_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_project_id_updated_at_idx ON public.ingest_events_partitioned_2026_07 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2026_07_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_07_uuid_idx ON public.ingest_events_partitioned_2026_07 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026_08_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_api_key_id_idx ON public.ingest_events_partitioned_2026_08 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2026_08_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_context_idx ON public.ingest_events_partitioned_2026_08 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2026_08_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_created_at_id_idx ON public.ingest_events_partitioned_2026_08 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2026_08_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_error_group_id_idx ON public.ingest_events_partitioned_2026_08 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2026_08_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_project_id_event_type_idx ON public.ingest_events_partitioned_2026_08 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2026_08_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_project_id_idx ON public.ingest_events_partitioned_2026_08 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2026_08_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2026_08 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_08_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_project_id_occurred_at_idx ON public.ingest_events_partitioned_2026_08 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_08_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2026_08_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2026_08_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_08_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_project_id_updated_at_idx ON public.ingest_events_partitioned_2026_08 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2026_08_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_08_uuid_idx ON public.ingest_events_partitioned_2026_08 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026_09_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_api_key_id_idx ON public.ingest_events_partitioned_2026_09 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2026_09_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_context_idx ON public.ingest_events_partitioned_2026_09 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2026_09_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_created_at_id_idx ON public.ingest_events_partitioned_2026_09 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2026_09_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_error_group_id_idx ON public.ingest_events_partitioned_2026_09 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2026_09_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_project_id_event_type_idx ON public.ingest_events_partitioned_2026_09 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2026_09_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_project_id_idx ON public.ingest_events_partitioned_2026_09 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2026_09_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2026_09 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_09_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_project_id_occurred_at_idx ON public.ingest_events_partitioned_2026_09 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_09_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2026_09_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2026_09_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_09_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_project_id_updated_at_idx ON public.ingest_events_partitioned_2026_09 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2026_09_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_09_uuid_idx ON public.ingest_events_partitioned_2026_09 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026_10_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_api_key_id_idx ON public.ingest_events_partitioned_2026_10 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2026_10_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_context_idx ON public.ingest_events_partitioned_2026_10 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2026_10_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_created_at_id_idx ON public.ingest_events_partitioned_2026_10 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2026_10_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_error_group_id_idx ON public.ingest_events_partitioned_2026_10 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2026_10_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_project_id_event_type_idx ON public.ingest_events_partitioned_2026_10 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2026_10_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_project_id_idx ON public.ingest_events_partitioned_2026_10 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2026_10_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2026_10 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_10_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_project_id_occurred_at_idx ON public.ingest_events_partitioned_2026_10 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_10_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2026_10_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2026_10_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_10_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_project_id_updated_at_idx ON public.ingest_events_partitioned_2026_10 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2026_10_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_10_uuid_idx ON public.ingest_events_partitioned_2026_10 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026_11_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_api_key_id_idx ON public.ingest_events_partitioned_2026_11 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2026_11_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_context_idx ON public.ingest_events_partitioned_2026_11 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2026_11_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_created_at_id_idx ON public.ingest_events_partitioned_2026_11 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2026_11_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_error_group_id_idx ON public.ingest_events_partitioned_2026_11 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2026_11_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_project_id_event_type_idx ON public.ingest_events_partitioned_2026_11 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2026_11_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_project_id_idx ON public.ingest_events_partitioned_2026_11 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2026_11_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2026_11 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_11_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_project_id_occurred_at_idx ON public.ingest_events_partitioned_2026_11 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_11_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2026_11_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2026_11_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_11_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_project_id_updated_at_idx ON public.ingest_events_partitioned_2026_11 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2026_11_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_11_uuid_idx ON public.ingest_events_partitioned_2026_11 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026_12_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_api_key_id_idx ON public.ingest_events_partitioned_2026_12 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2026_12_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_context_idx ON public.ingest_events_partitioned_2026_12 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2026_12_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_created_at_id_idx ON public.ingest_events_partitioned_2026_12 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2026_12_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_error_group_id_idx ON public.ingest_events_partitioned_2026_12 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2026_12_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_project_id_event_type_idx ON public.ingest_events_partitioned_2026_12 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2026_12_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_project_id_idx ON public.ingest_events_partitioned_2026_12 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2026_12_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2026_12 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_12_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_project_id_occurred_at_idx ON public.ingest_events_partitioned_2026_12 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2026_12_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2026_12_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2026_12_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2026_12_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_project_id_updated_at_idx ON public.ingest_events_partitioned_2026_12 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2026_12_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_12_uuid_idx ON public.ingest_events_partitioned_2026_12 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2026__project_id_expr_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026__project_id_expr_occurred_at_idx ON public.ingest_events_partitioned_2026_02 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_project_id_expr_occurred_at_idx1 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_project_id_expr_occurred_at_idx2 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_project_id_expr_occurred_at_idx3 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx4; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_project_id_expr_occurred_at_idx4 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx5; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_project_id_expr_occurred_at_idx5 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx6; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_project_id_expr_occurred_at_idx6 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx7; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_project_id_expr_occurred_at_idx7 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx8; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_project_id_expr_occurred_at_idx8 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx9; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2026_project_id_expr_occurred_at_idx9 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2027_01_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_api_key_id_idx ON public.ingest_events_partitioned_2027_01 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2027_01_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_context_idx ON public.ingest_events_partitioned_2027_01 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2027_01_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_created_at_id_idx ON public.ingest_events_partitioned_2027_01 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2027_01_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_error_group_id_idx ON public.ingest_events_partitioned_2027_01 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2027_01_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_project_id_event_type_idx ON public.ingest_events_partitioned_2027_01 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2027_01_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_project_id_idx ON public.ingest_events_partitioned_2027_01 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2027_01_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2027_01 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_01_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_project_id_occurred_at_idx ON public.ingest_events_partitioned_2027_01 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_01_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2027_01_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2027_01_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_01_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_project_id_updated_at_idx ON public.ingest_events_partitioned_2027_01 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2027_01_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_01_uuid_idx ON public.ingest_events_partitioned_2027_01 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2027_02_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_api_key_id_idx ON public.ingest_events_partitioned_2027_02 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2027_02_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_context_idx ON public.ingest_events_partitioned_2027_02 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2027_02_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_created_at_id_idx ON public.ingest_events_partitioned_2027_02 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2027_02_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_error_group_id_idx ON public.ingest_events_partitioned_2027_02 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2027_02_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_project_id_event_type_idx ON public.ingest_events_partitioned_2027_02 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2027_02_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_project_id_idx ON public.ingest_events_partitioned_2027_02 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2027_02_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2027_02 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_02_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_project_id_occurred_at_idx ON public.ingest_events_partitioned_2027_02 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_02_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2027_02_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2027_02_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_02_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_project_id_updated_at_idx ON public.ingest_events_partitioned_2027_02 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2027_02_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_02_uuid_idx ON public.ingest_events_partitioned_2027_02 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2027_03_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_api_key_id_idx ON public.ingest_events_partitioned_2027_03 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2027_03_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_context_idx ON public.ingest_events_partitioned_2027_03 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2027_03_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_created_at_id_idx ON public.ingest_events_partitioned_2027_03 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2027_03_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_error_group_id_idx ON public.ingest_events_partitioned_2027_03 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2027_03_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_project_id_event_type_idx ON public.ingest_events_partitioned_2027_03 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2027_03_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_project_id_idx ON public.ingest_events_partitioned_2027_03 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2027_03_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2027_03 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_03_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_project_id_occurred_at_idx ON public.ingest_events_partitioned_2027_03 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_03_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2027_03_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2027_03_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_03_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_project_id_updated_at_idx ON public.ingest_events_partitioned_2027_03 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2027_03_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_03_uuid_idx ON public.ingest_events_partitioned_2027_03 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2027_04_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_api_key_id_idx ON public.ingest_events_partitioned_2027_04 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2027_04_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_context_idx ON public.ingest_events_partitioned_2027_04 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2027_04_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_created_at_id_idx ON public.ingest_events_partitioned_2027_04 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2027_04_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_error_group_id_idx ON public.ingest_events_partitioned_2027_04 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2027_04_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_project_id_event_type_idx ON public.ingest_events_partitioned_2027_04 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2027_04_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_project_id_idx ON public.ingest_events_partitioned_2027_04 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2027_04_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2027_04 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_04_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_project_id_occurred_at_idx ON public.ingest_events_partitioned_2027_04 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_04_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2027_04_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2027_04_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_04_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_project_id_updated_at_idx ON public.ingest_events_partitioned_2027_04 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2027_04_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_04_uuid_idx ON public.ingest_events_partitioned_2027_04 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2027_05_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_api_key_id_idx ON public.ingest_events_partitioned_2027_05 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2027_05_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_context_idx ON public.ingest_events_partitioned_2027_05 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2027_05_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_created_at_id_idx ON public.ingest_events_partitioned_2027_05 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2027_05_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_error_group_id_idx ON public.ingest_events_partitioned_2027_05 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2027_05_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_project_id_event_type_idx ON public.ingest_events_partitioned_2027_05 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2027_05_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_project_id_idx ON public.ingest_events_partitioned_2027_05 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2027_05_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2027_05 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_05_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_project_id_occurred_at_idx ON public.ingest_events_partitioned_2027_05 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_05_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2027_05_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2027_05_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_05_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_project_id_updated_at_idx ON public.ingest_events_partitioned_2027_05 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2027_05_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_05_uuid_idx ON public.ingest_events_partitioned_2027_05 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2027_06_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_api_key_id_idx ON public.ingest_events_partitioned_2027_06 USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_2027_06_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_context_idx ON public.ingest_events_partitioned_2027_06 USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_2027_06_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_created_at_id_idx ON public.ingest_events_partitioned_2027_06 USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_2027_06_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_error_group_id_idx ON public.ingest_events_partitioned_2027_06 USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_2027_06_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_project_id_event_type_idx ON public.ingest_events_partitioned_2027_06 USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_2027_06_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_project_id_idx ON public.ingest_events_partitioned_2027_06 USING btree (project_id);


--
-- Name: ingest_events_partitioned_2027_06_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_2027_06 USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_06_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_project_id_occurred_at_idx ON public.ingest_events_partitioned_2027_06 USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_2027_06_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_2027_06_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_2027_06_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_2027_06_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_project_id_updated_at_idx ON public.ingest_events_partitioned_2027_06 USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_2027_06_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_06_uuid_idx ON public.ingest_events_partitioned_2027_06 USING btree (uuid);


--
-- Name: ingest_events_partitioned_2027__project_id_expr_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027__project_id_expr_occurred_at_idx ON public.ingest_events_partitioned_2027_01 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_project_id_expr_occurred_at_idx1 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_project_id_expr_occurred_at_idx2 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_project_id_expr_occurred_at_idx3 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx4; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_project_id_expr_occurred_at_idx4 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx5; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_project_id_expr_occurred_at_idx5 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx6; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_project_id_expr_occurred_at_idx6 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx7; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_project_id_expr_occurred_at_idx7 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx8; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_project_id_expr_occurred_at_idx8 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx9; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_2027_project_id_expr_occurred_at_idx9 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred__idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_coalesce_occurred__idx ON public.ingest_events_partitioned_2026_02 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_coalesce_occurred_idx1 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_coalesce_occurred_idx2 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_coalesce_occurred_idx3 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx4; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_coalesce_occurred_idx4 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx5; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_coalesce_occurred_idx5 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx6; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_coalesce_occurred_idx6 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx7; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_coalesce_occurred_idx7 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx8; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_coalesce_occurred_idx8 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx9; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_coalesce_occurred_idx9 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_event_type_occurr_idx1 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_event_type_occurr_idx2 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_event_type_occurr_idx3 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx4; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_event_type_occurr_idx4 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx5; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_event_type_occurr_idx5 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx6; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_event_type_occurr_idx6 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx7; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_event_type_occurr_idx7 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx8; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_event_type_occurr_idx8 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx9; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_event_type_occurr_idx9 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurre_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_event_type_occurre_idx ON public.ingest_events_partitioned_2026_02 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at__idx1 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at__idx2 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at__idx3 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx4; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at__idx4 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx5; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at__idx5 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx6; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at__idx6 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx7; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at__idx7 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx8; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at__idx8 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx9; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at__idx9 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_i_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_i_idx ON public.ingest_events_partitioned_2026_02 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx10 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx11; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx11 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx12; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx12 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx13; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx13 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx14; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx14 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx15; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx15 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx16; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx16 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx17; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx17 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx18; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx18 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx19; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx19 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx20; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx20 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx21; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx21 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx22; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx22 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx23; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx23 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx24; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx24 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx25; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx25 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx26; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx26 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx27; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx27 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx28; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx28 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx29; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx29 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx30; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx30 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx31; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx31 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx32; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx32 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx33; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx33 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx34; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx34 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx35; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx35 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx36; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx36 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx37; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx37 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx38; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx38 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx39; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx39 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx40; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_expr_occurred_at_idx40 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_message_occurred__idx1 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_message_occurred__idx2 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_message_occurred__idx3 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx4; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_message_occurred__idx4 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx5; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_message_occurred__idx5 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx6; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_message_occurred__idx6 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx7; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_message_occurred__idx7 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx8; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_message_occurred__idx8 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx9; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_message_occurred__idx9 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred_a_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_message_occurred_a_idx ON public.ingest_events_partitioned_2026_02 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_nullif_occurred_a_idx1 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_nullif_occurred_a_idx2 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_nullif_occurred_a_idx3 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx4; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_nullif_occurred_a_idx4 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx5; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_nullif_occurred_a_idx5 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx6; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_nullif_occurred_a_idx6 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx7; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_nullif_occurred_a_idx7 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx8; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_nullif_occurred_a_idx8 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx9; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_nullif_occurred_a_idx9 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_202_project_id_nullif_occurred_at_idx ON public.ingest_events_partitioned_2026_02 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx10 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx11; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx11 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx12; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx12 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx13; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx13 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx14; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx14 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx15; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx15 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx16; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx16 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx17; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx17 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx18; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx18 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx19; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx19 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx20; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx20 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx21; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx21 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx22; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx22 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx23; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx23 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx24; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx24 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx25; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx25 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx26; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx26 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx27; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx27 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx28; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx28 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx29; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx29 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx30; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx30 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx31; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx31 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx32; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx32 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx33; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_coalesce_occurred_idx33 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx10 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx11; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx11 ON public.ingest_events_partitioned_2026_02 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx12; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx12 ON public.ingest_events_partitioned_2026_03 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx13; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx13 ON public.ingest_events_partitioned_2026_04 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx14; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx14 ON public.ingest_events_partitioned_2026_05 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx15; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx15 ON public.ingest_events_partitioned_2026_06 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx16; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx16 ON public.ingest_events_partitioned_2026_07 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx17; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx17 ON public.ingest_events_partitioned_2026_08 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx18; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx18 ON public.ingest_events_partitioned_2026_09 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx19; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx19 ON public.ingest_events_partitioned_2026_10 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx20; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx20 ON public.ingest_events_partitioned_2026_11 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx21; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx21 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx22; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx22 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx23; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx23 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx24; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx24 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx25; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx25 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx26; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx26 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx27; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx27 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx28; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx28 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx29; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx29 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx30; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx30 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx31; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx31 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx32; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx32 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx33; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_event_type_occurr_idx33 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_expr_occurred_at__idx10 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx11; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_expr_occurred_at__idx11 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx12; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_expr_occurred_at__idx12 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx13; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_expr_occurred_at__idx13 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx14; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_expr_occurred_at__idx14 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx15; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_expr_occurred_at__idx15 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx16; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_expr_occurred_at__idx16 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_message_occurred__idx10 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx11; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_message_occurred__idx11 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx12; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_message_occurred__idx12 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx13; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_message_occurred__idx13 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx14; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_message_occurred__idx14 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx15; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_message_occurred__idx15 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx16; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_message_occurred__idx16 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx10; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_nullif_occurred_a_idx10 ON public.ingest_events_partitioned_2026_12 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx11; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_nullif_occurred_a_idx11 ON public.ingest_events_partitioned_2027_01 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx12; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_nullif_occurred_a_idx12 ON public.ingest_events_partitioned_2027_02 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx13; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_nullif_occurred_a_idx13 ON public.ingest_events_partitioned_2027_03 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx14; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_nullif_occurred_a_idx14 ON public.ingest_events_partitioned_2027_04 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx15; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_nullif_occurred_a_idx15 ON public.ingest_events_partitioned_2027_05 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx16; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_20_project_id_nullif_occurred_a_idx16 ON public.ingest_events_partitioned_2027_06 USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_def_project_id_coalesce_occurred__idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_def_project_id_coalesce_occurred__idx ON public.ingest_events_partitioned_default USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'production'::text), occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_def_project_id_coalesce_occurred_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_def_project_id_coalesce_occurred_idx1 ON public.ingest_events_partitioned_default USING btree (project_id, COALESCE(NULLIF((context ->> 'environment'::text), ''::text), 'unknown'::text), occurred_at DESC);


--
-- Name: ingest_events_partitioned_def_project_id_event_type_occurr_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_def_project_id_event_type_occurr_idx1 ON public.ingest_events_partitioned_default USING btree (project_id, event_type, occurred_at, id);


--
-- Name: ingest_events_partitioned_def_project_id_event_type_occurre_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_def_project_id_event_type_occurre_idx ON public.ingest_events_partitioned_default USING btree (project_id, event_type, occurred_at DESC);


--
-- Name: ingest_events_partitioned_def_project_id_expr_occurred_at_i_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_def_project_id_expr_occurred_at_i_idx ON public.ingest_events_partitioned_default USING btree (project_id, ((context ->> 'release'::text)), occurred_at DESC, id DESC) WHERE ((event_type <> 0) AND (COALESCE((context ->> 'release'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_def_project_id_message_occurred_a_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_def_project_id_message_occurred_a_idx ON public.ingest_events_partitioned_default USING btree (project_id, message, occurred_at DESC) WHERE (event_type = 1);


--
-- Name: ingest_events_partitioned_def_project_id_nullif_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_def_project_id_nullif_occurred_at_idx ON public.ingest_events_partitioned_default USING btree (project_id, NULLIF((context ->> 'release'::text), ''::text), occurred_at DESC) WHERE (COALESCE((context ->> 'release'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_defa_project_id_expr_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_defa_project_id_expr_occurred_at_idx1 ON public.ingest_events_partitioned_default USING btree (project_id, ((context ->> 'platform'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'platform'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_defa_project_id_expr_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_defa_project_id_expr_occurred_at_idx2 ON public.ingest_events_partitioned_default USING btree (project_id, ((context ->> 'service'::text)), occurred_at DESC) WHERE (COALESCE((context ->> 'service'::text), ''::text) <> ''::text);


--
-- Name: ingest_events_partitioned_defau_project_id_expr_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_defau_project_id_expr_occurred_at_idx ON public.ingest_events_partitioned_default USING btree (project_id, ((context ->> 'deployment_id'::text)), occurred_at DESC) WHERE (((context ->> 'platform'::text) = 'cloudflare_pages'::text) AND (COALESCE((context ->> 'deployment_id'::text), ''::text) <> ''::text));


--
-- Name: ingest_events_partitioned_default_api_key_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_api_key_id_idx ON public.ingest_events_partitioned_default USING btree (api_key_id);


--
-- Name: ingest_events_partitioned_default_context_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_context_idx ON public.ingest_events_partitioned_default USING gin (context jsonb_path_ops);


--
-- Name: ingest_events_partitioned_default_created_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_created_at_id_idx ON public.ingest_events_partitioned_default USING btree (created_at, id);


--
-- Name: ingest_events_partitioned_default_error_group_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_error_group_id_idx ON public.ingest_events_partitioned_default USING btree (error_group_id);


--
-- Name: ingest_events_partitioned_default_project_id_event_type_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_project_id_event_type_idx ON public.ingest_events_partitioned_default USING btree (project_id, event_type);


--
-- Name: ingest_events_partitioned_default_project_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_project_id_idx ON public.ingest_events_partitioned_default USING btree (project_id);


--
-- Name: ingest_events_partitioned_default_project_id_occurred_at_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_project_id_occurred_at_id_idx ON public.ingest_events_partitioned_default USING btree (project_id, occurred_at DESC, id DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_default_project_id_occurred_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_project_id_occurred_at_idx ON public.ingest_events_partitioned_default USING btree (project_id, occurred_at DESC) WHERE (event_type <> 0);


--
-- Name: ingest_events_partitioned_default_project_id_occurred_at_idx1; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_project_id_occurred_at_idx1 ON public.ingest_events_partitioned_default USING btree (project_id, occurred_at DESC) WHERE ((event_type = 1) AND (message = 'db.query'::text));


--
-- Name: ingest_events_partitioned_default_project_id_occurred_at_idx2; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_project_id_occurred_at_idx2 ON public.ingest_events_partitioned_default USING btree (project_id, occurred_at DESC) WHERE (event_type = 2);


--
-- Name: ingest_events_partitioned_default_project_id_occurred_at_idx3; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_project_id_occurred_at_idx3 ON public.ingest_events_partitioned_default USING btree (project_id, occurred_at);


--
-- Name: ingest_events_partitioned_default_project_id_updated_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_project_id_updated_at_idx ON public.ingest_events_partitioned_default USING btree (project_id, updated_at DESC);


--
-- Name: ingest_events_partitioned_default_uuid_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ingest_events_partitioned_default_uuid_idx ON public.ingest_events_partitioned_default USING btree (uuid);


--
-- Name: idx_ie_cli_created_2026_02; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2026_02;


--
-- Name: idx_ie_cli_created_2026_03; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2026_03;


--
-- Name: idx_ie_cli_created_2026_04; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2026_04;


--
-- Name: idx_ie_cli_created_2026_05; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2026_05;


--
-- Name: idx_ie_cli_created_2026_06; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2026_06;


--
-- Name: idx_ie_cli_created_2026_07; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2026_07;


--
-- Name: idx_ie_cli_created_2026_08; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2026_08;


--
-- Name: idx_ie_cli_created_2026_09; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2026_09;


--
-- Name: idx_ie_cli_created_2026_10; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2026_10;


--
-- Name: idx_ie_cli_created_2026_11; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2026_11;


--
-- Name: idx_ie_cli_created_2026_12; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2026_12;


--
-- Name: idx_ie_cli_created_2027_01; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2027_01;


--
-- Name: idx_ie_cli_created_2027_02; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2027_02;


--
-- Name: idx_ie_cli_created_2027_03; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2027_03;


--
-- Name: idx_ie_cli_created_2027_04; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2027_04;


--
-- Name: idx_ie_cli_created_2027_05; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2027_05;


--
-- Name: idx_ie_cli_created_2027_06; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_2027_06;


--
-- Name: idx_ie_cli_created_default; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_created_uuid ATTACH PARTITION public.idx_ie_cli_created_default;


--
-- Name: idx_ie_cli_error_level_2026_02; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2026_02;


--
-- Name: idx_ie_cli_error_level_2026_03; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2026_03;


--
-- Name: idx_ie_cli_error_level_2026_04; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2026_04;


--
-- Name: idx_ie_cli_error_level_2026_05; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2026_05;


--
-- Name: idx_ie_cli_error_level_2026_06; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2026_06;


--
-- Name: idx_ie_cli_error_level_2026_07; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2026_07;


--
-- Name: idx_ie_cli_error_level_2026_08; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2026_08;


--
-- Name: idx_ie_cli_error_level_2026_09; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2026_09;


--
-- Name: idx_ie_cli_error_level_2026_10; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2026_10;


--
-- Name: idx_ie_cli_error_level_2026_11; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2026_11;


--
-- Name: idx_ie_cli_error_level_2026_12; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2026_12;


--
-- Name: idx_ie_cli_error_level_2027_01; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2027_01;


--
-- Name: idx_ie_cli_error_level_2027_02; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2027_02;


--
-- Name: idx_ie_cli_error_level_2027_03; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2027_03;


--
-- Name: idx_ie_cli_error_level_2027_04; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2027_04;


--
-- Name: idx_ie_cli_error_level_2027_05; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2027_05;


--
-- Name: idx_ie_cli_error_level_2027_06; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_2027_06;


--
-- Name: idx_ie_cli_error_level_default; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_error_level_occurred ATTACH PARTITION public.idx_ie_cli_error_level_default;


--
-- Name: idx_ie_cli_occ_2026_02; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2026_02;


--
-- Name: idx_ie_cli_occ_2026_03; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2026_03;


--
-- Name: idx_ie_cli_occ_2026_04; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2026_04;


--
-- Name: idx_ie_cli_occ_2026_05; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2026_05;


--
-- Name: idx_ie_cli_occ_2026_06; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2026_06;


--
-- Name: idx_ie_cli_occ_2026_07; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2026_07;


--
-- Name: idx_ie_cli_occ_2026_08; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2026_08;


--
-- Name: idx_ie_cli_occ_2026_09; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2026_09;


--
-- Name: idx_ie_cli_occ_2026_10; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2026_10;


--
-- Name: idx_ie_cli_occ_2026_11; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2026_11;


--
-- Name: idx_ie_cli_occ_2026_12; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2026_12;


--
-- Name: idx_ie_cli_occ_2027_01; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2027_01;


--
-- Name: idx_ie_cli_occ_2027_02; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2027_02;


--
-- Name: idx_ie_cli_occ_2027_03; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2027_03;


--
-- Name: idx_ie_cli_occ_2027_04; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2027_04;


--
-- Name: idx_ie_cli_occ_2027_05; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2027_05;


--
-- Name: idx_ie_cli_occ_2027_06; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_2027_06;


--
-- Name: idx_ie_cli_occ_default; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ie_cli_occurred_uuid ATTACH PARTITION public.idx_ie_cli_occ_default;


--
-- Name: idx_ie_project_uuid_2026_02; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2026_02;


--
-- Name: idx_ie_project_uuid_2026_03; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2026_03;


--
-- Name: idx_ie_project_uuid_2026_04; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2026_04;


--
-- Name: idx_ie_project_uuid_2026_05; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2026_05;


--
-- Name: idx_ie_project_uuid_2026_06; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2026_06;


--
-- Name: idx_ie_project_uuid_2026_07; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2026_07;


--
-- Name: idx_ie_project_uuid_2026_08; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2026_08;


--
-- Name: idx_ie_project_uuid_2026_09; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2026_09;


--
-- Name: idx_ie_project_uuid_2026_10; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2026_10;


--
-- Name: idx_ie_project_uuid_2026_11; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2026_11;


--
-- Name: idx_ie_project_uuid_2026_12; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2026_12;


--
-- Name: idx_ie_project_uuid_2027_01; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2027_01;


--
-- Name: idx_ie_project_uuid_2027_02; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2027_02;


--
-- Name: idx_ie_project_uuid_2027_03; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2027_03;


--
-- Name: idx_ie_project_uuid_2027_04; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2027_04;


--
-- Name: idx_ie_project_uuid_2027_05; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2027_05;


--
-- Name: idx_ie_project_uuid_2027_06; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_2027_06;


--
-- Name: idx_ie_project_uuid_default; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_project_uuid ATTACH PARTITION public.idx_ie_project_uuid_default;


--
-- Name: idx_ie_release_health_2026_02; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2026_02;


--
-- Name: idx_ie_release_health_2026_03; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2026_03;


--
-- Name: idx_ie_release_health_2026_04; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2026_04;


--
-- Name: idx_ie_release_health_2026_05; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2026_05;


--
-- Name: idx_ie_release_health_2026_06; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2026_06;


--
-- Name: idx_ie_release_health_2026_07; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2026_07;


--
-- Name: idx_ie_release_health_2026_08; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2026_08;


--
-- Name: idx_ie_release_health_2026_09; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2026_09;


--
-- Name: idx_ie_release_health_2026_10; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2026_10;


--
-- Name: idx_ie_release_health_2026_11; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2026_11;


--
-- Name: idx_ie_release_health_2026_12; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2026_12;


--
-- Name: idx_ie_release_health_2027_01; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2027_01;


--
-- Name: idx_ie_release_health_2027_02; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2027_02;


--
-- Name: idx_ie_release_health_2027_03; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2027_03;


--
-- Name: idx_ie_release_health_2027_04; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2027_04;


--
-- Name: idx_ie_release_health_2027_05; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2027_05;


--
-- Name: idx_ie_release_health_2027_06; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_2027_06;


--
-- Name: idx_ie_release_health_default; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_release_health_occurred ATTACH PARTITION public.idx_ie_release_health_default;


--
-- Name: ingest_events_partitioned_2026_02_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2026_02_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2026_02_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2026_02_context_idx;


--
-- Name: ingest_events_partitioned_2026_02_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2026_02_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_02_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2026_02_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2026_02_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2026_02_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2026_02_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2026_02_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2026_02_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2026_02_project_id_idx;


--
-- Name: ingest_events_partitioned_2026_02_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2026_02_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_02_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_02_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_02_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_02_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_02_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2026_02_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_02_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_02_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_02_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2026_02_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2026_02_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2026_02_uuid_idx;


--
-- Name: ingest_events_partitioned_2026_03_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2026_03_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2026_03_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2026_03_context_idx;


--
-- Name: ingest_events_partitioned_2026_03_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2026_03_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_03_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2026_03_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2026_03_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2026_03_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2026_03_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2026_03_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2026_03_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2026_03_project_id_idx;


--
-- Name: ingest_events_partitioned_2026_03_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2026_03_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_03_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_03_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_03_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_03_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_03_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2026_03_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_03_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_03_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_03_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2026_03_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2026_03_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2026_03_uuid_idx;


--
-- Name: ingest_events_partitioned_2026_04_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2026_04_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2026_04_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2026_04_context_idx;


--
-- Name: ingest_events_partitioned_2026_04_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2026_04_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_04_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2026_04_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2026_04_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2026_04_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2026_04_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2026_04_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2026_04_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2026_04_project_id_idx;


--
-- Name: ingest_events_partitioned_2026_04_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2026_04_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_04_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_04_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_04_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_04_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_04_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2026_04_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_04_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_04_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_04_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2026_04_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2026_04_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2026_04_uuid_idx;


--
-- Name: ingest_events_partitioned_2026_05_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2026_05_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2026_05_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2026_05_context_idx;


--
-- Name: ingest_events_partitioned_2026_05_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2026_05_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_05_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2026_05_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2026_05_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2026_05_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2026_05_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2026_05_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2026_05_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2026_05_project_id_idx;


--
-- Name: ingest_events_partitioned_2026_05_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2026_05_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_05_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_05_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_05_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_05_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_05_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2026_05_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_05_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_05_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_05_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2026_05_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2026_05_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2026_05_uuid_idx;


--
-- Name: ingest_events_partitioned_2026_06_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2026_06_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2026_06_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2026_06_context_idx;


--
-- Name: ingest_events_partitioned_2026_06_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2026_06_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_06_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2026_06_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2026_06_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2026_06_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2026_06_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2026_06_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2026_06_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2026_06_project_id_idx;


--
-- Name: ingest_events_partitioned_2026_06_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2026_06_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_06_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_06_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_06_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_06_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_06_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2026_06_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_06_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_06_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_06_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2026_06_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2026_06_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2026_06_uuid_idx;


--
-- Name: ingest_events_partitioned_2026_07_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2026_07_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2026_07_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2026_07_context_idx;


--
-- Name: ingest_events_partitioned_2026_07_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2026_07_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_07_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2026_07_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2026_07_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2026_07_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2026_07_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2026_07_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2026_07_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2026_07_project_id_idx;


--
-- Name: ingest_events_partitioned_2026_07_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2026_07_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_07_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_07_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_07_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_07_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_07_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2026_07_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_07_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_07_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_07_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2026_07_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2026_07_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2026_07_uuid_idx;


--
-- Name: ingest_events_partitioned_2026_08_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2026_08_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2026_08_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2026_08_context_idx;


--
-- Name: ingest_events_partitioned_2026_08_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2026_08_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_08_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2026_08_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2026_08_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2026_08_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2026_08_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2026_08_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2026_08_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2026_08_project_id_idx;


--
-- Name: ingest_events_partitioned_2026_08_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2026_08_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_08_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_08_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_08_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_08_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_08_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2026_08_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_08_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_08_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_08_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2026_08_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2026_08_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2026_08_uuid_idx;


--
-- Name: ingest_events_partitioned_2026_09_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2026_09_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2026_09_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2026_09_context_idx;


--
-- Name: ingest_events_partitioned_2026_09_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2026_09_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_09_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2026_09_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2026_09_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2026_09_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2026_09_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2026_09_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2026_09_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2026_09_project_id_idx;


--
-- Name: ingest_events_partitioned_2026_09_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2026_09_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_09_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_09_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_09_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_09_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_09_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2026_09_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_09_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_09_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_09_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2026_09_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2026_09_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2026_09_uuid_idx;


--
-- Name: ingest_events_partitioned_2026_10_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2026_10_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2026_10_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2026_10_context_idx;


--
-- Name: ingest_events_partitioned_2026_10_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2026_10_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_10_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2026_10_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2026_10_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2026_10_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2026_10_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2026_10_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2026_10_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2026_10_project_id_idx;


--
-- Name: ingest_events_partitioned_2026_10_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2026_10_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_10_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_10_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_10_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_10_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_10_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2026_10_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_10_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_10_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_10_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2026_10_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2026_10_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2026_10_uuid_idx;


--
-- Name: ingest_events_partitioned_2026_11_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2026_11_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2026_11_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2026_11_context_idx;


--
-- Name: ingest_events_partitioned_2026_11_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2026_11_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_11_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2026_11_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2026_11_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2026_11_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2026_11_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2026_11_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2026_11_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2026_11_project_id_idx;


--
-- Name: ingest_events_partitioned_2026_11_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2026_11_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_11_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_11_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_11_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_11_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_11_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2026_11_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_11_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_11_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_11_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2026_11_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2026_11_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2026_11_uuid_idx;


--
-- Name: ingest_events_partitioned_2026_12_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2026_12_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2026_12_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2026_12_context_idx;


--
-- Name: ingest_events_partitioned_2026_12_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2026_12_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_12_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2026_12_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2026_12_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2026_12_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2026_12_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2026_12_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2026_12_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2026_12_project_id_idx;


--
-- Name: ingest_events_partitioned_2026_12_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2026_12_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2026_12_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_12_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_12_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_12_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_12_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2026_12_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_12_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2026_12_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_12_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2026_12_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2026_12_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2026_12_uuid_idx;


--
-- Name: ingest_events_partitioned_2026__project_id_expr_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2026__project_id_expr_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2026_project_id_expr_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2026_project_id_expr_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2026_project_id_expr_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx4; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2026_project_id_expr_occurred_at_idx4;


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx5; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2026_project_id_expr_occurred_at_idx5;


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx6; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2026_project_id_expr_occurred_at_idx6;


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx7; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2026_project_id_expr_occurred_at_idx7;


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx8; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2026_project_id_expr_occurred_at_idx8;


--
-- Name: ingest_events_partitioned_2026_project_id_expr_occurred_at_idx9; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2026_project_id_expr_occurred_at_idx9;


--
-- Name: ingest_events_partitioned_2027_01_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2027_01_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2027_01_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2027_01_context_idx;


--
-- Name: ingest_events_partitioned_2027_01_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2027_01_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_01_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2027_01_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2027_01_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2027_01_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2027_01_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2027_01_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2027_01_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2027_01_project_id_idx;


--
-- Name: ingest_events_partitioned_2027_01_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2027_01_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_01_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_01_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2027_01_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_01_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2027_01_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2027_01_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2027_01_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_01_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2027_01_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2027_01_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2027_01_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2027_01_uuid_idx;


--
-- Name: ingest_events_partitioned_2027_02_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2027_02_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2027_02_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2027_02_context_idx;


--
-- Name: ingest_events_partitioned_2027_02_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2027_02_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_02_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2027_02_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2027_02_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2027_02_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2027_02_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2027_02_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2027_02_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2027_02_project_id_idx;


--
-- Name: ingest_events_partitioned_2027_02_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2027_02_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_02_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_02_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2027_02_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_02_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2027_02_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2027_02_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2027_02_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_02_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2027_02_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2027_02_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2027_02_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2027_02_uuid_idx;


--
-- Name: ingest_events_partitioned_2027_03_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2027_03_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2027_03_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2027_03_context_idx;


--
-- Name: ingest_events_partitioned_2027_03_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2027_03_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_03_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2027_03_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2027_03_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2027_03_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2027_03_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2027_03_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2027_03_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2027_03_project_id_idx;


--
-- Name: ingest_events_partitioned_2027_03_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2027_03_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_03_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_03_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2027_03_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_03_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2027_03_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2027_03_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2027_03_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_03_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2027_03_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2027_03_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2027_03_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2027_03_uuid_idx;


--
-- Name: ingest_events_partitioned_2027_04_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2027_04_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2027_04_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2027_04_context_idx;


--
-- Name: ingest_events_partitioned_2027_04_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2027_04_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_04_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2027_04_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2027_04_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2027_04_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2027_04_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2027_04_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2027_04_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2027_04_project_id_idx;


--
-- Name: ingest_events_partitioned_2027_04_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2027_04_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_04_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_04_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2027_04_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_04_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2027_04_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2027_04_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2027_04_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_04_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2027_04_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2027_04_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2027_04_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2027_04_uuid_idx;


--
-- Name: ingest_events_partitioned_2027_05_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2027_05_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2027_05_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2027_05_context_idx;


--
-- Name: ingest_events_partitioned_2027_05_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2027_05_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_05_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2027_05_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2027_05_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2027_05_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2027_05_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2027_05_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2027_05_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2027_05_project_id_idx;


--
-- Name: ingest_events_partitioned_2027_05_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2027_05_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_05_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_05_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2027_05_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_05_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2027_05_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2027_05_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2027_05_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_05_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2027_05_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2027_05_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2027_05_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2027_05_uuid_idx;


--
-- Name: ingest_events_partitioned_2027_06_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_2027_06_api_key_id_idx;


--
-- Name: ingest_events_partitioned_2027_06_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_2027_06_context_idx;


--
-- Name: ingest_events_partitioned_2027_06_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_2027_06_created_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_06_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_2027_06_error_group_id_idx;


--
-- Name: ingest_events_partitioned_2027_06_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_2027_06_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_2027_06_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_2027_06_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_2027_06_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_2027_06_project_id_idx;


--
-- Name: ingest_events_partitioned_2027_06_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_2027_06_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_2027_06_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_06_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2027_06_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_06_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2027_06_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_2027_06_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2027_06_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_06_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2027_06_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_2027_06_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_2027_06_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_2027_06_uuid_idx;


--
-- Name: ingest_events_partitioned_2027__project_id_expr_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2027__project_id_expr_occurred_at_idx;


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_project_id_expr_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_project_id_expr_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2027_project_id_expr_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx4; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_project_id_expr_occurred_at_idx4;


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx5; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_project_id_expr_occurred_at_idx5;


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx6; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2027_project_id_expr_occurred_at_idx6;


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx7; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_project_id_expr_occurred_at_idx7;


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx8; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_2027_project_id_expr_occurred_at_idx8;


--
-- Name: ingest_events_partitioned_2027_project_id_expr_occurred_at_idx9; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_2027_project_id_expr_occurred_at_idx9;


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred__idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_coalesce_occurred__idx;


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_coalesce_occurred_idx1;


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_coalesce_occurred_idx2;


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_coalesce_occurred_idx3;


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx4; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_coalesce_occurred_idx4;


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx5; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_coalesce_occurred_idx5;


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx6; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_coalesce_occurred_idx6;


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx7; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_coalesce_occurred_idx7;


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx8; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_coalesce_occurred_idx8;


--
-- Name: ingest_events_partitioned_202_project_id_coalesce_occurred_idx9; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_coalesce_occurred_idx9;


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_202_project_id_event_type_occurr_idx1;


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_202_project_id_event_type_occurr_idx2;


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_202_project_id_event_type_occurr_idx3;


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx4; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_202_project_id_event_type_occurr_idx4;


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx5; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_202_project_id_event_type_occurr_idx5;


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx6; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_202_project_id_event_type_occurr_idx6;


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx7; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_202_project_id_event_type_occurr_idx7;


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx8; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_202_project_id_event_type_occurr_idx8;


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurr_idx9; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_202_project_id_event_type_occurr_idx9;


--
-- Name: ingest_events_partitioned_202_project_id_event_type_occurre_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_202_project_id_event_type_occurre_idx;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at__idx1;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at__idx2;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at__idx3;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx4; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at__idx4;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx5; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at__idx5;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx6; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at__idx6;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx7; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at__idx7;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx8; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at__idx8;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at__idx9; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at__idx9;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_i_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_i_idx;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx10; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx10;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx11; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx11;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx12; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx12;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx13; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx13;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx14; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx14;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx15; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx15;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx16; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx16;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx17; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx17;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx18; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx18;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx19; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx19;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx20; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx20;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx21; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx21;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx22; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx22;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx23; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx23;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx24; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx24;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx25; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx25;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx26; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx26;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx27; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx27;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx28; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx28;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx29; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx29;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx30; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx30;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx31; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx31;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx32; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx32;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx33; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx33;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx34; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx34;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx35; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx35;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx36; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx36;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx37; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx37;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx38; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx38;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx39; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx39;


--
-- Name: ingest_events_partitioned_202_project_id_expr_occurred_at_idx40; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_expr_occurred_at_idx40;


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_202_project_id_message_occurred__idx1;


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_202_project_id_message_occurred__idx2;


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_202_project_id_message_occurred__idx3;


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx4; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_202_project_id_message_occurred__idx4;


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx5; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_202_project_id_message_occurred__idx5;


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx6; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_202_project_id_message_occurred__idx6;


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx7; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_202_project_id_message_occurred__idx7;


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx8; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_202_project_id_message_occurred__idx8;


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred__idx9; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_202_project_id_message_occurred__idx9;


--
-- Name: ingest_events_partitioned_202_project_id_message_occurred_a_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_202_project_id_message_occurred_a_idx;


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_nullif_occurred_a_idx1;


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_nullif_occurred_a_idx2;


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_nullif_occurred_a_idx3;


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx4; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_nullif_occurred_a_idx4;


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx5; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_nullif_occurred_a_idx5;


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx6; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_nullif_occurred_a_idx6;


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx7; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_nullif_occurred_a_idx7;


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx8; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_nullif_occurred_a_idx8;


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_a_idx9; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_nullif_occurred_a_idx9;


--
-- Name: ingest_events_partitioned_202_project_id_nullif_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_202_project_id_nullif_occurred_at_idx;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx10; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx10;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx11; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx11;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx12; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx12;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx13; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx13;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx14; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx14;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx15; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx15;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx16; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx16;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx17; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx17;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx18; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx18;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx19; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx19;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx20; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx20;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx21; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx21;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx22; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx22;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx23; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx23;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx24; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx24;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx25; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx25;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx26; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx26;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx27; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx27;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx28; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx28;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx29; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx29;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx30; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx30;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx31; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx31;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx32; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx32;


--
-- Name: ingest_events_partitioned_20_project_id_coalesce_occurred_idx33; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_coalesce_occurred_idx33;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx10; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx10;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx11; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx11;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx12; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx12;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx13; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx13;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx14; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx14;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx15; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx15;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx16; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx16;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx17; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx17;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx18; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx18;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx19; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx19;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx20; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx20;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx21; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx21;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx22; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx22;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx23; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx23;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx24; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx24;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx25; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx25;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx26; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx26;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx27; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx27;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx28; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx28;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx29; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx29;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx30; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx30;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx31; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx31;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx32; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx32;


--
-- Name: ingest_events_partitioned_20_project_id_event_type_occurr_idx33; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_20_project_id_event_type_occurr_idx33;


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx10; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_expr_occurred_at__idx10;


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx11; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_expr_occurred_at__idx11;


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx12; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_expr_occurred_at__idx12;


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx13; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_expr_occurred_at__idx13;


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx14; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_expr_occurred_at__idx14;


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx15; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_expr_occurred_at__idx15;


--
-- Name: ingest_events_partitioned_20_project_id_expr_occurred_at__idx16; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_20_project_id_expr_occurred_at__idx16;


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx10; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_20_project_id_message_occurred__idx10;


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx11; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_20_project_id_message_occurred__idx11;


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx12; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_20_project_id_message_occurred__idx12;


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx13; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_20_project_id_message_occurred__idx13;


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx14; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_20_project_id_message_occurred__idx14;


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx15; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_20_project_id_message_occurred__idx15;


--
-- Name: ingest_events_partitioned_20_project_id_message_occurred__idx16; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_20_project_id_message_occurred__idx16;


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx10; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_nullif_occurred_a_idx10;


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx11; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_nullif_occurred_a_idx11;


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx12; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_nullif_occurred_a_idx12;


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx13; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_nullif_occurred_a_idx13;


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx14; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_nullif_occurred_a_idx14;


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx15; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_nullif_occurred_a_idx15;


--
-- Name: ingest_events_partitioned_20_project_id_nullif_occurred_a_idx16; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_20_project_id_nullif_occurred_a_idx16;


--
-- Name: ingest_events_partitioned_def_project_id_coalesce_occurred__idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_env_cursor ATTACH PARTITION public.ingest_events_partitioned_def_project_id_coalesce_occurred__idx;


--
-- Name: ingest_events_partitioned_def_project_id_coalesce_occurred_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_environment_occurred ATTACH PARTITION public.ingest_events_partitioned_def_project_id_coalesce_occurred_idx1;


--
-- Name: ingest_events_partitioned_def_project_id_event_type_occurr_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_type_retention ATTACH PARTITION public.ingest_events_partitioned_def_project_id_event_type_occurr_idx1;


--
-- Name: ingest_events_partitioned_def_project_id_event_type_occurre_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_occurred_type ATTACH PARTITION public.ingest_events_partitioned_def_project_id_event_type_occurre_idx;


--
-- Name: ingest_events_partitioned_def_project_id_expr_occurred_at_i_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_release_cursor ATTACH PARTITION public.ingest_events_partitioned_def_project_id_expr_occurred_at_i_idx;


--
-- Name: ingest_events_partitioned_def_project_id_message_occurred_a_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_metric_message ATTACH PARTITION public.ingest_events_partitioned_def_project_id_message_occurred_a_idx;


--
-- Name: ingest_events_partitioned_def_project_id_nullif_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_release_occurred ATTACH PARTITION public.ingest_events_partitioned_def_project_id_nullif_occurred_at_idx;


--
-- Name: ingest_events_partitioned_defa_project_id_expr_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_platform_occurred ATTACH PARTITION public.ingest_events_partitioned_defa_project_id_expr_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_defa_project_id_expr_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_service_occurred ATTACH PARTITION public.ingest_events_partitioned_defa_project_id_expr_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_defau_project_id_expr_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_cf_pages_deployment ATTACH PARTITION public.ingest_events_partitioned_defau_project_id_expr_occurred_at_idx;


--
-- Name: ingest_events_partitioned_default_api_key_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_api_key_id ATTACH PARTITION public.ingest_events_partitioned_default_api_key_id_idx;


--
-- Name: ingest_events_partitioned_default_context_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_context_path_ops ATTACH PARTITION public.ingest_events_partitioned_default_context_idx;


--
-- Name: ingest_events_partitioned_default_created_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_retention_created ATTACH PARTITION public.ingest_events_partitioned_default_created_at_id_idx;


--
-- Name: ingest_events_partitioned_default_error_group_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_error_group_id ATTACH PARTITION public.ingest_events_partitioned_default_error_group_id_idx;


--
-- Name: ingest_events_partitioned_default_id_occurred_at_key; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.ingest_events_partitioned_id_occurred_at_key ATTACH PARTITION public.ingest_events_partitioned_default_id_occurred_at_key;


--
-- Name: ingest_events_partitioned_default_project_id_event_type_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_type ATTACH PARTITION public.ingest_events_partitioned_default_project_id_event_type_idx;


--
-- Name: ingest_events_partitioned_default_project_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_id ATTACH PARTITION public.ingest_events_partitioned_default_project_id_idx;


--
-- Name: ingest_events_partitioned_default_project_id_occurred_at_id_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_cursor ATTACH PARTITION public.ingest_events_partitioned_default_project_id_occurred_at_id_idx;


--
-- Name: ingest_events_partitioned_default_project_id_occurred_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_activity_occurred ATTACH PARTITION public.ingest_events_partitioned_default_project_id_occurred_at_idx;


--
-- Name: ingest_events_partitioned_default_project_id_occurred_at_idx1; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_db_query_occurred ATTACH PARTITION public.ingest_events_partitioned_default_project_id_occurred_at_idx1;


--
-- Name: ingest_events_partitioned_default_project_id_occurred_at_idx2; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_transactions ATTACH PARTITION public.ingest_events_partitioned_default_project_id_occurred_at_idx2;


--
-- Name: ingest_events_partitioned_default_project_id_occurred_at_idx3; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_project_occurred ATTACH PARTITION public.ingest_events_partitioned_default_project_id_occurred_at_idx3;


--
-- Name: ingest_events_partitioned_default_project_id_updated_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.idx_ingest_events_part_updated_at ATTACH PARTITION public.ingest_events_partitioned_default_project_id_updated_at_idx;


--
-- Name: ingest_events_partitioned_default_uuid_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_ingest_events_part_uuid ATTACH PARTITION public.ingest_events_partitioned_default_uuid_idx;


--
-- Name: check_in_monitors fk_check_in_monitors_last_event_partition_ref; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_in_monitors
    ADD CONSTRAINT fk_check_in_monitors_last_event_partition_ref FOREIGN KEY (last_event_id, last_event_occurred_at) REFERENCES public.ingest_events(id, occurred_at);


--
-- Name: error_groups fk_error_groups_latest_event_partition_ref; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_groups
    ADD CONSTRAINT fk_error_groups_latest_event_partition_ref FOREIGN KEY (latest_event_id, latest_event_occurred_at) REFERENCES public.ingest_events(id, occurred_at);


--
-- Name: error_occurrences fk_error_occurrences_ingest_event_partition_ref; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_occurrences
    ADD CONSTRAINT fk_error_occurrences_ingest_event_partition_ref FOREIGN KEY (ingest_event_id, ingest_event_occurred_at) REFERENCES public.ingest_events(id, occurred_at);


--
-- Name: ingest_events fk_ingest_events_partitioned_api_keys; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE public.ingest_events
    ADD CONSTRAINT fk_ingest_events_partitioned_api_keys FOREIGN KEY (api_key_id) REFERENCES public.api_keys(id);


--
-- Name: ingest_events fk_ingest_events_partitioned_error_groups; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE public.ingest_events
    ADD CONSTRAINT fk_ingest_events_partitioned_error_groups FOREIGN KEY (error_group_id) REFERENCES public.error_groups(id);


--
-- Name: ingest_events fk_ingest_events_partitioned_projects; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE public.ingest_events
    ADD CONSTRAINT fk_ingest_events_partitioned_projects FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: apple_symbol_artifacts fk_rails_01cd0f3d1e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.apple_symbol_artifacts
    ADD CONSTRAINT fk_rails_01cd0f3d1e FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: instance_setting_changes fk_rails_03b8207dda; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_setting_changes
    ADD CONSTRAINT fk_rails_03b8207dda FOREIGN KEY (actor_id) REFERENCES public.users(id);


--
-- Name: project_source_repositories fk_rails_050fdd9552; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_source_repositories
    ADD CONSTRAINT fk_rails_050fdd9552 FOREIGN KEY (github_installation_id) REFERENCES public.github_installations(id);


--
-- Name: api_keys fk_rails_05cc5a9e37; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT fk_rails_05cc5a9e37 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: evidence_access_audits fk_rails_087bc6a836; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_access_audits
    ADD CONSTRAINT fk_rails_087bc6a836 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: android_mapping_files fk_rails_09c2aa1b48; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.android_mapping_files
    ADD CONSTRAINT fk_rails_09c2aa1b48 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: project_links fk_rails_09f2da4d0f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_links
    ADD CONSTRAINT fk_rails_09f2da4d0f FOREIGN KEY (created_by_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: mobile_ingest_tokens fk_rails_0bc57896ad; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mobile_ingest_tokens
    ADD CONSTRAINT fk_rails_0bc57896ad FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: email_notification_deliveries fk_rails_0bf84f58c1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_notification_deliveries
    ADD CONSTRAINT fk_rails_0bf84f58c1 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: error_groups fk_rails_0c893a4445; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_groups
    ADD CONSTRAINT fk_rails_0c893a4445 FOREIGN KEY (assigned_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: project_retention_runs fk_rails_0eeee5ee6f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_retention_runs
    ADD CONSTRAINT fk_rails_0eeee5ee6f FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: project_setup_steps fk_rails_1573e4d309; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_setup_steps
    ADD CONSTRAINT fk_rails_1573e4d309 FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: project_memberships fk_rails_18b611e244; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_memberships
    ADD CONSTRAINT fk_rails_18b611e244 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: instance_settings fk_rails_1c4ca29324; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_settings
    ADD CONSTRAINT fk_rails_1c4ca29324 FOREIGN KEY (updated_by_user_id) REFERENCES public.users(id);


--
-- Name: telemetry_archives fk_rails_1cd18b44fa; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_archives
    ADD CONSTRAINT fk_rails_1cd18b44fa FOREIGN KEY (project_retention_run_id) REFERENCES public.project_retention_runs(id) ON DELETE SET NULL;


--
-- Name: telemetry_deliveries fk_rails_1e5e533db7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_deliveries
    ADD CONSTRAINT fk_rails_1e5e533db7 FOREIGN KEY (telemetry_outbox_event_id) REFERENCES public.telemetry_outbox_events(id) ON DELETE CASCADE;


--
-- Name: project_setup_steps fk_rails_1ea24c9aa7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_setup_steps
    ADD CONSTRAINT fk_rails_1ea24c9aa7 FOREIGN KEY (decided_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: project_deployments fk_rails_1f89aeb07e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_deployments
    ADD CONSTRAINT fk_rails_1f89aeb07e FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: project_notification_preferences fk_rails_2c7979b0ad; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_notification_preferences
    ADD CONSTRAINT fk_rails_2c7979b0ad FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: error_groups fk_rails_2e1f89a5fa; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_groups
    ADD CONSTRAINT fk_rails_2e1f89a5fa FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: notification_intents fk_rails_2e98005306; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_intents
    ADD CONSTRAINT fk_rails_2e98005306 FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: evidence_access_audits fk_rails_303b444d55; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evidence_access_audits
    ADD CONSTRAINT fk_rails_303b444d55 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: email_notification_deliveries fk_rails_3155e737db; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_notification_deliveries
    ADD CONSTRAINT fk_rails_3155e737db FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: api_keys fk_rails_32c28d0dc2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT fk_rails_32c28d0dc2 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: project_links fk_rails_35322176e3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_links
    ADD CONSTRAINT fk_rails_35322176e3 FOREIGN KEY (source_project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: project_source_repositories fk_rails_3e5e3e3141; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_source_repositories
    ADD CONSTRAINT fk_rails_3e5e3e3141 FOREIGN KEY (github_repository_id) REFERENCES public.github_repositories(id);


--
-- Name: trace_spans fk_rails_401b288d25; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trace_spans
    ADD CONSTRAINT fk_rails_401b288d25 FOREIGN KEY (api_key_id) REFERENCES public.api_keys(id);


--
-- Name: project_purges fk_rails_485ee89717; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_purges
    ADD CONSTRAINT fk_rails_485ee89717 FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE SET NULL;


--
-- Name: github_repositories fk_rails_4b5b7ee569; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.github_repositories
    ADD CONSTRAINT fk_rails_4b5b7ee569 FOREIGN KEY (github_installation_id) REFERENCES public.github_installations(id);


--
-- Name: github_installations fk_rails_4d0e25c6f8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.github_installations
    ADD CONSTRAINT fk_rails_4d0e25c6f8 FOREIGN KEY (installed_by_id) REFERENCES public.users(id);


--
-- Name: telemetry_projection_batches fk_rails_4e83895ce5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_projection_batches
    ADD CONSTRAINT fk_rails_4e83895ce5 FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: cli_device_authorizations fk_rails_57e8eeff05; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cli_device_authorizations
    ADD CONSTRAINT fk_rails_57e8eeff05 FOREIGN KEY (cli_access_token_id) REFERENCES public.cli_access_tokens(id);


--
-- Name: installations fk_rails_5ce47cd5a3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.installations
    ADD CONSTRAINT fk_rails_5ce47cd5a3 FOREIGN KEY (self_monitoring_api_key_id) REFERENCES public.api_keys(id) ON DELETE SET NULL;


--
-- Name: project_deployments fk_rails_5cf5091a89; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_deployments
    ADD CONSTRAINT fk_rails_5cf5091a89 FOREIGN KEY (project_source_repository_id) REFERENCES public.project_source_repositories(id);


--
-- Name: ingest_events_unpartitioned_backup fk_rails_63e91c7aa9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_unpartitioned_backup
    ADD CONSTRAINT fk_rails_63e91c7aa9 FOREIGN KEY (error_group_id) REFERENCES public.error_groups(id);


--
-- Name: project_github_installations fk_rails_65890f22d9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_github_installations
    ADD CONSTRAINT fk_rails_65890f22d9 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: installation_steps fk_rails_6c17023cc5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.installation_steps
    ADD CONSTRAINT fk_rails_6c17023cc5 FOREIGN KEY (last_verified_by_user_id) REFERENCES public.users(id);


--
-- Name: installations fk_rails_6db8fdfa33; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.installations
    ADD CONSTRAINT fk_rails_6db8fdfa33 FOREIGN KEY (self_monitoring_project_id) REFERENCES public.projects(id) ON DELETE SET NULL;


--
-- Name: email_notification_deliveries fk_rails_73897ec334; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_notification_deliveries
    ADD CONSTRAINT fk_rails_73897ec334 FOREIGN KEY (error_group_id) REFERENCES public.error_groups(id);


--
-- Name: error_group_external_links fk_rails_7624c0ac28; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_group_external_links
    ADD CONSTRAINT fk_rails_7624c0ac28 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: notification_evaluations fk_rails_7942b310cd; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_evaluations
    ADD CONSTRAINT fk_rails_7942b310cd FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: installation_steps fk_rails_798f5496b0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.installation_steps
    ADD CONSTRAINT fk_rails_798f5496b0 FOREIGN KEY (installation_id) REFERENCES public.installations(id);


--
-- Name: ingest_events_unpartitioned_backup fk_rails_7af152c71f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_unpartitioned_backup
    ADD CONSTRAINT fk_rails_7af152c71f FOREIGN KEY (api_key_id) REFERENCES public.api_keys(id);


--
-- Name: notification_intents fk_rails_7f9d1b714f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_intents
    ADD CONSTRAINT fk_rails_7f9d1b714f FOREIGN KEY (error_group_id) REFERENCES public.error_groups(id) ON DELETE CASCADE;


--
-- Name: project_retention_policies fk_rails_81cdd6d032; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_retention_policies
    ADD CONSTRAINT fk_rails_81cdd6d032 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: project_memberships fk_rails_86b046ec96; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_memberships
    ADD CONSTRAINT fk_rails_86b046ec96 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: apple_symbol_artifacts fk_rails_8d97b5a7f9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.apple_symbol_artifacts
    ADD CONSTRAINT fk_rails_8d97b5a7f9 FOREIGN KEY (uploaded_by_id) REFERENCES public.users(id);


--
-- Name: telemetry_deliveries fk_rails_8e361121d8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_deliveries
    ADD CONSTRAINT fk_rails_8e361121d8 FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: error_group_external_links fk_rails_8e4514ec2a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_group_external_links
    ADD CONSTRAINT fk_rails_8e4514ec2a FOREIGN KEY (error_group_id) REFERENCES public.error_groups(id);


--
-- Name: trace_spans fk_rails_901bab7c48; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trace_spans
    ADD CONSTRAINT fk_rails_901bab7c48 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: error_groups fk_rails_a1ec8ce518; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_groups
    ADD CONSTRAINT fk_rails_a1ec8ce518 FOREIGN KEY (assigned_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: error_group_external_links fk_rails_a3a36eaa76; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_group_external_links
    ADD CONSTRAINT fk_rails_a3a36eaa76 FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: project_purge_steps fk_rails_a3d6604904; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_purge_steps
    ADD CONSTRAINT fk_rails_a3d6604904 FOREIGN KEY (project_purge_id) REFERENCES public.project_purges(id) ON DELETE CASCADE;


--
-- Name: project_github_installations fk_rails_a87135db59; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_github_installations
    ADD CONSTRAINT fk_rails_a87135db59 FOREIGN KEY (github_installation_id) REFERENCES public.github_installations(id);


--
-- Name: telemetry_archive_objects fk_rails_a9af2fb02e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_archive_objects
    ADD CONSTRAINT fk_rails_a9af2fb02e FOREIGN KEY (telemetry_archive_id) REFERENCES public.telemetry_archives(id) ON DELETE CASCADE;


--
-- Name: ingest_events_unpartitioned_backup fk_rails_ada86cb38d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingest_events_unpartitioned_backup
    ADD CONSTRAINT fk_rails_ada86cb38d FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: telemetry_projection_watermarks fk_rails_af9f667a8b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_projection_watermarks
    ADD CONSTRAINT fk_rails_af9f667a8b FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: project_deployments fk_rails_b1f64fa257; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_deployments
    ADD CONSTRAINT fk_rails_b1f64fa257 FOREIGN KEY (github_repository_id) REFERENCES public.github_repositories(id);


--
-- Name: project_link_audits fk_rails_b49677a02e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_link_audits
    ADD CONSTRAINT fk_rails_b49677a02e FOREIGN KEY (target_project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: telemetry_idempotency_keys fk_rails_b6d6b7f34a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_idempotency_keys
    ADD CONSTRAINT fk_rails_b6d6b7f34a FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: projects fk_rails_b872a6760a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.projects
    ADD CONSTRAINT fk_rails_b872a6760a FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: installations fk_rails_ba5b1bba01; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.installations
    ADD CONSTRAINT fk_rails_ba5b1bba01 FOREIGN KEY (claimed_by_user_id) REFERENCES public.users(id);


--
-- Name: project_link_audits fk_rails_bd00ea9ccb; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_link_audits
    ADD CONSTRAINT fk_rails_bd00ea9ccb FOREIGN KEY (actor_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: project_integration_settings fk_rails_c86e5b4a54; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_integration_settings
    ADD CONSTRAINT fk_rails_c86e5b4a54 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: project_notification_preferences fk_rails_c997cb59bb; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_notification_preferences
    ADD CONSTRAINT fk_rails_c997cb59bb FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: project_github_installations fk_rails_ce98bc6cb1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_github_installations
    ADD CONSTRAINT fk_rails_ce98bc6cb1 FOREIGN KEY (linked_by_id) REFERENCES public.users(id);


--
-- Name: project_link_audits fk_rails_ceb396438a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_link_audits
    ADD CONSTRAINT fk_rails_ceb396438a FOREIGN KEY (source_project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: telemetry_outbox_events fk_rails_d1f53a799b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_outbox_events
    ADD CONSTRAINT fk_rails_d1f53a799b FOREIGN KEY (project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: cli_access_tokens fk_rails_d295f5f850; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cli_access_tokens
    ADD CONSTRAINT fk_rails_d295f5f850 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: error_occurrences fk_rails_d7c10605c5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_occurrences
    ADD CONSTRAINT fk_rails_d7c10605c5 FOREIGN KEY (error_group_id) REFERENCES public.error_groups(id);


--
-- Name: telemetry_archives fk_rails_d7de98b3b0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_archives
    ADD CONSTRAINT fk_rails_d7de98b3b0 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: mobile_event_enrichments fk_rails_d93655f704; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mobile_event_enrichments
    ADD CONSTRAINT fk_rails_d93655f704 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: project_links fk_rails_da5af476a0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_links
    ADD CONSTRAINT fk_rails_da5af476a0 FOREIGN KEY (target_project_id) REFERENCES public.projects(id) ON DELETE CASCADE;


--
-- Name: notification_evaluations fk_rails_dd24053c87; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_evaluations
    ADD CONSTRAINT fk_rails_dd24053c87 FOREIGN KEY (error_group_id) REFERENCES public.error_groups(id) ON DELETE CASCADE;


--
-- Name: project_source_repositories fk_rails_dd26daa789; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_source_repositories
    ADD CONSTRAINT fk_rails_dd26daa789 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: instance_setting_previous_values fk_rails_e25ac0ced9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_setting_previous_values
    ADD CONSTRAINT fk_rails_e25ac0ced9 FOREIGN KEY (saved_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: telemetry_outbox_events fk_rails_e8d3bab506; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.telemetry_outbox_events
    ADD CONSTRAINT fk_rails_e8d3bab506 FOREIGN KEY (telemetry_idempotency_key_id) REFERENCES public.telemetry_idempotency_keys(id) ON DELETE CASCADE;


--
-- Name: project_purges fk_rails_ebc568b680; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.project_purges
    ADD CONSTRAINT fk_rails_ebc568b680 FOREIGN KEY (requested_by_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: check_in_monitors fk_rails_f305160af5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_in_monitors
    ADD CONSTRAINT fk_rails_f305160af5 FOREIGN KEY (project_id) REFERENCES public.projects(id);


--
-- Name: android_mapping_files fk_rails_f45e32cf6f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.android_mapping_files
    ADD CONSTRAINT fk_rails_f45e32cf6f FOREIGN KEY (uploaded_by_id) REFERENCES public.users(id);


--
-- Name: mobile_ingest_tokens fk_rails_f599113ac4; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.mobile_ingest_tokens
    ADD CONSTRAINT fk_rails_f599113ac4 FOREIGN KEY (api_key_id) REFERENCES public.api_keys(id);


--
-- Name: cli_device_authorizations fk_rails_f74cfc2adf; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cli_device_authorizations
    ADD CONSTRAINT fk_rails_f74cfc2adf FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: notification_intents fk_rails_f9cefa944c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_intents
    ADD CONSTRAINT fk_rails_f9cefa944c FOREIGN KEY (check_in_monitor_id) REFERENCES public.check_in_monitors(id) ON DELETE CASCADE;


--
-- Name: user_notification_dismissals fk_rails_feaaa03c25; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_notification_dismissals
    ADD CONSTRAINT fk_rails_feaaa03c25 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: instance_setting_drafts fk_rails_ffc76f626a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.instance_setting_drafts
    ADD CONSTRAINT fk_rails_ffc76f626a FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261230180000'),
('20261230120000'),
('20261218020000'),
('20261023200000'),
('20261023120000'),
('20260929120000'),
('20260925120000'),
('20260924121000'),
('20260924120000'),
('20260911190000'),
('20260911180000'),
('20260811120000'),
('20260809230000'),
('20260809220000'),
('20260809210000'),
('20260809200000'),
('20260809180000'),
('20260809170000'),
('20260809121000'),
('20260809120000'),
('20260808161000'),
('20260808160000'),
('20260808150000'),
('20260808140000'),
('20260808130100'),
('20260808130000'),
('20260808120100'),
('20260808120000'),
('20260727010000'),
('20260726174000'),
('20260726173000'),
('20260726170000'),
('20260725120000'),
('20260724130000'),
('20260724120000'),
('20260701193000'),
('20260701190000'),
('20260620183000'),
('20260620180000'),
('20260618170000'),
('20260618161000'),
('20260618152000'),
('20260618150000'),
('20260618143000'),
('20260618142000'),
('20260618141000'),
('20260618140000'),
('20260613133000'),
('20260613124500'),
('20260613123000'),
('20260613120000'),
('20260601223000'),
('20260601221000'),
('20260523210500'),
('20260523120000'),
('20260522234000'),
('20260522231500'),
('20260522224500'),
('20260522223000'),
('20260522210000'),
('20260521201500'),
('20260521195000'),
('20260521153000'),
('20260510171000'),
('20260510170000'),
('20260510163000'),
('20260510161000'),
('20260510154000'),
('20260510150000'),
('20260509120001'),
('20260509120000'),
('20260421185034'),
('20260417113000'),
('20260417110000'),
('20260302100000'),
('20260226120002'),
('20260226120001'),
('20260226120000'),
('20260215093000'),
('20260215084500'),
('20260215081500'),
('20260215074500'),
('20260215060000'),
('20260215025031'),
('20260215025030'),
('20260215025029'),
('20260215025023');


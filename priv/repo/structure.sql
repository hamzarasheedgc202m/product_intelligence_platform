--
-- PostgreSQL database dump
--

\restrict e6uhFzcK0ALZOvaLDBOeu5DppYbER9idQQNylwJUFTyqvTLUKqVBFKBrODZT5Yi

-- Dumped from database version 16.14 (Ubuntu 16.14-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.14 (Ubuntu 16.14-0ubuntu0.24.04.1)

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
-- Name: oban_job_state; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.oban_job_state AS ENUM (
    'available',
    'suspended',
    'scheduled',
    'executing',
    'retryable',
    'completed',
    'discarded',
    'cancelled'
);


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: acquisition_jobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.acquisition_jobs (
    id uuid NOT NULL,
    connector_id uuid,
    status character varying(255),
    attempts integer DEFAULT 0,
    started_at timestamp(0) without time zone,
    finished_at timestamp(0) without time zone,
    meta jsonb,
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: acquisition_products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.acquisition_products (
    id uuid NOT NULL,
    sku character varying(255),
    barcode character varying(255),
    name character varying(255),
    brand character varying(255),
    category character varying(255),
    subcategory character varying(255),
    description text,
    attributes jsonb,
    confidence_score double precision DEFAULT 0.0,
    source_count integer DEFAULT 0,
    inserted_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);


--
-- Name: ai_outputs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_outputs (
    id uuid NOT NULL,
    output_type character varying(255) NOT NULL,
    status character varying(255) DEFAULT 'pending'::character varying,
    content jsonb,
    raw_response text,
    model_used character varying(255),
    prompt_tokens integer,
    completion_tokens integer,
    generation_ms integer,
    error_message text,
    version integer DEFAULT 1,
    product_id uuid NOT NULL,
    requested_by uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: analysis_worker_results; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.analysis_worker_results (
    id uuid NOT NULL,
    run_id uuid NOT NULL,
    worker_key character varying(255) NOT NULL,
    status character varying(255) DEFAULT 'pending'::character varying NOT NULL,
    result_data jsonb DEFAULT '{}'::jsonb,
    error_message text,
    started_at timestamp without time zone,
    completed_at timestamp without time zone,
    duration_ms integer,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    confidence_score integer,
    failure_reason text,
    retry_count integer DEFAULT 0,
    status_detail character varying(255) DEFAULT NULL::character varying,
    data_sources text[] DEFAULT ARRAY[]::text[],
    module_number integer
);


--
-- Name: api_providers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.api_providers (
    id uuid NOT NULL,
    name character varying(255) NOT NULL,
    version character varying(255),
    auth_type character varying(255),
    rate_limits jsonb,
    daily_limit integer,
    monthly_limit integer,
    cost_per_month numeric,
    status character varying(255) DEFAULT 'active'::character varying,
    owner character varying(255),
    support_contact character varying(255),
    documentation_url character varying(255),
    production_url character varying(255),
    sandbox_url character varying(255),
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: api_quotas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.api_quotas (
    id uuid NOT NULL,
    api_provider_id uuid,
    connector_id uuid,
    period character varying(255) DEFAULT 'daily'::character varying NOT NULL,
    limit_value integer NOT NULL,
    used_value integer DEFAULT 0,
    period_start timestamp(0) without time zone NOT NULL,
    period_end timestamp(0) without time zone NOT NULL,
    is_exceeded boolean DEFAULT false,
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: api_usage_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.api_usage_logs (
    id uuid NOT NULL,
    api_provider_id uuid,
    connector_id uuid,
    endpoint character varying(255),
    method character varying(255),
    status_code integer,
    response_time_ms integer,
    request_size_bytes integer,
    response_size_bytes integer,
    cost numeric DEFAULT 0,
    error_message text,
    metadata jsonb DEFAULT '{}'::jsonb,
    used_at timestamp(0) without time zone NOT NULL,
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: approval_workflows; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.approval_workflows (
    id uuid NOT NULL,
    status character varying(255) DEFAULT 'pending'::character varying NOT NULL,
    current_stage integer DEFAULT 1 NOT NULL,
    completed_at timestamp without time zone,
    product_id uuid NOT NULL,
    product_score_id uuid,
    initiated_by uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: audit_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_logs (
    id uuid NOT NULL,
    action character varying(255) NOT NULL,
    resource_type character varying(255) NOT NULL,
    resource_id uuid,
    metadata jsonb,
    ip_address character varying(255),
    user_agent character varying(255),
    performed_at timestamp without time zone NOT NULL,
    user_id uuid,
    inserted_at timestamp without time zone NOT NULL
);


--
-- Name: certifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.certifications (
    id uuid NOT NULL,
    code character varying(255) NOT NULL,
    name character varying(255) NOT NULL,
    issuing_body character varying(255),
    description character varying(255),
    is_active boolean DEFAULT true,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: competitor_results; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.competitor_results (
    id uuid NOT NULL,
    run_id uuid NOT NULL,
    competitor_name character varying(255),
    positioning character varying(255),
    market_share character varying(255),
    signals jsonb DEFAULT '{}'::jsonb,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: connector_health_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.connector_health_logs (
    id uuid NOT NULL,
    connector_id uuid,
    status character varying(255) NOT NULL,
    response_time_ms integer,
    error_message text,
    check_type character varying(255) DEFAULT 'health_check'::character varying,
    metadata jsonb DEFAULT '{}'::jsonb,
    checked_at timestamp(0) without time zone NOT NULL,
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: connectors; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.connectors (
    id uuid NOT NULL,
    name character varying(255) NOT NULL,
    connector_type character varying(255) NOT NULL,
    config jsonb NOT NULL,
    auth jsonb,
    schedule jsonb,
    rate_limits jsonb,
    health character varying(255) DEFAULT 'unknown'::character varying,
    trust_score double precision DEFAULT 0.0,
    data_quality_score double precision DEFAULT 0.0,
    last_sync_at timestamp(0) without time zone,
    last_sync_duration_ms integer,
    error_history jsonb DEFAULT '{}'::jsonb,
    priority integer DEFAULT 100,
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: countries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.countries (
    id uuid NOT NULL,
    code character varying(2) NOT NULL,
    name character varying(255) NOT NULL,
    name_ar character varying(255),
    region character varying(255),
    is_active boolean DEFAULT true,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: erp_product_mappings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_product_mappings (
    id uuid NOT NULL,
    erp_item_code character varying(255) NOT NULL,
    erp_item_name character varying(255),
    last_synced_at timestamp without time zone,
    sync_count integer DEFAULT 1,
    product_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: erp_sync_jobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.erp_sync_jobs (
    id uuid NOT NULL,
    status character varying(255) DEFAULT 'pending'::character varying,
    erp_item_code character varying(255),
    payload_sent jsonb,
    response_received jsonb,
    error_message text,
    attempt_number integer DEFAULT 1,
    started_at timestamp without time zone,
    completed_at timestamp without time zone,
    product_id uuid NOT NULL,
    triggered_by uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: error_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.error_logs (
    id uuid NOT NULL,
    source character varying(255) NOT NULL,
    source_id uuid,
    error_type character varying(255) NOT NULL,
    error_message text NOT NULL,
    stacktrace text,
    context jsonb DEFAULT '{}'::jsonb,
    severity character varying(255) DEFAULT 'error'::character varying,
    resolved boolean DEFAULT false,
    resolved_at timestamp(0) without time zone,
    resolved_by_user_id uuid,
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: manual_uploads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.manual_uploads (
    id uuid NOT NULL,
    upload_type character varying(255) NOT NULL,
    file_name character varying(255) NOT NULL,
    file_path text NOT NULL,
    file_size integer,
    content_type character varying(255),
    status character varying(255) DEFAULT 'uploaded'::character varying,
    processing_result jsonb,
    extracted_data jsonb,
    error text,
    notes text,
    research_job_id uuid,
    uploaded_by_user_id uuid,
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: market_intelligence_snapshots; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.market_intelligence_snapshots (
    id uuid NOT NULL,
    run_id uuid NOT NULL,
    product_name character varying(255) NOT NULL,
    score_overall integer,
    score_demand integer,
    score_competition integer,
    score_supplier integer,
    score_availability integer,
    score_trend integer,
    confidence_score integer,
    recommendation character varying(255),
    snapshot_data jsonb DEFAULT '{}'::jsonb,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: normalized_market_listings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.normalized_market_listings (
    id uuid NOT NULL,
    product_name character varying(255),
    title text,
    url text,
    platform character varying(255),
    seller character varying(255),
    manufacturer character varying(255),
    weight_grams integer,
    package_size character varying(255),
    price_cents bigint,
    currency character varying(255),
    price_per_kg_cents bigint,
    availability character varying(255),
    rating double precision,
    reviews_count integer,
    source character varying(255),
    fetched_at timestamp without time zone,
    raw_data jsonb,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    supplier_id uuid
);


--
-- Name: normalized_products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.normalized_products (
    id uuid NOT NULL,
    product_id uuid,
    source_product_id uuid,
    connector_id uuid,
    research_job_id uuid,
    product_name character varying(255) NOT NULL,
    brand character varying(255),
    category character varying(255),
    subcategory character varying(255),
    sku character varying(255),
    barcode character varying(255),
    price numeric,
    currency character varying(255) DEFAULT 'PKR'::character varying,
    stock_status character varying(255),
    country_of_origin character varying(255),
    supplier_name character varying(255),
    supplier_url text,
    image_url text,
    description text,
    ingredients text,
    nutrition_facts jsonb,
    certifications character varying(255)[] DEFAULT ARRAY[]::character varying[],
    warranty_info text,
    tags character varying(255)[] DEFAULT ARRAY[]::character varying[],
    source_url text,
    source_type character varying(255),
    collected_at timestamp(0) without time zone,
    confidence_score double precision DEFAULT 0.0,
    validation_status character varying(255) DEFAULT 'pending'::character varying,
    normalization_status character varying(255) DEFAULT 'pending'::character varying,
    raw_data jsonb,
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    id uuid NOT NULL,
    type character varying(255) NOT NULL,
    title character varying(255) NOT NULL,
    message text NOT NULL,
    link_url character varying(255),
    read_at timestamp without time zone,
    metadata jsonb DEFAULT '{}'::jsonb,
    user_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL
);


--
-- Name: oban_jobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oban_jobs (
    id bigint NOT NULL,
    state public.oban_job_state DEFAULT 'available'::public.oban_job_state NOT NULL,
    queue text DEFAULT 'default'::text NOT NULL,
    worker text NOT NULL,
    args jsonb DEFAULT '{}'::jsonb NOT NULL,
    errors jsonb[] DEFAULT ARRAY[]::jsonb[] NOT NULL,
    attempt integer DEFAULT 0 NOT NULL,
    max_attempts integer DEFAULT 20 NOT NULL,
    inserted_at timestamp without time zone DEFAULT timezone('UTC'::text, now()) NOT NULL,
    scheduled_at timestamp without time zone DEFAULT timezone('UTC'::text, now()) NOT NULL,
    attempted_at timestamp without time zone,
    completed_at timestamp without time zone,
    attempted_by text[],
    discarded_at timestamp without time zone,
    priority integer DEFAULT 0 NOT NULL,
    tags text[] DEFAULT ARRAY[]::text[],
    meta jsonb DEFAULT '{}'::jsonb,
    cancelled_at timestamp without time zone,
    CONSTRAINT attempt_range CHECK (((attempt >= 0) AND (attempt <= max_attempts))),
    CONSTRAINT positive_max_attempts CHECK ((max_attempts > 0)),
    CONSTRAINT queue_length CHECK (((char_length(queue) > 0) AND (char_length(queue) < 128))),
    CONSTRAINT worker_length CHECK (((char_length(worker) > 0) AND (char_length(worker) < 128)))
);


--
-- Name: TABLE oban_jobs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.oban_jobs IS '14';


--
-- Name: oban_jobs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.oban_jobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: oban_jobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.oban_jobs_id_seq OWNED BY public.oban_jobs.id;


--
-- Name: oban_peers; Type: TABLE; Schema: public; Owner: -
--

CREATE UNLOGGED TABLE public.oban_peers (
    name text NOT NULL,
    node text NOT NULL,
    started_at timestamp without time zone NOT NULL,
    expires_at timestamp without time zone NOT NULL
);


--
-- Name: product_analysis_runs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_analysis_runs (
    id uuid NOT NULL,
    product_name character varying(255) NOT NULL,
    product_id uuid,
    triggered_by uuid,
    status character varying(255) DEFAULT 'pending'::character varying NOT NULL,
    total_workers integer DEFAULT 20 NOT NULL,
    completed_workers integer DEFAULT 0 NOT NULL,
    failed_workers integer DEFAULT 0 NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    started_at timestamp without time zone,
    completed_at timestamp without time zone,
    error_message text,
    analysis_data jsonb DEFAULT '{}'::jsonb,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    completion_notes text,
    modules_completed integer DEFAULT 0,
    modules_failed integer DEFAULT 0
);


--
-- Name: product_categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_categories (
    id uuid NOT NULL,
    name character varying(255) NOT NULL,
    name_ar character varying(255),
    slug character varying(255) NOT NULL,
    description character varying(255),
    level integer DEFAULT 1,
    sort_order integer DEFAULT 0,
    is_active boolean DEFAULT true,
    parent_id uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: product_images; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_images (
    id uuid NOT NULL,
    url character varying(255) NOT NULL,
    thumbnail_url character varying(255),
    alt_text character varying(255),
    sort_order integer DEFAULT 0,
    is_primary boolean DEFAULT false,
    s3_key character varying(255) NOT NULL,
    product_id uuid NOT NULL,
    uploaded_by_user_id uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: product_intelligence_reports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_intelligence_reports (
    id uuid NOT NULL,
    run_id uuid NOT NULL,
    product_name character varying(255) NOT NULL,
    overall_score integer,
    demand_score integer,
    competition_score integer,
    supplier_score integer,
    availability_score integer,
    price_stability_score integer,
    storage_score integer,
    packaging_score integer,
    marketing_score integer,
    risk_score integer,
    growth_score integer,
    trend_score integer,
    brand_opportunity_score integer,
    recommendation character varying(255),
    confidence_score integer,
    retail_price_low numeric(10,2),
    retail_price_high numeric(10,2),
    retail_price_avg numeric(10,2),
    wholesale_price_low numeric(10,2),
    wholesale_price_high numeric(10,2),
    estimated_gross_margin numeric(5,2),
    estimated_net_margin numeric(5,2),
    estimated_roi numeric(5,2),
    category character varying(255),
    subcategory character varying(255),
    product_type character varying(255),
    industry character varying(255),
    keywords character varying(255)[],
    synonyms character varying(255)[],
    trend_direction character varying(255),
    trend_period character varying(255),
    seasonality character varying(255),
    target_audience character varying(255),
    risk_level character varying(255),
    storage_type character varying(255),
    storage_temp character varying(255),
    shelf_life character varying(255),
    executive_summary text,
    swot_analysis jsonb,
    business_opportunity text,
    risk_summary text,
    marketing_strategy text,
    launch_strategy text,
    pricing_recommendation text,
    full_report_data jsonb DEFAULT '{}'::jsonb,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: product_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_profiles (
    id uuid NOT NULL,
    completion_percentage integer DEFAULT 0 NOT NULL,
    version_number integer DEFAULT 1 NOT NULL,
    notes text,
    last_saved_at timestamp without time zone,
    product_id uuid NOT NULL,
    created_by uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: product_scores; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_scores (
    id uuid NOT NULL,
    market_potential integer,
    financial_viability integer,
    supplier_reliability integer,
    regulatory_compliance integer,
    profit_margin integer,
    demand_confidence integer,
    storage_feasibility integer,
    brand_fit integer,
    risk_level integer,
    time_to_market integer,
    sustainability integer,
    final_score integer NOT NULL,
    recommendation character varying(255) NOT NULL,
    scored_at timestamp without time zone,
    score_version integer DEFAULT 1,
    product_profile_id uuid NOT NULL,
    calculated_by uuid,
    weight_config_id uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: product_sources; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_sources (
    id uuid NOT NULL,
    product_id uuid,
    connector_id uuid,
    source_url text,
    payload jsonb,
    collected_at timestamp(0) without time zone,
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: product_tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_tags (
    product_id uuid NOT NULL,
    tag_id uuid NOT NULL
);


--
-- Name: product_variants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product_variants (
    id uuid NOT NULL,
    sku_suffix character varying(255),
    name character varying(255) NOT NULL,
    barcode character varying(255),
    weight_g numeric,
    volume_ml numeric,
    pack_size integer,
    is_active boolean DEFAULT true,
    product_id uuid NOT NULL,
    unit_of_measure_id uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.products (
    id uuid NOT NULL,
    sku character varying(255),
    slug character varying(255),
    name character varying(255) NOT NULL,
    name_ar character varying(255),
    brand character varying(255),
    barcode character varying(255),
    description text,
    description_ar text,
    status character varying(255) DEFAULT 'draft'::character varying NOT NULL,
    product_type character varying(255) DEFAULT 'physical'::character varying NOT NULL,
    origin_country character varying(255),
    launch_date date,
    archived_at timestamp without time zone,
    erp_item_code character varying(255),
    erp_synced_at timestamp without time zone,
    category_id uuid,
    created_by uuid,
    assigned_to uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_basic_info; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_basic_info (
    id uuid NOT NULL,
    product_full_name character varying(255),
    product_description text,
    product_category character varying(255),
    product_subcategory character varying(255),
    target_market character varying(255),
    unique_selling_points character varying(255)[] DEFAULT ARRAY[]::character varying[],
    origin_country character varying(255),
    manufacturer_name character varying(255),
    manufacturer_website character varying(255),
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_brand_marketing; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_brand_marketing (
    id uuid NOT NULL,
    brand_positioning text,
    marketing_channels character varying(255)[] DEFAULT ARRAY[]::character varying[],
    digital_presence jsonb,
    packaging_design_ready boolean DEFAULT false,
    influencer_strategy text,
    promotional_budget_sar numeric,
    launch_strategy text,
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_compliance; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_compliance (
    id uuid NOT NULL,
    regulatory_approvals character varying(255)[] DEFAULT ARRAY[]::character varying[],
    restricted_ingredients text,
    halal_status character varying(255),
    country_restrictions character varying(255)[] DEFAULT ARRAY[]::character varying[],
    import_license_required boolean DEFAULT false,
    compliance_notes text,
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_demand; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_demand (
    id uuid NOT NULL,
    monthly_forecast_units integer,
    seasonality_pattern character varying(255),
    peak_season_months character varying(255)[] DEFAULT ARRAY[]::character varying[],
    demand_trend character varying(255),
    market_size_sar numeric,
    demand_drivers text,
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    market_size_pkr numeric(18,2),
    search_volume_monthly integer,
    need_category character varying(255)
);


--
-- Name: profile_financials; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_financials (
    id uuid NOT NULL,
    projected_monthly_revenue_sar numeric,
    projected_annual_revenue_sar numeric,
    gross_margin_pct numeric,
    net_margin_pct numeric,
    break_even_units integer,
    roi_pct numeric,
    payback_period_months integer,
    financial_assumptions text,
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_future_growth; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_future_growth (
    id uuid NOT NULL,
    expansion_markets character varying(255)[] DEFAULT ARRAY[]::character varying[],
    product_line_extensions text,
    year1_target_units integer,
    year2_target_units integer,
    year3_target_units integer,
    growth_strategy text,
    innovation_roadmap text,
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_inventory_planning; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_inventory_planning (
    id uuid NOT NULL,
    reorder_point_units integer,
    safety_stock_days integer,
    min_stock_level integer,
    max_stock_level integer,
    abc_classification character varying(255),
    slow_moving_risk character varying(255),
    inventory_notes text,
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_packaging; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_packaging (
    id uuid NOT NULL,
    primary_packaging_type character varying(255),
    secondary_packaging_type character varying(255),
    units_per_carton integer,
    carton_weight_kg numeric,
    carton_dimensions_cm jsonb,
    barcode_type character varying(255),
    labelling_requirements text,
    recyclable boolean DEFAULT false,
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_pricing; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_pricing (
    id uuid NOT NULL,
    cogs_per_unit numeric,
    target_selling_price numeric,
    currency character varying(255),
    vat_applicable boolean DEFAULT false,
    min_order_qty integer,
    moq_unit character varying(255),
    price_validity_days integer,
    incoterms character varying(255),
    payment_terms character varying(255),
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_procurement; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_procurement (
    id uuid NOT NULL,
    lead_time_days integer,
    production_capacity_monthly integer,
    preferred_supplier_id uuid,
    alternative_suppliers character varying(255)[] DEFAULT ARRAY[]::character varying[],
    procurement_risk_level character varying(255),
    import_export_restrictions text,
    custom_duty_pct numeric,
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_quality; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_quality (
    id uuid NOT NULL,
    quality_standards character varying(255)[] DEFAULT ARRAY[]::character varying[],
    certifications_held character varying(255)[] DEFAULT ARRAY[]::character varying[],
    shelf_life_days integer,
    quality_grade character varying(255),
    testing_requirements text,
    defect_tolerance_pct numeric,
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_risk_analysis; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_risk_analysis (
    id uuid NOT NULL,
    supply_risk_score integer,
    market_risk_score integer,
    regulatory_risk_score integer,
    financial_risk_score integer,
    overall_risk_level character varying(255),
    risk_mitigation_plan text,
    risk_notes text,
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_storage; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_storage (
    id uuid NOT NULL,
    storage_temp_min_c numeric,
    storage_temp_max_c numeric,
    humidity_pct_max numeric,
    requires_cold_chain boolean DEFAULT false,
    storage_conditions text,
    special_handling text,
    warehouse_class character varying(255),
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_target_audience; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_target_audience (
    id uuid NOT NULL,
    age_range_min integer,
    age_range_max integer,
    gender_focus character varying(255),
    income_bracket character varying(255),
    lifestyle_tags character varying(255)[] DEFAULT ARRAY[]::character varying[],
    geographic_focus character varying(255)[] DEFAULT ARRAY[]::character varying[],
    channel_preference character varying(255)[] DEFAULT ARRAY[]::character varying[],
    saved_by uuid,
    notes text,
    profile_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: profile_versions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_versions (
    id uuid NOT NULL,
    version_number integer NOT NULL,
    snapshot jsonb NOT NULL,
    reason character varying(255),
    profile_id uuid NOT NULL,
    created_by uuid,
    inserted_at timestamp without time zone NOT NULL
);


--
-- Name: raw_search_results; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.raw_search_results (
    id uuid NOT NULL,
    run_id uuid,
    query text,
    provider character varying(255),
    result_count integer,
    results jsonb,
    fetched_at timestamp without time zone,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: research_jobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.research_jobs (
    id uuid NOT NULL,
    title character varying(255) NOT NULL,
    description text,
    job_type character varying(255) DEFAULT 'acquisition'::character varying NOT NULL,
    status character varying(255) DEFAULT 'pending'::character varying NOT NULL,
    priority integer DEFAULT 50,
    progress double precision DEFAULT 0.0,
    total_items integer DEFAULT 0,
    processed_items integer DEFAULT 0,
    failed_items integer DEFAULT 0,
    connector_ids uuid[] DEFAULT ARRAY[]::uuid[],
    params jsonb DEFAULT '{}'::jsonb,
    result jsonb,
    error text,
    started_at timestamp(0) without time zone,
    completed_at timestamp(0) without time zone,
    scheduled_at timestamp(0) without time zone,
    created_by_user_id uuid,
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.roles (
    id uuid NOT NULL,
    slug character varying(255) NOT NULL,
    name character varying(255) NOT NULL,
    description character varying(255),
    is_system boolean DEFAULT true,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version bigint NOT NULL,
    inserted_at timestamp(0) without time zone
);


--
-- Name: score_weight_configs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.score_weight_configs (
    id uuid NOT NULL,
    name character varying(255) NOT NULL,
    description text,
    is_active boolean DEFAULT false,
    market_potential numeric NOT NULL,
    financial_viability numeric NOT NULL,
    supplier_reliability numeric NOT NULL,
    regulatory_compliance numeric NOT NULL,
    profit_margin numeric NOT NULL,
    demand_confidence numeric NOT NULL,
    storage_feasibility numeric NOT NULL,
    brand_fit numeric NOT NULL,
    risk_level numeric NOT NULL,
    time_to_market numeric NOT NULL,
    sustainability numeric NOT NULL,
    created_by uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: supplier_results; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.supplier_results (
    id uuid NOT NULL,
    run_id uuid NOT NULL,
    company_name character varying(255),
    company_type character varying(255),
    location character varying(255),
    source_url character varying(255),
    signals jsonb DEFAULT '{}'::jsonb,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: suppliers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.suppliers (
    id uuid NOT NULL,
    name character varying(255),
    website character varying(255),
    phone character varying(255),
    address character varying(255),
    source_urls jsonb,
    metadata jsonb,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL,
    canonical_supplier_id uuid
);


--
-- Name: system_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.system_settings (
    id uuid NOT NULL,
    key character varying(255) NOT NULL,
    value text,
    description character varying(255),
    is_sensitive boolean DEFAULT false,
    updated_by uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tags (
    id uuid NOT NULL,
    name character varying(255) NOT NULL,
    slug character varying(255) NOT NULL,
    color character varying(255) DEFAULT '#6366f1'::character varying,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: units_of_measure; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.units_of_measure (
    id uuid NOT NULL,
    symbol character varying(255) NOT NULL,
    name character varying(255) NOT NULL,
    unit_type character varying(255) NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: user_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_roles (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    role_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: user_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_tokens (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    token bytea NOT NULL,
    context character varying(255) NOT NULL,
    sent_to character varying(255),
    inserted_at timestamp without time zone NOT NULL
);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id uuid NOT NULL,
    email character varying(255) NOT NULL,
    full_name character varying(255) NOT NULL,
    phone character varying(255),
    avatar_url character varying(255),
    hashed_password character varying(255) NOT NULL,
    status character varying(255) DEFAULT 'active'::character varying,
    is_active boolean DEFAULT true,
    last_login_at timestamp without time zone,
    deactivated_at timestamp without time zone,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: validation_results; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.validation_results (
    id uuid NOT NULL,
    product_source_id uuid,
    rules jsonb,
    status character varying(255),
    errors jsonb,
    confidence double precision DEFAULT 0.0,
    inserted_at timestamp(0) without time zone NOT NULL,
    updated_at timestamp(0) without time zone NOT NULL
);


--
-- Name: workflow_comments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.workflow_comments (
    id uuid NOT NULL,
    comment text NOT NULL,
    decision character varying(255) DEFAULT 'comment'::character varying,
    workflow_id uuid NOT NULL,
    stage_id uuid,
    user_id uuid NOT NULL,
    inserted_at timestamp without time zone NOT NULL
);


--
-- Name: workflow_stages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.workflow_stages (
    id uuid NOT NULL,
    stage_number integer NOT NULL,
    required_role character varying(255) NOT NULL,
    status character varying(255) DEFAULT 'waiting'::character varying,
    decided_at timestamp without time zone,
    workflow_id uuid NOT NULL,
    decided_by uuid,
    inserted_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);


--
-- Name: oban_jobs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oban_jobs ALTER COLUMN id SET DEFAULT nextval('public.oban_jobs_id_seq'::regclass);


--
-- Name: acquisition_jobs acquisition_jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.acquisition_jobs
    ADD CONSTRAINT acquisition_jobs_pkey PRIMARY KEY (id);


--
-- Name: acquisition_products acquisition_products_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.acquisition_products
    ADD CONSTRAINT acquisition_products_pkey PRIMARY KEY (id);


--
-- Name: ai_outputs ai_outputs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_outputs
    ADD CONSTRAINT ai_outputs_pkey PRIMARY KEY (id);


--
-- Name: analysis_worker_results analysis_worker_results_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.analysis_worker_results
    ADD CONSTRAINT analysis_worker_results_pkey PRIMARY KEY (id);


--
-- Name: api_providers api_providers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_providers
    ADD CONSTRAINT api_providers_pkey PRIMARY KEY (id);


--
-- Name: api_quotas api_quotas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_quotas
    ADD CONSTRAINT api_quotas_pkey PRIMARY KEY (id);


--
-- Name: api_usage_logs api_usage_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_usage_logs
    ADD CONSTRAINT api_usage_logs_pkey PRIMARY KEY (id);


--
-- Name: approval_workflows approval_workflows_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.approval_workflows
    ADD CONSTRAINT approval_workflows_pkey PRIMARY KEY (id);


--
-- Name: audit_logs audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);


--
-- Name: certifications certifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.certifications
    ADD CONSTRAINT certifications_pkey PRIMARY KEY (id);


--
-- Name: competitor_results competitor_results_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.competitor_results
    ADD CONSTRAINT competitor_results_pkey PRIMARY KEY (id);


--
-- Name: connector_health_logs connector_health_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.connector_health_logs
    ADD CONSTRAINT connector_health_logs_pkey PRIMARY KEY (id);


--
-- Name: connectors connectors_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.connectors
    ADD CONSTRAINT connectors_pkey PRIMARY KEY (id);


--
-- Name: countries countries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.countries
    ADD CONSTRAINT countries_pkey PRIMARY KEY (id);


--
-- Name: erp_product_mappings erp_product_mappings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_product_mappings
    ADD CONSTRAINT erp_product_mappings_pkey PRIMARY KEY (id);


--
-- Name: erp_sync_jobs erp_sync_jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_sync_jobs
    ADD CONSTRAINT erp_sync_jobs_pkey PRIMARY KEY (id);


--
-- Name: error_logs error_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_logs
    ADD CONSTRAINT error_logs_pkey PRIMARY KEY (id);


--
-- Name: manual_uploads manual_uploads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.manual_uploads
    ADD CONSTRAINT manual_uploads_pkey PRIMARY KEY (id);


--
-- Name: market_intelligence_snapshots market_intelligence_snapshots_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.market_intelligence_snapshots
    ADD CONSTRAINT market_intelligence_snapshots_pkey PRIMARY KEY (id);


--
-- Name: oban_jobs non_negative_priority; Type: CHECK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE public.oban_jobs
    ADD CONSTRAINT non_negative_priority CHECK ((priority >= 0)) NOT VALID;


--
-- Name: normalized_market_listings normalized_market_listings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.normalized_market_listings
    ADD CONSTRAINT normalized_market_listings_pkey PRIMARY KEY (id);


--
-- Name: normalized_products normalized_products_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.normalized_products
    ADD CONSTRAINT normalized_products_pkey PRIMARY KEY (id);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: oban_jobs oban_jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oban_jobs
    ADD CONSTRAINT oban_jobs_pkey PRIMARY KEY (id);


--
-- Name: oban_peers oban_peers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.oban_peers
    ADD CONSTRAINT oban_peers_pkey PRIMARY KEY (name);


--
-- Name: product_analysis_runs product_analysis_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_analysis_runs
    ADD CONSTRAINT product_analysis_runs_pkey PRIMARY KEY (id);


--
-- Name: product_categories product_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_categories
    ADD CONSTRAINT product_categories_pkey PRIMARY KEY (id);


--
-- Name: product_images product_images_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_images
    ADD CONSTRAINT product_images_pkey PRIMARY KEY (id);


--
-- Name: product_intelligence_reports product_intelligence_reports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_intelligence_reports
    ADD CONSTRAINT product_intelligence_reports_pkey PRIMARY KEY (id);


--
-- Name: product_profiles product_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_profiles
    ADD CONSTRAINT product_profiles_pkey PRIMARY KEY (id);


--
-- Name: product_scores product_scores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_scores
    ADD CONSTRAINT product_scores_pkey PRIMARY KEY (id);


--
-- Name: product_sources product_sources_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_sources
    ADD CONSTRAINT product_sources_pkey PRIMARY KEY (id);


--
-- Name: product_variants product_variants_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_variants
    ADD CONSTRAINT product_variants_pkey PRIMARY KEY (id);


--
-- Name: products products_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_pkey PRIMARY KEY (id);


--
-- Name: profile_basic_info profile_basic_info_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_basic_info
    ADD CONSTRAINT profile_basic_info_pkey PRIMARY KEY (id);


--
-- Name: profile_brand_marketing profile_brand_marketing_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_brand_marketing
    ADD CONSTRAINT profile_brand_marketing_pkey PRIMARY KEY (id);


--
-- Name: profile_compliance profile_compliance_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_compliance
    ADD CONSTRAINT profile_compliance_pkey PRIMARY KEY (id);


--
-- Name: profile_demand profile_demand_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_demand
    ADD CONSTRAINT profile_demand_pkey PRIMARY KEY (id);


--
-- Name: profile_financials profile_financials_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_financials
    ADD CONSTRAINT profile_financials_pkey PRIMARY KEY (id);


--
-- Name: profile_future_growth profile_future_growth_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_future_growth
    ADD CONSTRAINT profile_future_growth_pkey PRIMARY KEY (id);


--
-- Name: profile_inventory_planning profile_inventory_planning_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_inventory_planning
    ADD CONSTRAINT profile_inventory_planning_pkey PRIMARY KEY (id);


--
-- Name: profile_packaging profile_packaging_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_packaging
    ADD CONSTRAINT profile_packaging_pkey PRIMARY KEY (id);


--
-- Name: profile_pricing profile_pricing_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_pricing
    ADD CONSTRAINT profile_pricing_pkey PRIMARY KEY (id);


--
-- Name: profile_procurement profile_procurement_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_procurement
    ADD CONSTRAINT profile_procurement_pkey PRIMARY KEY (id);


--
-- Name: profile_quality profile_quality_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_quality
    ADD CONSTRAINT profile_quality_pkey PRIMARY KEY (id);


--
-- Name: profile_risk_analysis profile_risk_analysis_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_risk_analysis
    ADD CONSTRAINT profile_risk_analysis_pkey PRIMARY KEY (id);


--
-- Name: profile_storage profile_storage_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_storage
    ADD CONSTRAINT profile_storage_pkey PRIMARY KEY (id);


--
-- Name: profile_target_audience profile_target_audience_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_target_audience
    ADD CONSTRAINT profile_target_audience_pkey PRIMARY KEY (id);


--
-- Name: profile_versions profile_versions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_versions
    ADD CONSTRAINT profile_versions_pkey PRIMARY KEY (id);


--
-- Name: raw_search_results raw_search_results_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.raw_search_results
    ADD CONSTRAINT raw_search_results_pkey PRIMARY KEY (id);


--
-- Name: research_jobs research_jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.research_jobs
    ADD CONSTRAINT research_jobs_pkey PRIMARY KEY (id);


--
-- Name: roles roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: score_weight_configs score_weight_configs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.score_weight_configs
    ADD CONSTRAINT score_weight_configs_pkey PRIMARY KEY (id);


--
-- Name: supplier_results supplier_results_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_results
    ADD CONSTRAINT supplier_results_pkey PRIMARY KEY (id);


--
-- Name: suppliers suppliers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT suppliers_pkey PRIMARY KEY (id);


--
-- Name: system_settings system_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.system_settings
    ADD CONSTRAINT system_settings_pkey PRIMARY KEY (id);


--
-- Name: tags tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tags
    ADD CONSTRAINT tags_pkey PRIMARY KEY (id);


--
-- Name: units_of_measure units_of_measure_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.units_of_measure
    ADD CONSTRAINT units_of_measure_pkey PRIMARY KEY (id);


--
-- Name: user_roles user_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_pkey PRIMARY KEY (id);


--
-- Name: user_tokens user_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_tokens
    ADD CONSTRAINT user_tokens_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: validation_results validation_results_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.validation_results
    ADD CONSTRAINT validation_results_pkey PRIMARY KEY (id);


--
-- Name: workflow_comments workflow_comments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workflow_comments
    ADD CONSTRAINT workflow_comments_pkey PRIMARY KEY (id);


--
-- Name: workflow_stages workflow_stages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workflow_stages
    ADD CONSTRAINT workflow_stages_pkey PRIMARY KEY (id);


--
-- Name: acquisition_jobs_connector_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX acquisition_jobs_connector_id_index ON public.acquisition_jobs USING btree (connector_id);


--
-- Name: acquisition_products_barcode_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX acquisition_products_barcode_index ON public.acquisition_products USING btree (barcode);


--
-- Name: acquisition_products_sku_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX acquisition_products_sku_index ON public.acquisition_products USING btree (sku);


--
-- Name: ai_outputs_product_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ai_outputs_product_id_index ON public.ai_outputs USING btree (product_id);


--
-- Name: ai_outputs_product_id_output_type_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ai_outputs_product_id_output_type_index ON public.ai_outputs USING btree (product_id, output_type);


--
-- Name: ai_outputs_status_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ai_outputs_status_index ON public.ai_outputs USING btree (status);


--
-- Name: analysis_worker_results_run_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX analysis_worker_results_run_id_index ON public.analysis_worker_results USING btree (run_id);


--
-- Name: analysis_worker_results_run_id_worker_key_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX analysis_worker_results_run_id_worker_key_index ON public.analysis_worker_results USING btree (run_id, worker_key);


--
-- Name: analysis_worker_results_worker_key_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX analysis_worker_results_worker_key_index ON public.analysis_worker_results USING btree (worker_key);


--
-- Name: api_quotas_api_provider_id_connector_id_period_period_start_ind; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX api_quotas_api_provider_id_connector_id_period_period_start_ind ON public.api_quotas USING btree (api_provider_id, connector_id, period, period_start);


--
-- Name: api_quotas_api_provider_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX api_quotas_api_provider_id_index ON public.api_quotas USING btree (api_provider_id);


--
-- Name: api_quotas_connector_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX api_quotas_connector_id_index ON public.api_quotas USING btree (connector_id);


--
-- Name: api_quotas_period_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX api_quotas_period_index ON public.api_quotas USING btree (period);


--
-- Name: api_usage_logs_api_provider_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX api_usage_logs_api_provider_id_index ON public.api_usage_logs USING btree (api_provider_id);


--
-- Name: api_usage_logs_connector_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX api_usage_logs_connector_id_index ON public.api_usage_logs USING btree (connector_id);


--
-- Name: api_usage_logs_status_code_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX api_usage_logs_status_code_index ON public.api_usage_logs USING btree (status_code);


--
-- Name: api_usage_logs_used_at_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX api_usage_logs_used_at_index ON public.api_usage_logs USING btree (used_at);


--
-- Name: approval_workflows_current_stage_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX approval_workflows_current_stage_index ON public.approval_workflows USING btree (current_stage);


--
-- Name: approval_workflows_product_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX approval_workflows_product_id_index ON public.approval_workflows USING btree (product_id);


--
-- Name: approval_workflows_status_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX approval_workflows_status_index ON public.approval_workflows USING btree (status);


--
-- Name: audit_logs_action_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_logs_action_index ON public.audit_logs USING btree (action);


--
-- Name: audit_logs_performed_at_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_logs_performed_at_index ON public.audit_logs USING btree (performed_at);


--
-- Name: audit_logs_resource_type_resource_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_logs_resource_type_resource_id_index ON public.audit_logs USING btree (resource_type, resource_id);


--
-- Name: audit_logs_user_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX audit_logs_user_id_index ON public.audit_logs USING btree (user_id);


--
-- Name: certifications_code_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX certifications_code_index ON public.certifications USING btree (code);


--
-- Name: connector_health_logs_checked_at_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX connector_health_logs_checked_at_index ON public.connector_health_logs USING btree (checked_at);


--
-- Name: connector_health_logs_connector_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX connector_health_logs_connector_id_index ON public.connector_health_logs USING btree (connector_id);


--
-- Name: connector_health_logs_status_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX connector_health_logs_status_index ON public.connector_health_logs USING btree (status);


--
-- Name: connectors_name_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX connectors_name_index ON public.connectors USING btree (name);


--
-- Name: countries_code_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX countries_code_index ON public.countries USING btree (code);


--
-- Name: erp_product_mappings_erp_item_code_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX erp_product_mappings_erp_item_code_index ON public.erp_product_mappings USING btree (erp_item_code);


--
-- Name: erp_product_mappings_product_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX erp_product_mappings_product_id_index ON public.erp_product_mappings USING btree (product_id);


--
-- Name: erp_sync_jobs_product_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX erp_sync_jobs_product_id_index ON public.erp_sync_jobs USING btree (product_id);


--
-- Name: erp_sync_jobs_status_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX erp_sync_jobs_status_index ON public.erp_sync_jobs USING btree (status);


--
-- Name: error_logs_error_type_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX error_logs_error_type_index ON public.error_logs USING btree (error_type);


--
-- Name: error_logs_inserted_at_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX error_logs_inserted_at_index ON public.error_logs USING btree (inserted_at);


--
-- Name: error_logs_resolved_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX error_logs_resolved_index ON public.error_logs USING btree (resolved);


--
-- Name: error_logs_severity_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX error_logs_severity_index ON public.error_logs USING btree (severity);


--
-- Name: error_logs_source_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX error_logs_source_index ON public.error_logs USING btree (source);


--
-- Name: manual_uploads_status_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX manual_uploads_status_index ON public.manual_uploads USING btree (status);


--
-- Name: manual_uploads_upload_type_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX manual_uploads_upload_type_index ON public.manual_uploads USING btree (upload_type);


--
-- Name: manual_uploads_uploaded_by_user_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX manual_uploads_uploaded_by_user_id_index ON public.manual_uploads USING btree (uploaded_by_user_id);


--
-- Name: market_intelligence_snapshots_run_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX market_intelligence_snapshots_run_id_index ON public.market_intelligence_snapshots USING btree (run_id);


--
-- Name: normalized_market_listings_platform_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX normalized_market_listings_platform_index ON public.normalized_market_listings USING btree (platform);


--
-- Name: normalized_market_listings_product_name_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX normalized_market_listings_product_name_index ON public.normalized_market_listings USING btree (product_name);


--
-- Name: normalized_market_listings_supplier_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX normalized_market_listings_supplier_id_index ON public.normalized_market_listings USING btree (supplier_id);


--
-- Name: normalized_market_listings_url_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX normalized_market_listings_url_index ON public.normalized_market_listings USING btree (url);


--
-- Name: normalized_products_barcode_connector_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX normalized_products_barcode_connector_id_index ON public.normalized_products USING btree (barcode, connector_id) WHERE (barcode IS NOT NULL);


--
-- Name: normalized_products_brand_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX normalized_products_brand_index ON public.normalized_products USING btree (brand);


--
-- Name: normalized_products_category_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX normalized_products_category_index ON public.normalized_products USING btree (category);


--
-- Name: normalized_products_connector_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX normalized_products_connector_id_index ON public.normalized_products USING btree (connector_id);


--
-- Name: normalized_products_normalization_status_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX normalized_products_normalization_status_index ON public.normalized_products USING btree (normalization_status);


--
-- Name: normalized_products_product_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX normalized_products_product_id_index ON public.normalized_products USING btree (product_id);


--
-- Name: normalized_products_research_job_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX normalized_products_research_job_id_index ON public.normalized_products USING btree (research_job_id);


--
-- Name: normalized_products_sku_connector_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX normalized_products_sku_connector_id_index ON public.normalized_products USING btree (sku, connector_id) WHERE (sku IS NOT NULL);


--
-- Name: normalized_products_validation_status_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX normalized_products_validation_status_index ON public.normalized_products USING btree (validation_status);


--
-- Name: notifications_inserted_at_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX notifications_inserted_at_index ON public.notifications USING btree (inserted_at);


--
-- Name: notifications_user_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX notifications_user_id_index ON public.notifications USING btree (user_id);


--
-- Name: notifications_user_id_read_at_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX notifications_user_id_read_at_index ON public.notifications USING btree (user_id, read_at);


--
-- Name: oban_jobs_args_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX oban_jobs_args_index ON public.oban_jobs USING gin (args);


--
-- Name: oban_jobs_meta_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX oban_jobs_meta_index ON public.oban_jobs USING gin (meta);


--
-- Name: oban_jobs_state_cancelled_at_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX oban_jobs_state_cancelled_at_index ON public.oban_jobs USING btree (state, cancelled_at);


--
-- Name: oban_jobs_state_discarded_at_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX oban_jobs_state_discarded_at_index ON public.oban_jobs USING btree (state, discarded_at);


--
-- Name: oban_jobs_state_queue_priority_scheduled_at_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX oban_jobs_state_queue_priority_scheduled_at_id_index ON public.oban_jobs USING btree (state, queue, priority, scheduled_at, id);


--
-- Name: product_analysis_runs_inserted_at_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_analysis_runs_inserted_at_index ON public.product_analysis_runs USING btree (inserted_at);


--
-- Name: product_analysis_runs_product_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_analysis_runs_product_id_index ON public.product_analysis_runs USING btree (product_id);


--
-- Name: product_analysis_runs_product_name_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_analysis_runs_product_name_index ON public.product_analysis_runs USING btree (product_name);


--
-- Name: product_analysis_runs_status_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_analysis_runs_status_index ON public.product_analysis_runs USING btree (status);


--
-- Name: product_analysis_runs_triggered_by_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_analysis_runs_triggered_by_index ON public.product_analysis_runs USING btree (triggered_by);


--
-- Name: product_categories_level_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_categories_level_index ON public.product_categories USING btree (level);


--
-- Name: product_categories_parent_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_categories_parent_id_index ON public.product_categories USING btree (parent_id);


--
-- Name: product_categories_slug_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX product_categories_slug_index ON public.product_categories USING btree (slug);


--
-- Name: product_images_is_primary_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_images_is_primary_index ON public.product_images USING btree (is_primary);


--
-- Name: product_images_product_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_images_product_id_index ON public.product_images USING btree (product_id);


--
-- Name: product_intel_reports_run_id_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX product_intel_reports_run_id_idx ON public.product_intelligence_reports USING btree (run_id);


--
-- Name: product_intelligence_reports_overall_score_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_intelligence_reports_overall_score_index ON public.product_intelligence_reports USING btree (overall_score);


--
-- Name: product_intelligence_reports_product_name_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_intelligence_reports_product_name_index ON public.product_intelligence_reports USING btree (product_name);


--
-- Name: product_intelligence_reports_recommendation_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_intelligence_reports_recommendation_index ON public.product_intelligence_reports USING btree (recommendation);


--
-- Name: product_intelligence_reports_run_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_intelligence_reports_run_id_index ON public.product_intelligence_reports USING btree (run_id);


--
-- Name: product_profiles_product_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX product_profiles_product_id_index ON public.product_profiles USING btree (product_id);


--
-- Name: product_scores_final_score_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_scores_final_score_index ON public.product_scores USING btree (final_score);


--
-- Name: product_scores_product_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX product_scores_product_profile_id_index ON public.product_scores USING btree (product_profile_id);


--
-- Name: product_scores_recommendation_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_scores_recommendation_index ON public.product_scores USING btree (recommendation);


--
-- Name: product_sources_product_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_sources_product_id_index ON public.product_sources USING btree (product_id);


--
-- Name: product_tags_product_id_tag_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX product_tags_product_id_tag_id_index ON public.product_tags USING btree (product_id, tag_id);


--
-- Name: product_variants_product_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX product_variants_product_id_index ON public.product_variants USING btree (product_id);


--
-- Name: products_assigned_to_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX products_assigned_to_index ON public.products USING btree (assigned_to);


--
-- Name: products_brand_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX products_brand_index ON public.products USING btree (brand);


--
-- Name: products_category_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX products_category_id_index ON public.products USING btree (category_id);


--
-- Name: products_inserted_at_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX products_inserted_at_index ON public.products USING btree (inserted_at);


--
-- Name: products_sku_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX products_sku_index ON public.products USING btree (sku) WHERE (sku IS NOT NULL);


--
-- Name: products_slug_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX products_slug_index ON public.products USING btree (slug) WHERE (slug IS NOT NULL);


--
-- Name: products_status_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX products_status_index ON public.products USING btree (status);


--
-- Name: profile_basic_info_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_basic_info_profile_id_index ON public.profile_basic_info USING btree (profile_id);


--
-- Name: profile_brand_marketing_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_brand_marketing_profile_id_index ON public.profile_brand_marketing USING btree (profile_id);


--
-- Name: profile_compliance_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_compliance_profile_id_index ON public.profile_compliance USING btree (profile_id);


--
-- Name: profile_demand_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_demand_profile_id_index ON public.profile_demand USING btree (profile_id);


--
-- Name: profile_financials_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_financials_profile_id_index ON public.profile_financials USING btree (profile_id);


--
-- Name: profile_future_growth_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_future_growth_profile_id_index ON public.profile_future_growth USING btree (profile_id);


--
-- Name: profile_inventory_planning_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_inventory_planning_profile_id_index ON public.profile_inventory_planning USING btree (profile_id);


--
-- Name: profile_packaging_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_packaging_profile_id_index ON public.profile_packaging USING btree (profile_id);


--
-- Name: profile_pricing_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_pricing_profile_id_index ON public.profile_pricing USING btree (profile_id);


--
-- Name: profile_procurement_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_procurement_profile_id_index ON public.profile_procurement USING btree (profile_id);


--
-- Name: profile_quality_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_quality_profile_id_index ON public.profile_quality USING btree (profile_id);


--
-- Name: profile_risk_analysis_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_risk_analysis_profile_id_index ON public.profile_risk_analysis USING btree (profile_id);


--
-- Name: profile_storage_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_storage_profile_id_index ON public.profile_storage USING btree (profile_id);


--
-- Name: profile_target_audience_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX profile_target_audience_profile_id_index ON public.profile_target_audience USING btree (profile_id);


--
-- Name: profile_versions_profile_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX profile_versions_profile_id_index ON public.profile_versions USING btree (profile_id);


--
-- Name: raw_search_results_provider_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX raw_search_results_provider_index ON public.raw_search_results USING btree (provider);


--
-- Name: raw_search_results_query_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX raw_search_results_query_index ON public.raw_search_results USING btree (query);


--
-- Name: raw_search_results_run_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX raw_search_results_run_id_index ON public.raw_search_results USING btree (run_id);


--
-- Name: research_jobs_created_by_user_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX research_jobs_created_by_user_id_index ON public.research_jobs USING btree (created_by_user_id);


--
-- Name: research_jobs_job_type_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX research_jobs_job_type_index ON public.research_jobs USING btree (job_type);


--
-- Name: research_jobs_priority_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX research_jobs_priority_index ON public.research_jobs USING btree (priority);


--
-- Name: research_jobs_scheduled_at_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX research_jobs_scheduled_at_index ON public.research_jobs USING btree (scheduled_at);


--
-- Name: research_jobs_status_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX research_jobs_status_index ON public.research_jobs USING btree (status);


--
-- Name: roles_slug_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX roles_slug_index ON public.roles USING btree (slug);


--
-- Name: score_weight_configs_is_active_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX score_weight_configs_is_active_index ON public.score_weight_configs USING btree (is_active);


--
-- Name: suppliers_canonical_supplier_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX suppliers_canonical_supplier_id_index ON public.suppliers USING btree (canonical_supplier_id);


--
-- Name: suppliers_name_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX suppliers_name_index ON public.suppliers USING btree (name);


--
-- Name: suppliers_website_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX suppliers_website_index ON public.suppliers USING btree (website);


--
-- Name: system_settings_key_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX system_settings_key_index ON public.system_settings USING btree (key);


--
-- Name: tags_slug_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX tags_slug_index ON public.tags USING btree (slug);


--
-- Name: units_of_measure_symbol_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX units_of_measure_symbol_index ON public.units_of_measure USING btree (symbol);


--
-- Name: user_roles_role_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX user_roles_role_id_index ON public.user_roles USING btree (role_id);


--
-- Name: user_roles_user_id_role_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX user_roles_user_id_role_id_index ON public.user_roles USING btree (user_id, role_id);


--
-- Name: user_tokens_context_token_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX user_tokens_context_token_index ON public.user_tokens USING btree (context, token);


--
-- Name: user_tokens_user_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX user_tokens_user_id_index ON public.user_tokens USING btree (user_id);


--
-- Name: users_email_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX users_email_index ON public.users USING btree (email);


--
-- Name: users_is_active_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX users_is_active_index ON public.users USING btree (is_active);


--
-- Name: users_status_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX users_status_index ON public.users USING btree (status);


--
-- Name: workflow_comments_stage_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX workflow_comments_stage_id_index ON public.workflow_comments USING btree (stage_id);


--
-- Name: workflow_comments_workflow_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX workflow_comments_workflow_id_index ON public.workflow_comments USING btree (workflow_id);


--
-- Name: workflow_stages_workflow_id_index; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX workflow_stages_workflow_id_index ON public.workflow_stages USING btree (workflow_id);


--
-- Name: workflow_stages_workflow_id_stage_number_index; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX workflow_stages_workflow_id_stage_number_index ON public.workflow_stages USING btree (workflow_id, stage_number);


--
-- Name: acquisition_jobs acquisition_jobs_connector_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.acquisition_jobs
    ADD CONSTRAINT acquisition_jobs_connector_id_fkey FOREIGN KEY (connector_id) REFERENCES public.connectors(id) ON DELETE SET NULL;


--
-- Name: ai_outputs ai_outputs_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_outputs
    ADD CONSTRAINT ai_outputs_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;


--
-- Name: ai_outputs ai_outputs_requested_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_outputs
    ADD CONSTRAINT ai_outputs_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: analysis_worker_results analysis_worker_results_run_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.analysis_worker_results
    ADD CONSTRAINT analysis_worker_results_run_id_fkey FOREIGN KEY (run_id) REFERENCES public.product_analysis_runs(id) ON DELETE CASCADE;


--
-- Name: api_quotas api_quotas_api_provider_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_quotas
    ADD CONSTRAINT api_quotas_api_provider_id_fkey FOREIGN KEY (api_provider_id) REFERENCES public.api_providers(id) ON DELETE CASCADE;


--
-- Name: api_quotas api_quotas_connector_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_quotas
    ADD CONSTRAINT api_quotas_connector_id_fkey FOREIGN KEY (connector_id) REFERENCES public.connectors(id) ON DELETE CASCADE;


--
-- Name: api_usage_logs api_usage_logs_api_provider_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_usage_logs
    ADD CONSTRAINT api_usage_logs_api_provider_id_fkey FOREIGN KEY (api_provider_id) REFERENCES public.api_providers(id) ON DELETE CASCADE;


--
-- Name: api_usage_logs api_usage_logs_connector_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_usage_logs
    ADD CONSTRAINT api_usage_logs_connector_id_fkey FOREIGN KEY (connector_id) REFERENCES public.connectors(id) ON DELETE SET NULL;


--
-- Name: approval_workflows approval_workflows_initiated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.approval_workflows
    ADD CONSTRAINT approval_workflows_initiated_by_fkey FOREIGN KEY (initiated_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: approval_workflows approval_workflows_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.approval_workflows
    ADD CONSTRAINT approval_workflows_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE RESTRICT;


--
-- Name: approval_workflows approval_workflows_product_score_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.approval_workflows
    ADD CONSTRAINT approval_workflows_product_score_id_fkey FOREIGN KEY (product_score_id) REFERENCES public.product_scores(id) ON DELETE SET NULL;


--
-- Name: audit_logs audit_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: competitor_results competitor_results_run_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.competitor_results
    ADD CONSTRAINT competitor_results_run_id_fkey FOREIGN KEY (run_id) REFERENCES public.product_analysis_runs(id) ON DELETE CASCADE;


--
-- Name: connector_health_logs connector_health_logs_connector_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.connector_health_logs
    ADD CONSTRAINT connector_health_logs_connector_id_fkey FOREIGN KEY (connector_id) REFERENCES public.connectors(id) ON DELETE CASCADE;


--
-- Name: erp_product_mappings erp_product_mappings_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_product_mappings
    ADD CONSTRAINT erp_product_mappings_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;


--
-- Name: erp_sync_jobs erp_sync_jobs_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_sync_jobs
    ADD CONSTRAINT erp_sync_jobs_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE RESTRICT;


--
-- Name: erp_sync_jobs erp_sync_jobs_triggered_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.erp_sync_jobs
    ADD CONSTRAINT erp_sync_jobs_triggered_by_fkey FOREIGN KEY (triggered_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: error_logs error_logs_resolved_by_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.error_logs
    ADD CONSTRAINT error_logs_resolved_by_user_id_fkey FOREIGN KEY (resolved_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: manual_uploads manual_uploads_research_job_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.manual_uploads
    ADD CONSTRAINT manual_uploads_research_job_id_fkey FOREIGN KEY (research_job_id) REFERENCES public.research_jobs(id) ON DELETE SET NULL;


--
-- Name: manual_uploads manual_uploads_uploaded_by_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.manual_uploads
    ADD CONSTRAINT manual_uploads_uploaded_by_user_id_fkey FOREIGN KEY (uploaded_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: market_intelligence_snapshots market_intelligence_snapshots_run_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.market_intelligence_snapshots
    ADD CONSTRAINT market_intelligence_snapshots_run_id_fkey FOREIGN KEY (run_id) REFERENCES public.product_analysis_runs(id) ON DELETE CASCADE;


--
-- Name: normalized_market_listings normalized_market_listings_supplier_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.normalized_market_listings
    ADD CONSTRAINT normalized_market_listings_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES public.suppliers(id) ON DELETE SET NULL;


--
-- Name: normalized_products normalized_products_connector_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.normalized_products
    ADD CONSTRAINT normalized_products_connector_id_fkey FOREIGN KEY (connector_id) REFERENCES public.connectors(id) ON DELETE SET NULL;


--
-- Name: normalized_products normalized_products_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.normalized_products
    ADD CONSTRAINT normalized_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;


--
-- Name: normalized_products normalized_products_research_job_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.normalized_products
    ADD CONSTRAINT normalized_products_research_job_id_fkey FOREIGN KEY (research_job_id) REFERENCES public.research_jobs(id) ON DELETE SET NULL;


--
-- Name: normalized_products normalized_products_source_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.normalized_products
    ADD CONSTRAINT normalized_products_source_product_id_fkey FOREIGN KEY (source_product_id) REFERENCES public.products(id) ON DELETE CASCADE;


--
-- Name: notifications notifications_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: product_analysis_runs product_analysis_runs_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_analysis_runs
    ADD CONSTRAINT product_analysis_runs_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE SET NULL;


--
-- Name: product_analysis_runs product_analysis_runs_triggered_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_analysis_runs
    ADD CONSTRAINT product_analysis_runs_triggered_by_fkey FOREIGN KEY (triggered_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: product_categories product_categories_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_categories
    ADD CONSTRAINT product_categories_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.product_categories(id) ON DELETE SET NULL;


--
-- Name: product_images product_images_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_images
    ADD CONSTRAINT product_images_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;


--
-- Name: product_images product_images_uploaded_by_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_images
    ADD CONSTRAINT product_images_uploaded_by_user_id_fkey FOREIGN KEY (uploaded_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: product_intelligence_reports product_intelligence_reports_run_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_intelligence_reports
    ADD CONSTRAINT product_intelligence_reports_run_id_fkey FOREIGN KEY (run_id) REFERENCES public.product_analysis_runs(id) ON DELETE CASCADE;


--
-- Name: product_profiles product_profiles_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_profiles
    ADD CONSTRAINT product_profiles_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: product_profiles product_profiles_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_profiles
    ADD CONSTRAINT product_profiles_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;


--
-- Name: product_scores product_scores_calculated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_scores
    ADD CONSTRAINT product_scores_calculated_by_fkey FOREIGN KEY (calculated_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: product_scores product_scores_product_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_scores
    ADD CONSTRAINT product_scores_product_profile_id_fkey FOREIGN KEY (product_profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: product_scores product_scores_weight_config_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_scores
    ADD CONSTRAINT product_scores_weight_config_id_fkey FOREIGN KEY (weight_config_id) REFERENCES public.score_weight_configs(id) ON DELETE SET NULL;


--
-- Name: product_sources product_sources_connector_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_sources
    ADD CONSTRAINT product_sources_connector_id_fkey FOREIGN KEY (connector_id) REFERENCES public.connectors(id) ON DELETE SET NULL;


--
-- Name: product_sources product_sources_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_sources
    ADD CONSTRAINT product_sources_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.acquisition_products(id) ON DELETE CASCADE;


--
-- Name: product_tags product_tags_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_tags
    ADD CONSTRAINT product_tags_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;


--
-- Name: product_tags product_tags_tag_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_tags
    ADD CONSTRAINT product_tags_tag_id_fkey FOREIGN KEY (tag_id) REFERENCES public.tags(id) ON DELETE CASCADE;


--
-- Name: product_variants product_variants_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_variants
    ADD CONSTRAINT product_variants_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;


--
-- Name: product_variants product_variants_unit_of_measure_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product_variants
    ADD CONSTRAINT product_variants_unit_of_measure_id_fkey FOREIGN KEY (unit_of_measure_id) REFERENCES public.units_of_measure(id) ON DELETE SET NULL;


--
-- Name: products products_assigned_to_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: products products_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.product_categories(id) ON DELETE RESTRICT;


--
-- Name: products products_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: profile_basic_info profile_basic_info_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_basic_info
    ADD CONSTRAINT profile_basic_info_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_brand_marketing profile_brand_marketing_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_brand_marketing
    ADD CONSTRAINT profile_brand_marketing_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_compliance profile_compliance_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_compliance
    ADD CONSTRAINT profile_compliance_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_demand profile_demand_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_demand
    ADD CONSTRAINT profile_demand_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_financials profile_financials_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_financials
    ADD CONSTRAINT profile_financials_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_future_growth profile_future_growth_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_future_growth
    ADD CONSTRAINT profile_future_growth_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_inventory_planning profile_inventory_planning_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_inventory_planning
    ADD CONSTRAINT profile_inventory_planning_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_packaging profile_packaging_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_packaging
    ADD CONSTRAINT profile_packaging_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_pricing profile_pricing_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_pricing
    ADD CONSTRAINT profile_pricing_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_procurement profile_procurement_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_procurement
    ADD CONSTRAINT profile_procurement_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_quality profile_quality_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_quality
    ADD CONSTRAINT profile_quality_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_risk_analysis profile_risk_analysis_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_risk_analysis
    ADD CONSTRAINT profile_risk_analysis_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_storage profile_storage_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_storage
    ADD CONSTRAINT profile_storage_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_target_audience profile_target_audience_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_target_audience
    ADD CONSTRAINT profile_target_audience_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: profile_versions profile_versions_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_versions
    ADD CONSTRAINT profile_versions_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: profile_versions profile_versions_profile_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.profile_versions
    ADD CONSTRAINT profile_versions_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.product_profiles(id) ON DELETE CASCADE;


--
-- Name: research_jobs research_jobs_created_by_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.research_jobs
    ADD CONSTRAINT research_jobs_created_by_user_id_fkey FOREIGN KEY (created_by_user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: score_weight_configs score_weight_configs_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.score_weight_configs
    ADD CONSTRAINT score_weight_configs_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: supplier_results supplier_results_run_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.supplier_results
    ADD CONSTRAINT supplier_results_run_id_fkey FOREIGN KEY (run_id) REFERENCES public.product_analysis_runs(id) ON DELETE CASCADE;


--
-- Name: suppliers suppliers_canonical_supplier_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.suppliers
    ADD CONSTRAINT suppliers_canonical_supplier_id_fkey FOREIGN KEY (canonical_supplier_id) REFERENCES public.suppliers(id) ON DELETE SET NULL;


--
-- Name: system_settings system_settings_updated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.system_settings
    ADD CONSTRAINT system_settings_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: user_roles user_roles_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.roles(id) ON DELETE CASCADE;


--
-- Name: user_roles user_roles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_tokens user_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_tokens
    ADD CONSTRAINT user_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: validation_results validation_results_product_source_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.validation_results
    ADD CONSTRAINT validation_results_product_source_id_fkey FOREIGN KEY (product_source_id) REFERENCES public.product_sources(id) ON DELETE CASCADE;


--
-- Name: workflow_comments workflow_comments_stage_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workflow_comments
    ADD CONSTRAINT workflow_comments_stage_id_fkey FOREIGN KEY (stage_id) REFERENCES public.workflow_stages(id) ON DELETE CASCADE;


--
-- Name: workflow_comments workflow_comments_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workflow_comments
    ADD CONSTRAINT workflow_comments_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: workflow_comments workflow_comments_workflow_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workflow_comments
    ADD CONSTRAINT workflow_comments_workflow_id_fkey FOREIGN KEY (workflow_id) REFERENCES public.approval_workflows(id) ON DELETE CASCADE;


--
-- Name: workflow_stages workflow_stages_decided_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workflow_stages
    ADD CONSTRAINT workflow_stages_decided_by_fkey FOREIGN KEY (decided_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: workflow_stages workflow_stages_workflow_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.workflow_stages
    ADD CONSTRAINT workflow_stages_workflow_id_fkey FOREIGN KEY (workflow_id) REFERENCES public.approval_workflows(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict e6uhFzcK0ALZOvaLDBOeu5DppYbER9idQQNylwJUFTyqvTLUKqVBFKBrODZT5Yi

INSERT INTO public."schema_migrations" (version) VALUES (20260707094800);
INSERT INTO public."schema_migrations" (version) VALUES (20260707094810);
INSERT INTO public."schema_migrations" (version) VALUES (20260707094820);
INSERT INTO public."schema_migrations" (version) VALUES (20260707094830);
INSERT INTO public."schema_migrations" (version) VALUES (20260707094840);
INSERT INTO public."schema_migrations" (version) VALUES (20260707094850);
INSERT INTO public."schema_migrations" (version) VALUES (20260707094900);
INSERT INTO public."schema_migrations" (version) VALUES (20260707094910);
INSERT INTO public."schema_migrations" (version) VALUES (20260707094920);
INSERT INTO public."schema_migrations" (version) VALUES (20260707094930);
INSERT INTO public."schema_migrations" (version) VALUES (20260707094940);
INSERT INTO public."schema_migrations" (version) VALUES (20260707094950);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095000);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095010);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095200);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095210);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095220);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095230);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095240);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095250);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095300);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095310);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095320);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095330);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095340);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095350);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095400);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095401);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095410);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095411);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095420);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095430);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095440);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095450);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095500);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095510);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095520);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095530);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095540);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095550);
INSERT INTO public."schema_migrations" (version) VALUES (20260707095600);
INSERT INTO public."schema_migrations" (version) VALUES (20260712100000);
INSERT INTO public."schema_migrations" (version) VALUES (20260712110000);
INSERT INTO public."schema_migrations" (version) VALUES (20260712110001);
INSERT INTO public."schema_migrations" (version) VALUES (20260713103031);
INSERT INTO public."schema_migrations" (version) VALUES (20260713111553);
INSERT INTO public."schema_migrations" (version) VALUES (20260713120000);
INSERT INTO public."schema_migrations" (version) VALUES (20260714102000);
INSERT INTO public."schema_migrations" (version) VALUES (20260714163224);
INSERT INTO public."schema_migrations" (version) VALUES (20260715120000);
INSERT INTO public."schema_migrations" (version) VALUES (20260715120001);
INSERT INTO public."schema_migrations" (version) VALUES (20260715121000);
INSERT INTO public."schema_migrations" (version) VALUES (20260715123000);
INSERT INTO public."schema_migrations" (version) VALUES (20260715124500);
INSERT INTO public."schema_migrations" (version) VALUES (20260719120001);
INSERT INTO public."schema_migrations" (version) VALUES (20260720120001);

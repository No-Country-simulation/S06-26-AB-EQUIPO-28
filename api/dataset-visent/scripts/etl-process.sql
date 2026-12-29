BEGIN;

SELECT pg_advisory_xact_lock(hashtext('app-bit-visent-etl'));

-- 1. Migrar Ciudadanos (Demographics)
INSERT INTO demographics_schema.citizen_profiles (
    citizen_hash,
    home_cluster,
    income_level,
    age_group,
    mobility_pattern
)
SELECT
    assinante_hash::VARCHAR,
    home_cluster,
    income_cluster,
    age_group,
    CASE mobility_pattern
        WHEN 'BAIXA' THEN 'LOW'
        WHEN 'MODERADA' THEN 'MODERATE'
        WHEN 'INTENSA' THEN 'INTENSE'
        ELSE mobility_pattern
    END
FROM staging.assinantes
ON CONFLICT (citizen_hash) DO UPDATE SET
    home_cluster = EXCLUDED.home_cluster,
    income_level = EXCLUDED.income_level,
    age_group = EXCLUDED.age_group,
    mobility_pattern = EXCLUDED.mobility_pattern,
    updated_at = NOW();

-- 2. Migrar Antenas
INSERT INTO telemetry_schema.antennas (ecgi, cluster, municipality, latitude, longitude)
SELECT ecgi, cluster, municipio, lat, lon
FROM staging.antennas
ON CONFLICT (ecgi) DO UPDATE SET
    cluster = EXCLUDED.cluster,
    municipality = EXCLUDED.municipality,
    latitude = EXCLUDED.latitude,
    longitude = EXCLUDED.longitude,
    updated_at = NOW();

-- 3. Reemplazar por clave natural para que la carga sea repetible.
DELETE FROM telemetry_schema.network_concentration existing
USING (
    SELECT DISTINCT
        ecgi,
        day_date,
        CASE periodo
            WHEN 'MADRUGADA' THEN 'DAWN'
            WHEN 'MANHA' THEN 'MORNING'
            WHEN 'MANHÃ' THEN 'MORNING'
            WHEN 'TARDE' THEN 'AFTERNOON'
            WHEN 'NOITE' THEN 'NIGHT'
            ELSE periodo
        END AS session_period
    FROM staging.tensor_concentracao
) source
WHERE existing.ecgi = source.ecgi
  AND existing.day_date = source.day_date
  AND existing.session_period = source.session_period;

WITH concentration_rows AS (
    SELECT
        ecgi,
        day_date,
        CASE periodo
            WHEN 'MADRUGADA' THEN 'DAWN'
            WHEN 'MANHA' THEN 'MORNING'
            WHEN 'MANHÃ' THEN 'MORNING'
            WHEN 'TARDE' THEN 'AFTERNOON'
            WHEN 'NOITE' THEN 'NIGHT'
            ELSE periodo
        END AS session_period,
        n_usuarios,
        n_sessoes,
        download_bytes,
        upload_bytes,
        dur_media_s,
        drop_pct_medio,
        congestionamento_medio,
        chamadas_total,
        mensagens_total,
        lat,
        lon
    FROM staging.tensor_concentracao
)
INSERT INTO telemetry_schema.network_concentration (
    id,
    ecgi,
    day_date,
    session_period,
    user_count,
    session_count,
    download_bytes,
    upload_bytes,
    average_duration_s,
    drop_pct,
    congestion_level,
    total_calls,
    total_messages,
    latitude,
    longitude
)
SELECT DISTINCT ON (ecgi, day_date, session_period)
    uuid_generate_v7(),
    ecgi,
    day_date,
    session_period,
    n_usuarios,
    n_sessoes,
    download_bytes,
    upload_bytes,
    dur_media_s::DOUBLE PRECISION,
    drop_pct_medio,
    congestionamento_medio,
    chamadas_total,
    mensagens_total,
    lat,
    lon
FROM concentration_rows
ORDER BY ecgi, day_date, session_period;

-- 4. Migrar Matriz Origen-Destino (Employability)
INSERT INTO employability_schema.mobility_od_pairs (
    origin_cluster, origin_municipio, origin_latitude, origin_longitude,
    destination_cluster, destination_municipio, destination_latitude, destination_longitude,
    same_cluster, unique_users, total_trips, avg_distance_km, predominant_period
)
SELECT
    cluster_origem,
    municipio_origem,
    lat_origem,
    lon_origem,
    cluster_destino,
    municipio_destino,
    lat_destino,
    lon_destino,
    mesmo_cluster = 1,
    n_usuarios,
    n_viagens,
    dist_media_km,
    CASE periodo_predominante
        WHEN 'MADRUGADA' THEN 'DAWN'
        WHEN 'MANHA' THEN 'MORNING'
        WHEN 'MANHÃ' THEN 'MORNING'
        WHEN 'TARDE' THEN 'AFTERNOON'
        WHEN 'NOITE' THEN 'NIGHT'
        ELSE periodo_predominante
    END
FROM staging.tensor_od
ON CONFLICT (origin_cluster, destination_cluster) DO UPDATE SET
    origin_municipio = EXCLUDED.origin_municipio,
    origin_latitude = EXCLUDED.origin_latitude,
    origin_longitude = EXCLUDED.origin_longitude,
    destination_municipio = EXCLUDED.destination_municipio,
    destination_latitude = EXCLUDED.destination_latitude,
    same_cluster = EXCLUDED.same_cluster,
    unique_users = EXCLUDED.unique_users,
    total_trips = EXCLUDED.total_trips,
    avg_distance_km = EXCLUDED.avg_distance_km,
    predominant_period = EXCLUDED.predominant_period,
    updated_at = NOW();

-- 5. Migrar Tiempos de Desplazamiento (Employability)
INSERT INTO employability_schema.travel_times (
    origin_cluster, destination_cluster, same_cluster,
    observations, avg_distance_km, p25_distance_km, p75_distance_km, predominant_period
)
SELECT
    cluster_origem,
    cluster_destino,
    mesmo_cluster = 1,
    n_observacoes,
    dist_media_km,
    dist_p25_km,
    dist_p75_km,
    CASE periodo_predominante
        WHEN 'MADRUGADA' THEN 'DAWN'
        WHEN 'MANHA' THEN 'MORNING'
        WHEN 'MANHÃ' THEN 'MORNING'
        WHEN 'TARDE' THEN 'AFTERNOON'
        WHEN 'NOITE' THEN 'NIGHT'
        ELSE periodo_predominante
    END
FROM staging.tensor_tempo_deslocamento
ON CONFLICT (origin_cluster, destination_cluster) DO UPDATE SET
    same_cluster = EXCLUDED.same_cluster,
    observations = EXCLUDED.observations,
    avg_distance_km = EXCLUDED.avg_distance_km,
    p25_distance_km = EXCLUDED.p25_distance_km,
    p75_distance_km = EXCLUDED.p75_distance_km,
    predominant_period = EXCLUDED.predominant_period,
    updated_at = NOW();

COMMIT;
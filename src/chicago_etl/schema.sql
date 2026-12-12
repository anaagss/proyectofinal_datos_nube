-- Esquema de la base de datos bicis. Se ejecuta en cada arranque de la ETL (es idempotente).

-- ===== Tabla de viajes: valores tal cual vienen de Divvy, sin duplicados =====
CREATE TABLE IF NOT EXISTS trips (
  ride_id            text PRIMARY KEY,
  rideable_type      text,
  started_at         timestamp,
  ended_at           timestamp,
  start_station_name text,
  start_station_id   text,
  end_station_name   text,
  end_station_id     text,
  start_lat          double precision,
  start_lng          double precision,
  end_lat            double precision,
  end_lng            double precision,
  member_casual      text,
  mes                char(6) NOT NULL
);
CREATE INDEX IF NOT EXISTS ix_trips_mes     ON trips (mes);
CREATE INDEX IF NOT EXISTS ix_trips_started ON trips (started_at);

-- ===== Limpieza sobre la base de datos: una bandera por regla =====
CREATE OR REPLACE VIEW trip_flags AS
WITH b AS (
  SELECT ride_id, mes, started_at, ended_at, start_station_name, end_station_name,
         EXTRACT(EPOCH FROM (ended_at - started_at)) / 60.0 AS dur_min,
         COALESCE(start_lat BETWEEN 41.60 AND 42.10
                  AND start_lng BETWEEN -87.95 AND -87.50, false) AS start_ok,
         COALESCE(end_lat BETWEEN 41.60 AND 42.10
                  AND end_lng BETWEEN -87.95 AND -87.50, false)   AS end_ok
  FROM trips
)
SELECT ride_id, mes, dur_min,
       (started_at IS NULL OR ended_at IS NULL)                AS f_null_time,
       COALESCE(dur_min <= 0, false)                           AS f_dur_nonpos,
       COALESCE(dur_min > 0 AND dur_min < 1, false)            AS f_dur_lt60,
       COALESCE(dur_min > 1440, false)                         AS f_dur_gt24h,
       NOT start_ok                                            AS f_start_geo_bad,
       NOT end_ok                                              AS f_end_geo_bad,
       start_station_name IS NULL                              AS f_no_start_station,
       end_station_name IS NULL                                AS f_no_end_station,
       (lower(coalesce(start_station_name, '')) ~ 'test|repair|charging'
        OR lower(coalesce(end_station_name, '')) ~ 'test|repair|charging') AS f_service_station
FROM b;

-- Viajes validos = ninguna de las 6 banderas que excluyen
CREATE OR REPLACE VIEW trips_validos AS
SELECT t.*, f.dur_min
FROM trips t
JOIN trip_flags f USING (ride_id)
WHERE NOT (f.f_null_time OR f.f_dur_nonpos OR f.f_dur_lt60
           OR f.f_dur_gt24h OR f.f_start_geo_bad OR f.f_service_station);

-- ===== Agregaciones (claves primarias = sin duplicados) =====
CREATE TABLE IF NOT EXISTS daily_usage (
  fecha          date,
  member_casual  text,
  rideable_type  text,
  trips          integer,
  dur_min_sum    double precision,
  mes            char(6),
  PRIMARY KEY (mes,fecha, member_casual, rideable_type)
);

CREATE TABLE IF NOT EXISTS hourly_usage (
  fecha          date,
  hora           smallint,
  member_casual  text,
  trips          integer,
  mes            char(6),
  PRIMARY KEY (mes,fecha, hora, member_casual)
);

CREATE TABLE IF NOT EXISTS station_flow (
  sid         text,
  tipo        text,
  hora        smallint,
  departures  integer,
  arrivals    integer,
  mes         char(6),
  PRIMARY KEY (mes, sid, tipo, hora)
);

CREATE TABLE IF NOT EXISTS etl_log (
  mes                 char(6) PRIMARY KEY,
  filas_fichero       integer,
  duplicados          integer,
  fechas_inicio_nulas integer,
  fuera_ventana       integer,
  filas_cargadas      integer,
  f_null_time         integer,
  f_dur_nonpos        integer,
  f_dur_lt60          integer,
  f_dur_gt24h         integer,
  f_start_geo_bad     integer,
  f_service_station   integer,
  f_no_start_station  integer,
  f_no_end_station    integer,
  f_end_geo_bad       integer,
  valido              integer,
  total               integer,
  cargado_en          timestamptz
);
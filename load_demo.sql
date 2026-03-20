-- Instala a extensao espacial oficial do DuckDB no ambiente local caso ainda nao exista.
INSTALL spatial;
-- Carrega a extensao espacial na conexao atual para habilitar ST_Read, ST_Distance e ST_Point.
LOAD spatial;

DROP TABLE IF EXISTS railways_al;
CREATE TABLE railways_al AS
SELECT
  row_number() OVER () AS railway_id,
  nome,
  geometriaa,
  codtrechof,
  posicaorel,
  tipotrecho,
  bitola,
  eletrifica,
  nrlinhas,
  jurisdicao,
  administra,
  concession,
  operaciona,
  situacaofi,
  cargasupor,
  emarruamen,
  geom
FROM ST_Read('../ferrovias-e-estacoes-ibge-2022/Ferrovias_IBGE 2022_AL.shp');

DROP TABLE IF EXISTS stations_reference;
CREATE TABLE stations_reference AS
SELECT
  row_number() OVER () AS station_id,
  nome,
  geometriaa,
  operaciona,
  situacaofi,
  matconstr,
  alturaapro,
  turistica,
  cultura,
  administra,
  classeativ,
  divisaoati,
  grupoative,
  proprioadm,
  cep,
  pais,
  unidadefed,
  bairro,
  logradouro,
  bloco,
  numerosequ,
  numerometr,
  numeropavi,
  tipoedifme,
  jurisdicao,
  concession,
  CD_MUN,
  municipio,
  Latitude,
  Longitude,
  geom
FROM ST_Read('../ferrovias-e-estacoes-ibge-2022/Estacoes ferroviarias.shp');

DROP TABLE IF EXISTS stations_iso1_candidate;
CREATE TABLE stations_iso1_candidate AS
SELECT *
FROM stations_reference
WHERE NOT (Latitude = -9.50339 AND Longitude = -36.02039);

DROP TABLE IF EXISTS stations_iso2_candidate;
CREATE TABLE stations_iso2_candidate AS
SELECT
  * REPLACE (
    CASE
      WHEN Latitude = -9.50339 AND Longitude = -36.02039 THEN ST_Point(ST_X(geom) + 0.02, ST_Y(geom) + 0.02)
      ELSE geom
    END AS geom
  )
FROM stations_reference;

DROP TABLE IF EXISTS iso2_station_rail_distance_check;
CREATE TABLE iso2_station_rail_distance_check AS
WITH nearest_distance AS (
  SELECT
    s.nome AS station_name,
    MIN(ST_Distance(s.geom, r.geom)) AS min_distance_deg
  FROM stations_iso2_candidate s
  CROSS JOIN railways_al r
  GROUP BY s.nome
)
SELECT station_name, min_distance_deg
FROM nearest_distance;

DROP TABLE IF EXISTS stations_iso3_candidate;
CREATE TABLE stations_iso3_candidate AS
SELECT
  * REPLACE (
    CASE
      WHEN Latitude = -9.50339 AND Longitude = -36.02039 THEN ST_Point(ST_X(geom) + 0.01, ST_Y(geom) + 0.01)
      ELSE geom
    END AS geom
  )
FROM stations_reference;

DROP TABLE IF EXISTS iso3_station_position_check;
CREATE TABLE iso3_station_position_check AS
SELECT
  nome AS station_name,
  ABS(ST_X(geom) - Longitude) AS delta_lon_deg,
  ABS(ST_Y(geom) - Latitude) AS delta_lat_deg
FROM stations_iso3_candidate;

DROP TABLE IF EXISTS stations_iso4_candidate;
CREATE TABLE stations_iso4_candidate AS
SELECT
  * REPLACE (
    CASE
      WHEN Latitude = -9.8775 AND Longitude = -36.74705 THEN 'Sim'
      ELSE operaciona
    END AS operaciona
  )
FROM stations_reference;

DROP TABLE IF EXISTS dataset_snapshot_metadata;
CREATE TABLE dataset_snapshot_metadata AS
SELECT
  'ferrovias-e-estacoes-ibge-2022' AS dataset_name,
  TIMESTAMP '2022-12-31 00:00:00' AS snapshot_ts,
  2022 AS snapshot_year,
  'Timestamp inferido do nome da base fornecida pelo usuario' AS observation;

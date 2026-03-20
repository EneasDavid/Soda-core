-- Instala a extensao espacial oficial do DuckDB no ambiente local caso ainda nao exista.
INSTALL spatial;
-- Carrega a extensao espacial na conexao atual para habilitar ST_Read, ST_Distance e ST_Point.
LOAD spatial;

-- Remove a tabela de ferrovias da execucao anterior para permitir reprocessamento idempotente.
DROP TABLE IF EXISTS railways_al;
-- Cria a tabela base das ferrovias a partir do shapefile fornecido pelo usuario.
CREATE TABLE railways_al AS
SELECT
  -- Gera uma chave tecnica simples para facilitar consultas e depuracao.
  row_number() OVER () AS railway_id,
  -- Mantem o nome da feicao ferroviaria como veio do shapefile.
  nome,
  -- Preserva o atributo original que descreve alguma caracteristica da geometria na fonte.
  geometriaa,
  -- Preserva o codigo do trecho ferroviario.
  codtrechof,
  -- Preserva a posicao relativa do trecho.
  posicaorel,
  -- Preserva o tipo do trecho.
  tipotrecho,
  -- Preserva a bitola informada na fonte.
  bitola,
  -- Preserva o atributo de eletrificacao.
  eletrifica,
  -- Preserva o numero de linhas informado.
  nrlinhas,
  -- Preserva a jurisdicao da feicao.
  jurisdicao,
  -- Preserva a administracao da feicao.
  administra,
  -- Preserva a concessionaria quando existir.
  concession,
  -- Preserva o status operacional informado.
  operaciona,
  -- Preserva a situacao fisica do trecho.
  situacaofi,
  -- Preserva a capacidade de carga suportada quando existir.
  cargasupor,
  -- Preserva o indicador de arruamento.
  emarruamen,
  -- Mantem a geometria do trecho ferroviario como GEOMETRY no DuckDB.
  geom
-- Le a camada diretamente do shapefile original informado pelo usuario.
FROM ST_Read('../ferrovias-e-estacoes-ibge-2022/Ferrovias_IBGE 2022_AL.shp');

-- Remove a tabela base de estacoes da execucao anterior para permitir reprocessamento idempotente.
DROP TABLE IF EXISTS stations_reference;
-- Cria a tabela de referencia das estacoes exatamente como recebida na base do usuario.
CREATE TABLE stations_reference AS
SELECT
  -- Gera uma chave tecnica simples para cada estacao.
  row_number() OVER () AS station_id,
  -- Mantem o nome original da estacao ou edificacao ferroviaria.
  nome,
  -- Preserva o atributo original da base.
  geometriaa,
  -- Preserva o status operacional informado na fonte.
  operaciona,
  -- Preserva a situacao fisica informada na fonte.
  situacaofi,
  -- Preserva o material construtivo quando existir.
  matconstr,
  -- Preserva a altura aproximada quando existir.
  alturaapro,
  -- Preserva o indicador turistico.
  turistica,
  -- Preserva o indicador cultural.
  cultura,
  -- Preserva o responsavel administrativo.
  administra,
  -- Preserva a classe de atividade.
  classeativ,
  -- Preserva a divisao de atividade.
  divisaoati,
  -- Preserva o grupo de atividade.
  grupoative,
  -- Preserva a informacao sobre proprio administrado.
  proprioadm,
  -- Preserva o CEP quando existir.
  cep,
  -- Preserva o pais quando existir.
  pais,
  -- Preserva a unidade federativa quando existir.
  unidadefed,
  -- Preserva o bairro quando existir.
  bairro,
  -- Preserva o logradouro quando existir.
  logradouro,
  -- Preserva o bloco quando existir.
  bloco,
  -- Preserva o numero sequencial quando existir.
  numerosequ,
  -- Preserva o numero metrico quando existir.
  numerometr,
  -- Preserva o numero de pavimentos quando existir.
  numeropavi,
  -- Preserva o tipo de edificacao.
  tipoedifme,
  -- Preserva a jurisdicao da estacao.
  jurisdicao,
  -- Preserva a concessionaria quando existir.
  concession,
  -- Preserva o codigo do municipio.
  CD_MUN,
  -- Preserva o nome do municipio.
  municipio,
  -- Preserva a latitude original da base.
  Latitude,
  -- Preserva a longitude original da base.
  Longitude,
  -- Mantem a geometria pontual da estacao como GEOMETRY no DuckDB.
  geom
-- Le a camada diretamente do shapefile original informado pelo usuario.
FROM ST_Read('../ferrovias-e-estacoes-ibge-2022/Estacoes ferroviarias.shp');

-- Remove a tabela candidata de completude da execucao anterior.
DROP TABLE IF EXISTS stations_iso1_candidate;
-- Cria uma versao degradada da base removendo uma estacao para simular omissao.
CREATE TABLE stations_iso1_candidate AS
SELECT
  -- Copia todas as colunas da tabela de referencia.
  *
-- Usa a tabela de referencia como ponto de partida.
FROM stations_reference
-- Remove a estacao escolhida por coordenadas para evitar dependencia de acentos no nome.
WHERE NOT (Latitude = -9.50339 AND Longitude = -36.02039);

-- Remove a tabela candidata da ISO 2 da execucao anterior.
DROP TABLE IF EXISTS stations_iso2_candidate;
-- Cria uma versao degradada deslocando uma estacao para longe da ferrovia.
CREATE TABLE stations_iso2_candidate AS
SELECT
  -- Copia todas as colunas e substitui apenas a geometria quando a estacao escolhida for encontrada.
  * REPLACE (
    -- Gera uma nova geometria deslocada para simular inconsistencia logica de rede.
    CASE
      -- Seleciona a estacao usada no teste por coordenadas estaveis.
      WHEN Latitude = -9.50339 AND Longitude = -36.02039 THEN ST_Point(ST_X(geom) + 0.02, ST_Y(geom) + 0.02)
      -- Mantem a geometria original para todas as demais estacoes.
      ELSE geom
    END AS geom
  )
-- Parte da tabela de referencia original.
FROM stations_reference;

-- Remove a tabela agregada da ISO 2 da execucao anterior.
DROP TABLE IF EXISTS iso2_station_rail_distance_check;
-- Materializa a distancia minima entre cada estacao candidata e a malha ferroviaria.
CREATE TABLE iso2_station_rail_distance_check AS
WITH nearest_distance AS (
  -- Calcula a menor distancia entre cada estacao e qualquer trecho ferroviario.
  SELECT
    -- Explicita o nome da estacao em uma coluna dedicada para o check do Soda.
    s.nome AS station_name,
    -- Calcula a menor distancia em graus entre a estacao e a ferrovia mais proxima.
    MIN(ST_Distance(s.geom, r.geom)) AS min_distance_deg
  -- Usa a tabela candidata da ISO 2 como origem das estacoes.
  FROM stations_iso2_candidate s
  -- Cruza com todos os trechos ferroviarios para encontrar a menor distancia.
  CROSS JOIN railways_al r
  -- Agrupa por estacao para obter uma unica distancia minima por feicao.
  GROUP BY s.nome
)
-- Materializa o resultado para que o Soda consulte apenas colunas tabulares simples.
SELECT
  -- Mantem o nome da estacao.
  station_name,
  -- Mantem a distancia minima calculada.
  min_distance_deg
-- Le o resultado intermediario que ja contem uma linha por estacao.
FROM nearest_distance;

-- Remove a tabela candidata da ISO 3 da execucao anterior.
DROP TABLE IF EXISTS stations_iso3_candidate;
-- Cria uma versao degradada deslocando uma estacao em relacao aos atributos longitude e latitude.
CREATE TABLE stations_iso3_candidate AS
SELECT
  -- Copia todas as colunas e substitui apenas a geometria quando a estacao escolhida for encontrada.
  * REPLACE (
    -- Gera uma nova geometria deslocada para simular erro de precisao posicional.
    CASE
      -- Seleciona a mesma estacao por coordenadas para produzir um erro posicional mensuravel.
      WHEN Latitude = -9.50339 AND Longitude = -36.02039 THEN ST_Point(ST_X(geom) + 0.01, ST_Y(geom) + 0.01)
      -- Mantem a geometria original para todas as demais estacoes.
      ELSE geom
    END AS geom
  )
-- Parte da tabela de referencia original.
FROM stations_reference;

-- Remove a tabela agregada da ISO 3 da execucao anterior.
DROP TABLE IF EXISTS iso3_station_position_check;
-- Materializa o delta entre a geometria e as coordenadas tabulares da base.
CREATE TABLE iso3_station_position_check AS
SELECT
  -- Renomeia o nome da estacao para ficar autoexplicativo no terminal.
  nome AS station_name,
  -- Calcula o erro absoluto entre a longitude da geometria e a longitude tabular.
  ABS(ST_X(geom) - Longitude) AS delta_lon_deg,
  -- Calcula o erro absoluto entre a latitude da geometria e a latitude tabular.
  ABS(ST_Y(geom) - Latitude) AS delta_lat_deg
-- Usa a tabela candidata da ISO 3 como origem.
FROM stations_iso3_candidate;

-- Remove a tabela candidata da ISO 4 da execucao anterior.
DROP TABLE IF EXISTS stations_iso4_candidate;
-- Cria uma versao degradada com atributo tematico incoerente.
CREATE TABLE stations_iso4_candidate AS
SELECT
  -- Copia todas as colunas e substitui apenas o status operacional da estacao escolhida.
  * REPLACE (
    -- Forca um valor tematicamente incoerente para a estacao destruida escolhida.
    CASE
      -- Seleciona a estacao destruida por coordenadas para simular classificacao semantica incorreta.
      WHEN Latitude = -9.8775 AND Longitude = -36.74705 THEN 'Sim'
      -- Mantem o valor original para todas as demais estacoes.
      ELSE operaciona
    END AS operaciona
  )
-- Parte da tabela de referencia original.
FROM stations_reference;

-- Remove a tabela de metadados temporais da execucao anterior.
DROP TABLE IF EXISTS dataset_snapshot_metadata;
-- Cria uma tabela simples de metadados para demonstrar a capacidade temporal do Soda.
CREATE TABLE dataset_snapshot_metadata AS
SELECT
  -- Registra o nome logico da base avaliada.
  'ferrovias-e-estacoes-ibge-2022' AS dataset_name,
  -- Registra um timestamp coerente com o ano da base informado pelo usuario.
  TIMESTAMP '2022-12-31 00:00:00' AS snapshot_ts,
  -- Registra o ano para consulta humana e auditoria rapida.
  2022 AS snapshot_year,
  -- Explica a origem do timestamp usado na demonstracao.
  'Timestamp inferido do nome da base fornecida pelo usuario' AS observation;

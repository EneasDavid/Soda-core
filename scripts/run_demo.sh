#!/bin/zsh

# Evita o uso de variaveis nao definidas e propaga falhas em pipelines sem abortar scans intencionalmente reprovados.
set -uo pipefail

# Descobre a raiz do projeto a partir da localizacao deste script.
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
# Entra na raiz do projeto para que caminhos relativos usados pelo Soda resolvam corretamente.
cd "$ROOT_DIR"
# Aponta para o Python do ambiente local do projeto.
PYTHON_BIN="$ROOT_DIR/.venv/bin/python"
# Aponta para o executavel do Soda Core instalado no ambiente local do projeto.
SODA_BIN="$ROOT_DIR/.venv/bin/soda"
# Aponta para o arquivo de configuracao do data source usado pelo Soda.
CONFIG_FILE="$ROOT_DIR/ds_config.yml"

# Garante a existencia da pasta onde os logs reais de terminal serao gravados.
mkdir -p "$ROOT_DIR/artifacts"

# Executa o carregamento do banco DuckDB e grava o terminal real em log.
"$PYTHON_BIN" "$ROOT_DIR/scripts/load_duckdb.py" | tee "$ROOT_DIR/artifacts/00_load.log"

# Testa a conexao do Soda com o banco DuckDB e grava o terminal real em log.
PYTHONWARNINGS=ignore "$SODA_BIN" test-connection -d ferrovias_duckdb -c "$CONFIG_FILE" -V | tee "$ROOT_DIR/artifacts/00_test_connection.log"

# Executa o scan da ISO 1 e continua mesmo se o check falhar, pois a falha e intencional para provar a capacidade.
PYTHONWARNINGS=ignore "$SODA_BIN" scan -d ferrovias_duckdb -c "$CONFIG_FILE" "$ROOT_DIR/checks/iso_1_completude.yml" -V | tee "$ROOT_DIR/artifacts/iso_1_completude.log" || true
# Executa o scan da ISO 2 e continua mesmo se o check falhar, pois a falha e intencional para provar a capacidade.
PYTHONWARNINGS=ignore "$SODA_BIN" scan -d ferrovias_duckdb -c "$CONFIG_FILE" "$ROOT_DIR/checks/iso_2_consistencia_logica.yml" -V | tee "$ROOT_DIR/artifacts/iso_2_consistencia_logica.log" || true
# Executa o scan da ISO 3 e continua mesmo se o check falhar, pois a falha e intencional para provar a capacidade.
PYTHONWARNINGS=ignore "$SODA_BIN" scan -d ferrovias_duckdb -c "$CONFIG_FILE" "$ROOT_DIR/checks/iso_3_precisao_posicional.yml" -V | tee "$ROOT_DIR/artifacts/iso_3_precisao_posicional.log" || true
# Executa o scan da ISO 4 e continua mesmo se o check falhar, pois a falha e intencional para provar a capacidade.
PYTHONWARNINGS=ignore "$SODA_BIN" scan -d ferrovias_duckdb -c "$CONFIG_FILE" "$ROOT_DIR/checks/iso_4_qualidade_tematica.yml" -V | tee "$ROOT_DIR/artifacts/iso_4_qualidade_tematica.log" || true
# Executa o scan da ISO 5 e continua mesmo se o check falhar, pois a falha e intencional para provar a capacidade.
PYTHONWARNINGS=ignore "$SODA_BIN" scan -d ferrovias_duckdb -c "$CONFIG_FILE" "$ROOT_DIR/checks/iso_5_qualidade_temporal.yml" -V | tee "$ROOT_DIR/artifacts/iso_5_qualidade_temporal.log" || true

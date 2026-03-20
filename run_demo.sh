#!/bin/zsh

set -uo pipefail

root_dir="$(cd "$(dirname "$0")" && pwd)"
cd "$root_dir"

python_bin="$root_dir/.venv/bin/python"
soda_bin="$root_dir/.venv/bin/soda"
config_file="$root_dir/ds_config.yml"

mkdir -p "$root_dir/artifacts"

"$python_bin" "$root_dir/load_duckdb.py" | tee "$root_dir/artifacts/00_load.log"
PYTHONWARNINGS=ignore "$soda_bin" test-connection -d ferrovias_duckdb -c "$config_file" -V | tee "$root_dir/artifacts/00_test_connection.log"
PYTHONWARNINGS=ignore "$soda_bin" scan -d ferrovias_duckdb -c "$config_file" "$root_dir/checks/iso_1_completude.yml" -V | tee "$root_dir/artifacts/iso_1_completude.log" || true
PYTHONWARNINGS=ignore "$soda_bin" scan -d ferrovias_duckdb -c "$config_file" "$root_dir/checks/iso_2_consistencia_logica.yml" -V | tee "$root_dir/artifacts/iso_2_consistencia_logica.log" || true
PYTHONWARNINGS=ignore "$soda_bin" scan -d ferrovias_duckdb -c "$config_file" "$root_dir/checks/iso_3_precisao_posicional.yml" -V | tee "$root_dir/artifacts/iso_3_precisao_posicional.log" || true
PYTHONWARNINGS=ignore "$soda_bin" scan -d ferrovias_duckdb -c "$config_file" "$root_dir/checks/iso_4_qualidade_tematica.yml" -V | tee "$root_dir/artifacts/iso_4_qualidade_tematica.log" || true
PYTHONWARNINGS=ignore "$soda_bin" scan -d ferrovias_duckdb -c "$config_file" "$root_dir/checks/iso_5_qualidade_temporal.yml" -V | tee "$root_dir/artifacts/iso_5_qualidade_temporal.log" || true

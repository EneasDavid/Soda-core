# Soda Core ISO 19157 Demo

Este projeto demonstra como avaliar cinco dimensoes da ISO 19157:2023 usando `Soda Core` sobre a base `ferrovias-e-estacoes-ibge-2022`.

## Estrutura

- `ds_config.yml`: conexao do Soda com o DuckDB local.
- `sql/load_demo.sql`: carga da base e criacao das tabelas de demonstracao.
- `checks/`: um arquivo de check por dimensao ISO.
- `scripts/load_duckdb.py`: executa o SQL de carga no DuckDB.
- `scripts/run_demo.sh`: roda carga, teste de conexao e os cinco scans.
- `artifacts/`: logs reais produzidos em terminal.
- `out.txt`: resumo simples das funcoes e das saidas reais observadas.

## Requisito de Python

Use Python 3.9 para a demo com `soda-core-duckdb==3.5.6`.

## Execucao

```bash
/usr/bin/python3 -m venv .venv
.venv/bin/pip install -U pip
.venv/bin/pip install -r requirements.txt
zsh scripts/run_demo.sh
```

"""Executa o SQL comentado que prepara o DuckDB local para a demo ISO 19157."""

# Importa Path para localizar os arquivos do projeto de forma robusta.
from pathlib import Path

# Importa duckdb para abrir o banco local e executar o SQL de preparacao.
import duckdb
# Importa sqlparse para dividir o arquivo SQL em instrucoes seguras antes da execucao.
import sqlparse


# Calcula a raiz do projeto a partir da localizacao deste script.
PROJECT_ROOT = Path(__file__).resolve().parent.parent
# Aponta para o arquivo de banco DuckDB que sera criado ou reutilizado.
DATABASE_PATH = PROJECT_ROOT / "data" / "ferrovias_iso19157.duckdb"
# Aponta para o arquivo SQL comentado que constroi toda a demo.
SQL_PATH = PROJECT_ROOT / "sql" / "load_demo.sql"


# Le todo o conteudo SQL em memoria para executar as instrucoes em sequencia.
sql_text = SQL_PATH.read_text(encoding="utf-8")

# Abre a conexao com o banco DuckDB local no caminho definido acima.
connection = duckdb.connect(str(DATABASE_PATH))

try:
    # Divide o script em comandos SQL individuais para evitar problemas com multiplas instrucoes em um unico execute.
    statements = [statement.strip() for statement in sqlparse.split(sql_text) if statement.strip()]
    # Executa cada comando na ordem em que foi escrito no arquivo SQL.
    for index, statement in enumerate(statements, start=1):
        # Informa no terminal qual comando esta sendo executado para facilitar auditoria.
        print(f"[load] executando comando {index}/{len(statements)}")
        # Envia o comando atual para o DuckDB.
        connection.execute(statement)

    # Consulta a quantidade de ferrovias carregadas para confirmar a carga da camada linear.
    railway_count = connection.execute("SELECT COUNT(*) FROM railways_al").fetchone()[0]
    # Consulta a quantidade de estacoes carregadas para confirmar a carga da camada pontual.
    station_count = connection.execute("SELECT COUNT(*) FROM stations_reference").fetchone()[0]
    # Mostra no terminal um resumo simples da carga concluida.
    print(f"[load] railways_al={railway_count}")
    # Mostra no terminal um resumo simples da carga concluida.
    print(f"[load] stations_reference={station_count}")
    # Informa que o banco esta pronto para os scans do Soda.
    print(f"[load] banco pronto em {DATABASE_PATH}")
finally:
    # Fecha a conexao ao final para liberar o arquivo do banco.
    connection.close()

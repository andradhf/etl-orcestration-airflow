FROM apache/airflow:3.1.0-python3.11

# Library build untuk psycopg2 (dibutuhkan dbt-postgres jika tidak ada wheel)
USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends gcc libpq-dev \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*
USER airflow

# Provider Airflow (environment Airflow)
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt

# dbt di virtualenv terpisah supaya tidak bentrok dengan dependency Airflow
# Jalankan lewat: /home/airflow/dbt_venv/bin/dbt <command>
RUN python -m venv /home/airflow/dbt_venv \
    && /home/airflow/dbt_venv/bin/pip install --no-cache-dir dbt-core dbt-postgres

COPY dags/ /opt/airflow/dags/

EXPOSE 8080
CMD ["standalone"]

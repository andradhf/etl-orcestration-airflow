# Brantas Airflow

Pipeline ETL berbasis **Apache Airflow** yang di-deploy menggunakan **Docker**.

| Tahap | Tool | Peran |
|-------|------|-------|
| Extract / Load | [Airbyte](https://airbyte.com/) | Menarik data dari sumber dan memuat ke staging di PostgreSQL |
| Transform | [dbt-core](https://docs.getdbt.com/) | Membersihkan dan memodelkan data (staging → marts) |
| Orkestrasi | [Apache Airflow](https://airflow.apache.org/) 3.1 | Menjadwalkan dan memantau seluruh alur |
| Storage | PostgreSQL | Data warehouse tujuan |

## Arsitektur

```
┌──────────────┐    ┌──────────────┐    ┌─────────────────────────┐
│ Data Sources │───▶│   Airbyte    │───▶│ PostgreSQL (raw/staging) │
│ (API, DB,..) │    │  (extract)   │    └────────────┬────────────┘
└──────────────┘    └──────▲───────┘                 │
                           │ trigger sync            ▼
                    ┌──────┴───────┐         ┌──────────────┐
                    │   Airflow    │────────▶│   dbt-core   │
                    │ (orchestrate)│  dbt run│ (transform)  │
                    └──────────────┘  & test └──────┬───────┘
                                                    ▼
                                         ┌─────────────────────┐
                                         │ PostgreSQL (marts)  │
                                         └─────────────────────┘
```

Alur DAG umum:

1. Airflow memicu sync koneksi Airbyte dan menunggu sampai selesai.
2. Airflow menjalankan `dbt run` lalu `dbt test`.
3. Hasil akhir tersimpan di schema `marts` pada PostgreSQL.

## Struktur Repository

```
brantas-airflow/
├── dags/              # Definisi DAG Airflow
├── jobs/              # Logic/job yang dipanggil oleh DAG
├── Dockerfile         # Image Airflow (apache/airflow:3.1.0-python3.11)
├── railway.toml       # Konfigurasi deploy Railway (healthcheck)
├── pyproject.toml     # Metadata project & dependency (uv)
├── uv.lock
└── .python-version
```

## Prasyarat

- [Docker](https://docs.docker.com/get-docker/) dan Docker Compose
- [uv](https://docs.astral.sh/uv/) (opsional, untuk development lokal)
- Instance Airbyte yang dapat diakses dari Airflow
- PostgreSQL sebagai tujuan data

## Konfigurasi

Atur kredensial lewat environment variable (jangan commit file `.env`).

| Variable | Keterangan |
|----------|------------|
| `AIRFLOW__DATABASE__SQL_ALCHEMY_CONN` | Koneksi metadata DB Airflow |
| `AIRFLOW__CORE__FERNET_KEY` | Kunci enkripsi connection/variable |
| `AIRBYTE_HOST` / `AIRBYTE_CLIENT_ID` / `AIRBYTE_CLIENT_SECRET` | Akses API Airbyte |
| `AIRBYTE_CONNECTION_ID` | ID koneksi Airbyte yang di-sync |
| `DWH_HOST` / `DWH_PORT` / `DWH_USER` / `DWH_PASSWORD` / `DWH_DB` | PostgreSQL tujuan (dipakai dbt) |

> Nama variable di atas adalah usulan; sesuaikan dengan implementasi DAG.

## Menjalankan dengan Docker

Build image:

```bash
docker build -t brantas-airflow .
```

Jalankan:

```bash
docker run -p 8080:8080 --env-file .env brantas-airflow
```

Airflow UI tersedia di <http://localhost:8080>. Image menjalankan `airflow standalone`, yang cocok untuk dev/staging. Untuk produksi, pisahkan komponen (api-server, scheduler, dag-processor, triggerer) dan gunakan metadata DB PostgreSQL terpisah.

## Development Lokal

```bash
uv sync
```

Letakkan DAG baru di `dags/` dan logic pendukungnya di `jobs/`.

## Deployment

Project dikonfigurasi untuk [Railway](https://railway.app/) lewat `railway.toml`:

- Builder: `Dockerfile`
- Healthcheck: `/api/v2/monitor/health` (timeout 300 detik)
- Restart policy: `ON_FAILURE`

## Catatan / TODO

- [ ] `Dockerfile` menyalin `requirements.txt` yang belum ada. Buat file tersebut (mis. `uv export --no-dev > requirements.txt`) dan tambahkan `apache-airflow-providers-airbyte`, `dbt-core`, `dbt-postgres`.
- [ ] Versi Python tidak konsisten: image memakai 3.11, sedangkan `pyproject.toml` / `.python-version` memakai 3.12.
- [ ] Tambahkan project dbt (mis. `dbt/`) dan salin ke image.
- [ ] Buat DAG ETL pertama (Airbyte sync → dbt run → dbt test).
- [ ] Sediakan `docker-compose.yml` untuk menjalankan Airflow + Airbyte + PostgreSQL secara lokal.

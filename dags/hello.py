from datetime import datetime

from airflow.sdk import dag, task


@dag(
    dag_id="hello",
    schedule=None,
    start_date=datetime(2025, 1, 1),
    catchup=False,
    tags=["example"],
)
def hello():
    @task
    def say_hello():
        print("Hello from Brantas Airflow!")

    say_hello()


hello()

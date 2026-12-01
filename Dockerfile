FROM apache/airflow:3.1.0-python3.11
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt
COPY dags/ /opt/airflow/dags/
EXPOSE 8080
CMD ["standalone"]

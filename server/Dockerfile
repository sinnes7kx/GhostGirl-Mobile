FROM python:3.12-slim
WORKDIR /app
COPY daily.py ghosts.py .
ENV DAILY_BIND=0.0.0.0 DAILY_DB=/data/daily.sqlite3 PORT=8080
RUN mkdir /data && chown 10001:10001 /data
USER 10001:10001
VOLUME ["/data"]
EXPOSE 8080
CMD ["python","daily.py"]

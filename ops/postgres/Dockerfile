FROM postgres:16-bookworm
RUN apt-get update \
    && apt-get install -y postgresql-16-partman postgresql-contrib-16 \
    && rm -rf /var/lib/apt/lists/*

FROM postgres:16-bookworm
RUN apt-get update \
 && apt-get install -y postgresql-16-partman postgresql-16-btree-gist \
 && rm -rf /var/lib/apt/lists/*

FROM python:3.14-slim
LABEL local.repo="non7top/centreon-ubuntu" local.purpose="lint" local.lifecycle="disposable"
RUN rm -rf /var/lib/apt/lists/* \
    && apt-get update \
    && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir pre-commit==4.5.1 \
    && install -d -m 1777 /cache
ENV HOME=/tmp PRE_COMMIT_HOME=/cache

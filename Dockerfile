FROM python:3.12-slim@sha256:5e2bdb1b0d542d5039cffb8181c65930093949194a65c365dfb1b0fe13a4fa5b AS python-base
FROM ghcr.io/astral-sh/uv:0.10.7 AS uv

FROM python-base AS build
COPY --from=uv /uv /usr/local/bin/uv
ENV UV_LINK_MODE=copy UV_PYTHON_DOWNLOADS=never
WORKDIR /app

COPY pyproject.toml uv.lock README.md ./
RUN --mount=type=cache,target=/root/.cache/uv \
    uv sync --frozen --no-dev --extra tui --extra embedding-pgvector --extra all_source --no-install-project

COPY src/groundworkers/ src/groundworkers/
ARG GROUNDWORKERS_VERSION=0.11.0
# Hatch derives the version from Git in a checkout. The image build has no .git.
RUN --mount=type=cache,target=/root/.cache/uv \
    SETUPTOOLS_SCM_PRETEND_VERSION="$GROUNDWORKERS_VERSION" \
    uv sync --frozen --no-dev --extra tui --extra embedding-pgvector --extra all_source --no-editable

FROM python-base AS runtime
ENV PATH="/app/.venv/bin:$PATH" \
    OA_CONFIG_PATH=/run/groundworkers/config.toml \
    HOME=/tmp \
    PYTHONUNBUFFERED=1
WORKDIR /app
COPY --from=build /app/.venv /app/.venv

USER 1000:1000
EXPOSE 8000
ENTRYPOINT ["groundworkers"]
CMD ["--transport", "streamable-http", "--host", "0.0.0.0", "--port", "8000"]

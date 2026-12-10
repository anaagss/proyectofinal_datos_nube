FROM python:3.12-slim

COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/uv

ENV UV_COMPILE_BYTECODE=1 UV_LINK_MODE=copy PYTHONUNBUFFERED=1
WORKDIR /app

# 1) dependencias (capa cacheable)
COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev --no-install-project

# 2) código
COPY src ./src
RUN uv sync --frozen --no-dev

RUN useradd --create-home etl
USER etl
ENV PATH="/app/.venv/bin:$PATH"

CMD ["etl"]

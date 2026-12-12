FROM python:3.12-slim

WORKDIR /app

COPY pyproject.toml ./
COPY src/ ./src/
COPY notebooks/ ./notebooks/

RUN pip install --no-cache-dir uv \
    && uv sync --no-dev --no-install-project

ENV PATH="/app/.venv/bin:$PATH"
ENV PYTHONUNBUFFERED=1
ENV MPLBACKEND=Agg

CMD ["python", "src/etl.py"]

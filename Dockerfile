FROM kmyuhkyuk/twitch-drops-miner-base-alpine:latest

# Set environment variables
ENV PORT=8080

WORKDIR /app

# Copy project metadata and install dependencies
COPY pyproject.toml .

# Install Python dependencies. The base image ships its standard library without bytecode, and
# PYTHONDONTWRITEBYTECODE keeps it that way, so without this step every start and every health
# check compiles it again.
RUN pip install --no-cache-dir . \
    && pip uninstall --yes pip \
    && python -m compileall -q -x '/(site-packages|test|idlelib|ensurepip|tkinter|turtledemo|pydoc_data)/' \
        "$(python -c 'import sysconfig; print(sysconfig.get_path("stdlib"))')"

# Copy application code
COPY LICENSE /app/LICENSE
COPY main.py ./
COPY src/ ./src/
COPY lang/ ./lang/
COPY icons/ ./icons/
COPY web/ ./web/

# Compile the application, and create the data directory for persistent storage
RUN python -m compileall -q src \
    && mkdir -p /app/data /app/logs && chmod 700 /app/data /app/logs

# Expose web port
EXPOSE 8080

# Health check. Exec form: a timeout kills the probe itself, not a shell that orphans it.
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:8080/healthz')"]

# Reap orphaned processes, such as browser helpers, with or without Docker's --init.
# -s avoids tini's warning when --init makes it a child of Docker's own init.
ENTRYPOINT ["/sbin/tini", "-s", "--"]

# Run the application (web GUI is now default)
CMD ["python", "main.py"]
# Gemma inference server for Cloud Run (GPU) — Ollama with the model baked in.
#
# Cloud Run has no persistent disk, so pulling a multi-GB model at cold
# start would be slow and flaky. Instead we bake the model into the image:
# start ollama during build, pull the model, and ship the blobs inside.
FROM ollama/ollama:latest

# Which model to bake in. Override at build time:
#   --build-arg MODEL=gemma4:31b-it-q4_K_M
ARG MODEL=gemma4:12b-it-q4_K_M
ENV MODEL=${MODEL}

# Ollama must listen on the port Cloud Run provides (default 8080) on all
# interfaces. PORT is injected at runtime; entrypoint wires it up.
ENV OLLAMA_HOST=0.0.0.0:8080

# Bake the model: run a temporary server, pull, then shut it down. The
# pulled blobs persist in the image layer under /root/.ollama.
RUN ollama serve & \
    server_pid=$! ; \
    until ollama list >/dev/null 2>&1 ; do sleep 1 ; done ; \
    ollama pull "${MODEL}" ; \
    kill "${server_pid}"

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# The base image sets ENTRYPOINT to ollama; override it with our script.
ENTRYPOINT ["/entrypoint.sh"]

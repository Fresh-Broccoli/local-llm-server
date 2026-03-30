# =============================================================================
# Makefile - llama-server lifecycle management
# =============================================================================

SCRIPT     := ./start_llama_server.sh
PID_FILE   := /tmp/llama-server.pid
LOG_FILE   := /tmp/llama-server.log
MODEL      ?=

.PHONY: start stop restart status logs help

# Default target
help:
	@echo ""
	@echo "Usage: make <target> [MODEL=/path/to/model.gguf]"
	@echo ""
	@echo "Targets:"
	@echo "  start    Start the llama-server (uses default model if MODEL not set)"
	@echo "  stop     Stop the running llama-server"
	@echo "  restart  Stop then start the server"
	@echo "  status   Show whether the server is running"
	@echo "  logs     Tail the server log"
	@echo ""
	@echo "Examples:"
	@echo "  make start"
	@echo "  make start MODEL=/path/to/my-model.gguf"
	@echo "  make stop"
	@echo "  make restart"
	@echo ""

start:
	@chmod +x $(SCRIPT)
	@$(SCRIPT) $(MODEL)

stop:
	@if [ ! -f "$(PID_FILE)" ]; then \
		echo "[INFO] No PID file found - server may not be running."; \
		exit 0; \
	fi; \
	PID=$$(cat $(PID_FILE)); \
	if kill -0 "$$PID" 2>/dev/null; then \
		echo "[INFO] Stopping llama-server (PID $$PID)..."; \
		kill "$$PID"; \
		rm -f $(PID_FILE); \
		echo "[OK] Server stopped."; \
	else \
		echo "[INFO] Process $$PID not found - removing stale PID file."; \
		rm -f $(PID_FILE); \
	fi

restart: stop start

status:
	@if [ ! -f "$(PID_FILE)" ]; then \
		echo "[STATUS] llama-server is NOT running (no PID file)."; \
	else \
		PID=$$(cat $(PID_FILE)); \
		if kill -0 "$$PID" 2>/dev/null; then \
			echo "[STATUS] llama-server is running (PID $$PID)."; \
		else \
			echo "[STATUS] llama-server is NOT running (stale PID $$PID)."; \
		fi; \
	fi

logs:
	@if [ ! -f "$(LOG_FILE)" ]; then \
		echo "[INFO] No log file found at $(LOG_FILE)."; \
	else \
		tail -f $(LOG_FILE); \
	fi

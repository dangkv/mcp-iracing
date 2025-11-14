# ---- Config ----
PYTHON := uv
SERVER := server.py
PIDFILE := .mcp_server.pid
LOGFILE := server.log
MODEL ?= gemma3:1b

# ---- Setup ----
.PHONY: install
install: ## Install Python deps (uv)
	$(PYTHON) sync

# ---- Foreground runs ----
.PHONY: run
run: ## Run MCP server (foreground, no inspector)
	$(PYTHON) run python $(SERVER)

.PHONY: dev
dev: ## Run with MCP Inspector (requires Node >= 18)
	$(PYTHON) run mcp dev $(SERVER)

# ---- Background service ----
.PHONY: start
start: ## Start server in background (writes PID, logs to server.log)
	@rm -f $(PIDFILE)
	@nohup $(PYTHON) run python $(SERVER) > $(LOGFILE) 2>&1 & echo $$! > $(PIDFILE)
	@echo "Started $(SERVER) (pid `cat $(PIDFILE)`), logging to $(LOGFILE)"

.PHONY: stop
stop: ## Stop background server (uses PID file if present)
	@if [ -f $(PIDFILE) ]; then \
	  kill `cat $(PIDFILE)` 2>/dev/null || true; \
	  rm -f $(PIDFILE); \
	  echo "Stopped server (via PID file)."; \
	else \
	  pkill -f "$(SERVER)" 2>/dev/null && echo "Stopped server (pkill fallback)" || echo "No background server found."; \
	fi

.PHONY: status
status: ## Show server status
	@if [ -f $(PIDFILE) ]; then \
	  PID=`cat $(PIDFILE)`; \
	  if ps -p $$PID > /dev/null 2>&1; then \
	    echo "Server is running (pid $$PID)"; \
	  else \
	    echo "PID file exists but process not running"; \
	  fi \
	else \
	  pgrep -fl "$(SERVER)" > /dev/null && echo "Server running (no PID file)" || echo "Server not running"; \
	fi

.PHONY: logs
logs: ## Tail logs
	@touch $(LOGFILE)
	tail -f $(LOGFILE)

.PHONY: clean
clean: ## Remove PID/log files
	rm -f $(PIDFILE) $(LOGFILE)

# ---- Optional: quick local client (ollmcp) ----
.PHONY: client
client: ## Launch Ollama MCP client against this server (MODEL=gemma3:27b to change)
	# Try the short entrypoint; if missing, fall back to the long name via uvx.
	@if command -v ollmcp >/dev/null 2>&1; then \
	  ollmcp --mcp-server ./$(SERVER) --model $(MODEL); \
	else \
	  uvx mcp-client-for-ollama --mcp-server ./$(SERVER) --model $(MODEL); \
	fi

# ---- Help ----
.PHONY: help
help: ## Show help
	@grep -E '^[a-zA-Z_-]+:.*?## ' Makefile | sed 's/:.*##/: /' | sort

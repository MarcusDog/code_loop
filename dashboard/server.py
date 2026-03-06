#!/usr/bin/env python3
"""
code-loop Dashboard Server

Lightweight FastAPI server providing:
- GET  /api/status   - Current run status (JSON)
- GET  /api/logs     - Recent event log entries
- POST /api/feedback - Submit feedback for next iteration
- WS   /ws/logs      - Real-time log streaming via WebSocket
- GET  /             - Single-page dashboard UI
"""

import asyncio
import json
import os
import sys
import time
from pathlib import Path
from typing import List, Optional

from fastapi import FastAPI, WebSocket, WebSocketDisconnect, Request
from fastapi.responses import HTMLResponse, JSONResponse
from fastapi.staticfiles import StaticFiles
import uvicorn

app = FastAPI(title="code-loop Dashboard", version="2.0.0")

# Configuration
RUN_DIR: Optional[str] = os.environ.get("CL_RUN_DIR")
DASHBOARD_PORT: int = int(os.environ.get("CL_DASHBOARD_PORT", "8765"))

# WebSocket connections for log streaming
ws_connections: List[WebSocket] = []


@app.get("/", response_class=HTMLResponse)
async def index():
    """Serve the dashboard HTML page."""
    template_path = Path(__file__).parent / "templates" / "index.html"
    if template_path.exists():
        return HTMLResponse(content=template_path.read_text(encoding="utf-8"))
    return HTMLResponse(content="<h1>Dashboard template not found</h1>", status_code=404)


@app.get("/api/status")
async def get_status():
    """Return current run status from status.json."""
    if not RUN_DIR:
        return JSONResponse({"error": "No run directory configured"}, status_code=503)

    status_file = Path(RUN_DIR) / "status.json"
    if not status_file.exists():
        return JSONResponse({"status": "not_started", "run_dir": RUN_DIR})

    try:
        data = json.loads(status_file.read_text(encoding="utf-8"))
        return JSONResponse(data)
    except (json.JSONDecodeError, OSError) as e:
        return JSONResponse({"error": str(e)}, status_code=500)


@app.get("/api/logs")
async def get_logs(lines: int = 100):
    """Return recent event log entries."""
    if not RUN_DIR:
        return JSONResponse({"error": "No run directory configured"}, status_code=503)

    log_file = Path(RUN_DIR) / "events.log"
    if not log_file.exists():
        return JSONResponse({"logs": [], "total": 0})

    try:
        all_lines = log_file.read_text(encoding="utf-8", errors="replace").strip().split("\n")
        recent = all_lines[-lines:] if len(all_lines) > lines else all_lines
        return JSONResponse({"logs": recent, "total": len(all_lines)})
    except OSError as e:
        return JSONResponse({"error": str(e)}, status_code=500)


@app.get("/api/iterations")
async def get_iterations():
    """List all iteration summary files."""
    if not RUN_DIR:
        return JSONResponse({"error": "No run directory configured"}, status_code=503)

    run_path = Path(RUN_DIR)
    iterations = []
    for f in sorted(run_path.glob("iter_*.md")):
        iterations.append({
            "name": f.name,
            "size": f.stat().st_size,
            "modified": f.stat().st_mtime,
        })
    return JSONResponse({"iterations": iterations})


@app.get("/api/iteration/{name}")
async def get_iteration(name: str):
    """Return content of a specific iteration file."""
    if not RUN_DIR:
        return JSONResponse({"error": "No run directory configured"}, status_code=503)

    # Sanitize name
    if "/" in name or ".." in name:
        return JSONResponse({"error": "Invalid name"}, status_code=400)

    filepath = Path(RUN_DIR) / name
    if not filepath.exists():
        return JSONResponse({"error": "Not found"}, status_code=404)

    content = filepath.read_text(encoding="utf-8", errors="replace")
    return JSONResponse({"name": name, "content": content})


@app.post("/api/feedback")
async def post_feedback(request: Request):
    """Submit user feedback to be injected into the next iteration."""
    if not RUN_DIR:
        return JSONResponse({"error": "No run directory configured"}, status_code=503)

    try:
        body = await request.json()
        message = body.get("message", "").strip()
        if not message:
            return JSONResponse({"error": "Empty feedback"}, status_code=400)

        feedback_file = Path(RUN_DIR) / ".web_feedback.txt"
        with open(feedback_file, "a", encoding="utf-8") as f:
            f.write(f"\n[Web Dashboard {time.strftime('%H:%M:%S')}] {message}\n")

        # Also write to feedback queue
        queue_file = Path(RUN_DIR) / ".feedback_queue.txt"
        with open(queue_file, "a", encoding="utf-8") as f:
            f.write(f"\n[Web Dashboard {time.strftime('%H:%M:%S')}] {message}\n")

        return JSONResponse({"status": "ok", "message": "Feedback submitted"})
    except Exception as e:
        return JSONResponse({"error": str(e)}, status_code=500)


@app.websocket("/ws/logs")
async def websocket_logs(websocket: WebSocket):
    """Stream event log updates in real-time."""
    await websocket.accept()
    ws_connections.append(websocket)

    if not RUN_DIR:
        await websocket.send_json({"error": "No run directory"})
        await websocket.close()
        return

    log_file = Path(RUN_DIR) / "events.log"
    last_size = log_file.stat().st_size if log_file.exists() else 0

    try:
        while True:
            await asyncio.sleep(1)
            if not log_file.exists():
                continue

            current_size = log_file.stat().st_size
            if current_size > last_size:
                with open(log_file, "r", encoding="utf-8", errors="replace") as f:
                    f.seek(last_size)
                    new_content = f.read()
                last_size = current_size

                for line in new_content.strip().split("\n"):
                    if line.strip():
                        await websocket.send_json({"type": "log", "data": line})

            # Also send status updates
            status_file = Path(RUN_DIR) / "status.json"
            if status_file.exists():
                try:
                    status = json.loads(status_file.read_text(encoding="utf-8"))
                    await websocket.send_json({"type": "status", "data": status})
                except (json.JSONDecodeError, OSError):
                    pass

    except WebSocketDisconnect:
        ws_connections.remove(websocket)


def main():
    """Entry point for standalone dashboard server."""
    import argparse
    global RUN_DIR, DASHBOARD_PORT
    parser = argparse.ArgumentParser(description="code-loop Dashboard Server")
    parser.add_argument("--run-dir", help="Run directory to monitor")
    parser.add_argument("--port", type=int, default=DASHBOARD_PORT, help="Server port")
    parser.add_argument("--host", default="0.0.0.0", help="Bind host")
    args = parser.parse_args()

    if args.run_dir:
        RUN_DIR = args.run_dir
    DASHBOARD_PORT = args.port

    if not RUN_DIR:
        print("Error: Specify --run-dir or set CL_RUN_DIR environment variable")
        sys.exit(1)

    print(f"Dashboard: http://localhost:{args.port}")
    print(f"Monitoring: {RUN_DIR}")

    uvicorn.run(app, host=args.host, port=args.port, log_level="warning")


if __name__ == "__main__":
    main()

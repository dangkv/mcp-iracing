# server.py
import os
from typing import Any, Dict, List, Optional

from dotenv import load_dotenv
from mcp.server.fastmcp import FastMCP

# lazy import so that inspector can still load tools even if the package/env is missing
load_dotenv()

mcp = FastMCP("iracing-coach")

_ir_client = None  # will be created on first tool call, not at import time


def get_ir():
    """
    Create (or return) a single shared iRacingGarage client.

    We do this lazily so that `mcp dev server.py` can still show the tool list
    even when IRACING_EMAIL / IRACING_PASSWORD are not set.
    """
    global _ir_client
    if _ir_client is not None:
        return _ir_client

    email = os.getenv("IRACING_EMAIL")
    password = os.getenv("IRACING_PASSWORD")
    if not email or not password:
        # inspector will still show tools, but calls will return a friendly error
        raise RuntimeError("IRACING_EMAIL / IRACING_PASSWORD not set in env/.env")

    from iracing_garage import iRacingGarage  # local import to keep startup safe

    _ir_client = iRacingGarage(email, password)
    return _ir_client


@mcp.tool()
def driver_summary(cust_id: int) -> Dict[str, Any]:
    ir = get_ir()
    return ir.stats.member_summary(cust_id)

@mcp.tool()
def member_recent_races(cust_id: int) -> Dict[str, Any]:
    ir = get_ir()
    return ir.stats.member_recent_races(cust_id)

@mcp.tool()
def get_race_results(subsession_id: int) -> Dict[str, Any]:
    ir = get_ir()
    return ir.results.get(subsession_id)



# New tool: get all recent race results for a member
@mcp.tool()
def member_all_recent_race_results(cust_id: int, limit: int = 3) -> List[Dict[str, Any]]:
    """
    Get up to 'limit' recent race results for a member as a JSON list.
    """
    ir = get_ir()
    recent_races = ir.stats.member_recent_races(cust_id)
    subsession_ids = [race.get("subsession_id") for race in recent_races.get("races", []) if race.get("subsession_id")]
    subsession_ids = subsession_ids[:limit]
    results = []
    for subsession_id in subsession_ids:
        try:
            result = ir.results.get(subsession_id)
            results.append(result)
        except Exception as e:
            results.append({"subsession_id": subsession_id, "error": str(e)})
    return results

if __name__ == "__main__":
    # mcp.run(transport="http", host="127.0.0.1", port=8000)
    mcp.run()

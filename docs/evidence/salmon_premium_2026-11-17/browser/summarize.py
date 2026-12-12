"""Summarize launch trials without interpreting their visual candidates as proof."""
from pathlib import Path
import argparse
import json
import statistics

parser = argparse.ArgumentParser()
parser.add_argument("folder", type=Path)
parser.add_argument("--commit")
args = parser.parse_args()


def durations(data):
    events = data["events"]
    browser = data["browser"]
    result = {key: data[key] for key in ("device", "phase", "pair", "profile")}
    for key in ("driverError", "traceError"):
        if key in data:
            result[key] = data[key]
    result["traceFinished"] = data.get("traceFinished", False)
    result["chrome"] = data["chrome"]
    result["browserCacheMode"] = data.get("browserCacheMode")
    result["renderer"] = browser.get("renderer")
    result["bootToTitleMs"] = difference(events, "goto", "title")
    boot = next((item["epoch"] for item in data["console"] if "[Cobie] Boot complete" in item["text"]), None)
    if boot is not None and "title" in events:
        result["bootConsoleToTitleMs"] = round(events["title"]["epoch"] - boot, 2)
    result["titleToSelectorMs"] = difference(events, "title", "selector")
    result["selectorToStartEnabledMs"] = difference(events, "selector", "startEnabled")
    result["startEnabledToClickCommandMs"] = difference(events, "startEnabled", "start")
    result["startCommandToFieldCandidateMs"] = difference(events, "start", "field")
    result["startCommandToResponseCandidateMs"] = difference(events, "start", "responseCandidate")
    result["fieldToResponseCandidateMs"] = difference(events, "field", "responseCandidate")
    result["inputCommandToResponseCandidateMs"] = difference(events, "inputCommand", "responseCandidate")
    result["titleToResponseCandidateMs"] = difference(events, "title", "responseCandidate")
    start = trusted_start(data)
    field_input = trusted_field_input(data)
    if start:
        result["trustedStart"] = start
        result["startTrustedToFieldCandidateMs"] = round(events["field"]["epoch"] - start["epoch"], 2) if "field" in events else None
        result["startTrustedToResponseCandidateMs"] = round(events["responseCandidate"]["epoch"] - start["epoch"], 2) if "responseCandidate" in events else None
    if field_input:
        result["trustedFieldInput"] = field_input
        result["inputTrustedToResponseCandidateMs"] = round(events["responseCandidate"]["epoch"] - field_input["epoch"], 2) if "responseCandidate" in events else None
    result["errors"] = [event for event in data["console"] if event["type"] in ("error","pageerror","requestfailed")]
    result["network"] = [
        {"name": resource["name"].split("/")[-1], "transferred": resource["transferSize"],
         "encoded": resource["encodedBodySize"], "durationMs": round(resource["duration"], 2)}
        for resource in browser.get("resources", [])
        if resource["name"].endswith((".pck", ".wasm", ".js"))
    ]
    extras = {extra["requestId"]: extra for extra in data.get("networkExtras", [])}
    request_headers = {request["requestId"]: request["headers"] for request in data.get("requestHeaders", [])}
    cache_hits = set(data.get("servedFromCache", []))
    result["responseReceipts"] = [
        {
            "name": item["response"]["url"].split("/")[-1],
            "chromeStatus": item["response"]["status"],
            "requestCacheHeaders": request_headers.get(item["requestId"], {}),
            "wireStatus": extras.get(item["requestId"], {}).get("statusCode"),
            "fromDiskCache": item["response"].get("fromDiskCache", False),
            "servedFromCache": item["requestId"] in cache_hits,
            "responseLengthHeader": next((value for header,value in item["response"]["headers"].items() if header.lower()=="content-length"),None),
            "lastModified": next((value for header,value in item["response"]["headers"].items() if header.lower()=="last-modified"),None),
        }
        for item in data["responses"] if item["response"]["url"].endswith((".pck",".wasm",".js"))
    ]
    result["longTasksMs"] = {}
    result["rafGapsMs"] = {}
    result["compositorGapsMs"] = {}
    time_origin = browser.get("timeOrigin")
    if time_origin is None:
        return result
    for left,right in [("goto","title"),("title","startEnabled"),("title","responseCandidate"),("start","field"),("start","responseCandidate"),("field","responseCandidate"),("field","observationEnd")]:
        if left not in events or right not in events:
            continue
        label = left+"To"+right[0].upper()+right[1:]
        low, high = [events[key]["epoch"] - time_origin for key in (left,right)]
        result["longTasksMs"][label] = points(
            [
                task["duration"]
                for task in browser["longTasks"]
                if task["startTime"] < high and task["startTime"] + task["duration"] > low
            ]
        )
        raf = browser["raf"]
        result["rafGapsMs"][label] = points(
            [current - previous for previous,current in zip(raf, raf[1:]) if low < current and previous < high]
        )
        captured = [entry["epoch"] - time_origin for entry in data["frames"]]
        result["compositorGapsMs"][label] = points(
            [current - previous for previous,current in zip(captured, captured[1:]) if low < current and previous < high]
        )
    return result


def trusted_start(data):
    if "start" not in data["events"]:
        return None
    theoretical = data["events"]["start"]["epoch"]
    x,y = (950,654) if data["device"] == "tablet" else (1188,697)
    return next((event for event in data["browser"].get("inputs", [])
                 if event.get("trusted") and event["type"] == "pointerup"
                 and abs(event.get("x", -1)-x) < 2 and abs(event.get("y", -1)-y) < 2
                 and abs(event["epoch"] - theoretical) < 250), None)


def trusted_field_input(data):
    if "inputCommand" not in data["events"]:
        return None
    kind = ("touchmove" if data["device"] == "tablet" else "keydown") if data["profile"] == "move" else "pointerdown"
    theoretical = data["events"]["inputCommand"]["epoch"]
    return next((event for event in data["browser"].get("inputs", [])
                 if event.get("trusted") and event["type"] == kind
                 and theoretical - 2 < event["epoch"] < theoretical + 500), None)


def difference(events, left, right):
    return round(events[right]["epoch"] - events[left]["epoch"], 2) if left in events and right in events else None


def points(numbers):
    if not numbers:
        return {"count": 0, "max": None, "over250": 0, "over100": 0}
    return {
        "count": len(numbers), "min": round(min(numbers), 2), "max": round(max(numbers), 2), "median": round(statistics.median(numbers), 2),
        "over250": sum(number > 250 for number in numbers), "over100": sum(number > 100 for number in numbers),
    }


samples = [
    durations(json.loads(file.read_text()))
    for file in sorted(args.folder.glob("*/trial.json"))
]
groups = {}
for sample in samples:
    groups.setdefault(f'{sample["device"]}-{sample["phase"]}-{sample["profile"]}', []).append(sample)

result = {
    "commit": args.commit,
    "method": "See launch.cjs and trial evidence. Candidate frames require visual verification. Intersecting frame gaps include at most one interval crossing each bracket boundary.",
    "trials": samples,
    "groups": {
        key: {
            "n": len(trials),
            **{
                metric: points([trial[metric] for trial in trials if trial.get(metric) is not None])
                for metric in ("bootToTitleMs", "titleToSelectorMs", "selectorToStartEnabledMs", "startCommandToFieldCandidateMs",
                               "inputCommandToResponseCandidateMs", "titleToResponseCandidateMs", "startCommandToResponseCandidateMs",
                               "startTrustedToFieldCandidateMs", "startTrustedToResponseCandidateMs", "inputTrustedToResponseCandidateMs")
            },
            **{
                family: {
                    interval: points([trial[family][interval]["max"] for trial in trials
                                      if trial.get(family, {}).get(interval, {}).get("max") is not None])
                    for interval in ("titleToStartEnabled", "titleToResponseCandidate", "startToField", "startToResponseCandidate", "fieldToResponseCandidate", "fieldToObservationEnd")
                } for family in ("longTasksMs", "rafGapsMs", "compositorGapsMs")
            }
        } for key,trials in groups.items()
    }
}
(args.folder / "metrics.json").write_text(json.dumps(result, indent=2) + "\n")

class_name BuildInfo
extends RefCounted

const VERSION := "0.12.0-alpha.1"
const REVISION := "d632ee28f6db"
const BUILD_ID := "2026-12-12-bluehour"

static func label() -> String:
	return "v%s • %s • %s" % [VERSION, REVISION, BUILD_ID]

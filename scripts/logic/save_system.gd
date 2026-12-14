## Persistent records via ConfigFile. Pure static functions, unit-testable
## with a temporary path.
class_name SaveSystem
extends RefCounted

const SAVE_PATH := "user://aerostorm.cfg"
const _SECTION := "records"

static func default_stats() -> Dictionary:
	return {"best_score": 0, "best_chain": 0, "best_stage": 0, "runs": 0}

static func load_stats(path: String = SAVE_PATH) -> Dictionary:
	var stats := default_stats()
	if not FileAccess.file_exists(path):
		return stats
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return stats
	for key: String in stats:
		stats[key] = int(cfg.get_value(_SECTION, key, stats[key]))
	return stats

static func save_stats(stats: Dictionary, path: String = SAVE_PATH) -> void:
	var cfg := ConfigFile.new()
	for key: String in stats:
		cfg.set_value(_SECTION, key, stats[key])
	cfg.save(path)

## Merges one finished run into the records and saves. Returns the new stats.
static func record_run(score: int, chain: int, stage: int, path: String = SAVE_PATH) -> Dictionary:
	var stats := load_stats(path)
	stats["best_score"] = maxi(int(stats["best_score"]), score)
	stats["best_chain"] = maxi(int(stats["best_chain"]), chain)
	stats["best_stage"] = maxi(int(stats["best_stage"]), stage)
	stats["runs"] = int(stats["runs"]) + 1
	save_stats(stats, path)
	return stats
class_name OfflineClock
extends RefCounted

const MAX_OFFLINE_SECONDS: int = 24 * 60 * 60
const BATCH_SECONDS: int = 2400
const FRAME_BUDGET_USEC: int = 50000


static func elapsed_seconds(checkpoint_utc: int, resume_utc: int) -> int:
	if checkpoint_utc <= 0 or resume_utc <= checkpoint_utc:
		return 0
	return mini(resume_utc - checkpoint_utc, MAX_OFFLINE_SECONDS)


# advance_one_second mutates a private save snapshot. Session commits that
# snapshot and the returned checkpoint together after this coroutine completes.
static func replay(
	tree: SceneTree,
	checkpoint_utc: int,
	resume_utc: int,
	advance_one_second: Callable,
	report_progress: Callable = Callable(),
	try_skip: Callable = Callable(),
	sample_interval: int = 0
) -> Dictionary:
	assert(advance_one_second.is_valid())
	var elapsed: int = elapsed_seconds(checkpoint_utc, resume_utc)
	var advanced: int = 0
	var next_sample := 0
	while advanced < elapsed:
		var batch_end: int = mini(advanced + BATCH_SECONDS, elapsed)
		var deadline := Time.get_ticks_usec() + FRAME_BUDGET_USEC
		while advanced < batch_end:
			if try_skip.is_valid() and sample_interval > 0 and advanced == next_sample:
				advanced += int(try_skip.call(elapsed - advanced))
				next_sample = advanced + sample_interval
				if advanced >= batch_end:
					break
			advance_one_second.call()
			advanced += 1
			if advanced % 8 == 0 and Time.get_ticks_usec() >= deadline:
				break
		if report_progress.is_valid():
			report_progress.call(advanced, elapsed)
		if advanced < elapsed:
			await tree.process_frame

	return {
		"simulated_seconds": advanced,
		"checkpoint_utc": maxi(checkpoint_utc, resume_utc),
	}

extends RefCounted
class_name SofteningSystem
## Escalating ladder (intimidate -> kidnap) against a resisting/paying
## business. Severity trades speed/certainty of breaking resistance against
## a real chance of destroying the business outright.

static func apply_action(business: Business, action, acting_gang: GangData, current_turn: int, rng: RandomNumberGenerator) -> Dictionary:
	if business.status == Business.Status.FRONT:
		return {"outcome": "invalid", "reason": "use attempt_siege for fronts"}
	if business.status == Business.Status.DESTROYED:
		return {"outcome": "invalid", "reason": "already destroyed"}

	var def := ActionDefs.get_def(action)

	HeatSystem.add_heat(acting_gang, def["heat"], business)
	acting_gang.reputation = minf(1.0, acting_gang.reputation + def["heat"] * 0.003)

	var destroy_roll := rng.randf()
	if destroy_roll <= def["destroy_chance"]:
		business.status = Business.Status.DESTROYED
		business.destroyed_on_turn = current_turn
		business.respawn_delay_turns = def["respawn_delay"]
		business.owner_gang_id = ""
		business.resisting_against_gang_id = ""
		business.backed_by_gang_id = ""
		return {"outcome": "destroyed", "respawn_in": def["respawn_delay"]}

	business.resistance = max(0.0, business.resistance - def["resistance_reduction"])
	business.status = Business.Status.RESISTING
	business.resisting_against_gang_id = acting_gang.gang_id

	if business.resistance <= 0.0:
		ActionSystem.give_in_if_broken(business)   ## broken holdouts start paying, no new extort needed
		return {"outcome": "broken, now paying", "resistance_left": 0.0}
	return {"outcome": "softened", "resistance_left": business.resistance}

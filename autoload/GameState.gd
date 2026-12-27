extends Node
## Global game state singleton.

var current_turn: int = 0
var player_gang_id: String = "player"

var grid: CityGrid
var population: Population      ## every citizen: names, families, homes, jobs
var world_seed: int = 0         ## same seed, same city and same people
var events: EventSystem       ## people who come to you with a choice
var gangs: Dictionary = {}   ## gang_id -> GangData
var rng := RandomNumberGenerator.new()

const GRID_WIDTH := 10
const GRID_HEIGHT := 10
const AI_GANG_COUNT := 3


## seed 0 picks a random world; any other seed rebuilds the same one.
func reset_new_game(new_seed: int = 0) -> void:
	current_turn = 0
	gangs.clear()
	if new_seed == 0:
		rng.randomize()
		new_seed = rng.randi()
	world_seed = new_seed
	rng.seed = new_seed

	grid = CityGrid.new(GRID_WIDTH, GRID_HEIGHT)
	grid.generate(rng)

	var player := GangData.new()
	player.gang_id = player_gang_id
	player.display_name = "Your Outfit"
	player.is_player = true
	player.boss_name = "Francie Hulahan"     ## the player
	gangs[player.gang_id] = player

	var ai_names := ["The Moretti Crew", "North Side Boys", "The Kowalski Outfit"]
	for i in range(AI_GANG_COUNT):
		var ai := GangData.new()
		ai.gang_id = "ai_%d" % i
		ai.display_name = ai_names[i] if i < ai_names.size() else "Gang %d" % i
		ai.boss_name = EventDefs.BOSSES[ai.gang_id][0] if EventDefs.BOSSES.has(ai.gang_id) else ai.display_name + " Boss"
		gangs[ai.gang_id] = ai

	var all_gang_ids: Array = [player_gang_id]
	for i in range(AI_GANG_COUNT):
		all_gang_ids.append("ai_%d" % i)

	var positions := grid.get_starting_positions(all_gang_ids.size())
	for i in range(all_gang_ids.size()):
		grid.place_starting_office(positions[i][0], positions[i][1], all_gang_ids[i])

	if population != null:
		population.police = null      ## they hold each other: let the last city go
	population = Population.new()
	population.generate(grid, hash(world_seed))
	BusinessNames.assign(grid, population, gangs)

	events = EventSystem.new(world_seed)

	## The outfit starts as one crew: a captain and a single gangster.
	CrewSystem.start_player_crew(player, rng)


func get_gang(gang_id: String) -> GangData:
	return gangs.get(gang_id)


func get_player() -> GangData:
	return gangs.get(player_gang_id)

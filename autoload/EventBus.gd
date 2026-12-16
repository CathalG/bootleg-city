extends Node
## Global signal bus so UI/systems can communicate without direct refs.

signal business_claimed(business: Business, block: Block, gang_id: String)
signal business_resisted(business: Business, block: Block)
signal business_destroyed(business: Business, block: Block)
signal front_fell(business: Business, block: Block, defeated_gang_id: String)
signal heat_event(gang_id: String, log: Dictionary)
signal turn_log(message: String)

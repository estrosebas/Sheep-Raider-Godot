extends "res://scripts/items/game_item.gd"
class_name SheepCostumeItem

func _init() -> void:
	class_id = 80

func equip_to(actor: Node3D) -> void:
	if actor is RalphController and not actor.item_actions.busy and actor.item_costume!="sheep":
		var stages: Array = []
		append_equip_stages(stages,actor)
		if actor.item_actions.begin(stages,func(): finish_equip(actor)): return
	finish_equip(actor)

func finish_equip(actor: Node3D):
	holder = actor
	available = false
	hide()
	actor.set_item_costume("sheep", self)

func append_equip_stages(stages: Array,actor: RalphController):
	hide()
	preload("res://scripts/effects/original_costume_change.gd").append_stages(stages,actor,func(): finish_equip(actor))

func append_store_stages(stages: Array,actor: RalphController):
	preload("res://scripts/effects/original_costume_change.gd").append_stages(stages,actor,store)

func use_item(actor: Node3D) -> Dictionary:
	if actor.costume_visual:
		actor.costume_visual.perform_action()
	play_item_sound("res://assets/items/audio/sheep_bleat.wav")
	var nearest: Node3D
	var best = minf(ItemRules.SHEEP_CALL_RADIUS,6.0) # Native vision helper caps800 to600u.
	for sheep in get_tree().get_nodes_in_group("sheep_targets"):
		if sheep is Node3D and sheep.has_method("on_sheep_call"):
			if sheep.get_world_3d()!=actor.get_world_3d() or not sheep.is_visible_in_tree(): continue
			if sheep is OriginalSheep and (sheep.dead or sheep.sleepy or sheep.carried_by or is_instance_valid(sheep.sam_recovery_owner) or (sheep.flock and sheep.flock.restricted(sheep))): continue
			var delta = sheep.global_position - actor.global_position
			var distance = Vector2(delta.x,delta.z).length()
			if absf(delta.y)<=1.5 and distance<best:
				nearest = sheep; best = distance
	for sheep in get_tree().get_nodes_in_group("sheep_targets"):
		if sheep!=nearest and sheep is SheepItemReceiver and sheep.call_actor==actor: sheep.clear_sheep_call()
	if nearest: nearest.on_sheep_call(actor)
	activated.emit(actor)
	return {"success": true, "consumed": false}

func deactivate() -> void:
	if is_instance_valid(holder) and holder.costume_item == self:
		holder.set_item_costume("", null)
	super.deactivate()

/datum/component/horse_jumpable
	/// Minimum strength required to pass this obstacle.
	var/min_strength_stat = 20
	/// Visually how high a horse jumps with the `leap()` proc.
	var/jump_height = 12
	/// The directions the jump can be approached from. Relative to the direction of the atom's facing direction.
	var/relative_dir_flags = NORTH | EAST | SOUTH | WEST
	/// Prevents the "not strong enough" message from being spammed.
	COOLDOWN_DECLARE(refuse_message_cooldown)

/datum/component/horse_jumpable/Initialize(min_strength_stat = 20, jump_height = 12, dir_flags = NORTH | EAST | SOUTH | WEST)
	. = ..()
	src.min_strength_stat = min_strength_stat
	src.jump_height = jump_height
	src.relative_dir_flags = dir_flags

/datum/component/horse_jumpable/RegisterWithParent()
	. = ..()
	if (!isatom(parent))
		return COMPONENT_INCOMPATIBLE

	RegisterSignal(parent, COMSIG_ATOM_TRIED_PASS, PROC_REF(can_allow_through))
	RegisterSignal(parent, COMSIG_ATOM_BUMPED, PROC_REF(on_bumped))
	//RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(on_moved), override = TRUE)

/datum/component/horse_jumpable/UnregisterFromParent()
	. = ..()
	UnregisterSignal(parent, list(
		COMSIG_ATOM_TRIED_PASS,
		COMSIG_ATOM_BUMPED
	))

/datum/component/horse_jumpable/proc/can_allow_through(atom/source, atom/movable/mover, border_dir)
	SIGNAL_HANDLER

	if(isliving(mover))
		var/mob/living/rider = mover
		if(istype(rider.buckled, /mob/living/basic/horse))
			return COMSIG_COMPONENT_PERMIT_PASSAGE
	/*
	var/mob/living/basic/horse/mount = mover
	var/atom/atom_parent = parent
	if(!istype(mount))
		return
	ASSERT(!isnull(atom_parent))
	if(relative_dir_flags & turn(border_dir, dir2angle(atom_parent.dir)))
		return
	if(mount.strength >= min_strength_stat)
		return COMSIG_COMPONENT_PERMIT_PASSAGE
	*/
	return

/datum/component/horse_jumpable/proc/on_entered(atom/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	SIGNAL_HANDLER
	return


/datum/component/horse_jumpable/proc/on_bumped(atom/source, atom/movable/bumped)
	SIGNAL_HANDLER
	var/mob/living/basic/horse/mount = bumped
	if(!istype(mount))
		return
	var/border_dir = get_dir(source.loc, bumped.loc)
	// Why do we have to rotate by an additional 90 degrees?
	log_game("Relative Dir Flags [relative_dir_flags]")
	var/turned = turn(border_dir, dir2angle(source.dir))
	var/result = relative_dir_flags & turned
	if(result == 0)
		return
	if(mount.strength < min_strength_stat)
		return

	// Checks look good, let 'em through
	if(length(mount.buckled_mobs))
		var/mob/living/rider = mount.buckled_mobs[1]
		source.visible_message(span_notice("[rider] jumps [mount] over [parent]!"))
	else
		source.visible_message(span_notice("[mount] leaps over [parent]!"))
	// "But why not use forceMove"? Because the only difference I can tell between the two is that forceMove stops mobs
	// from pulling and being buckled
	mount.currently_z_moving = TRUE
	mount.doMove(source.loc)
	mount.handle_buckled_mob_movement(source.loc, FALSE)
	/*for(var/mob/living/rider in mount.buckled_mobs)
		rider.doMove(source.loc)*/
	//mount.handle_buckled_mob_movement(source.loc, FALSED)
	mount.currently_z_moving = FALSE
	mount.leap(jump_height)

	// Some slip code stolen from `code/game/turfs/open/_open.dm`. Stops horses from landing on the tile.
	var/olddir = mount.dir
	var/turf/target = get_ranged_target_turf(mount, olddir, 1)
	mount.AddComponent(/datum/component/force_move, target, FALSE)

	/*COOLDOWN_START(src, refuse_message_cooldown, 2 SECONDS)
	for(var/mob/living/rider in mount.buckled_mobs)
		to_chat(rider, span_warning("[mount] isn't strong enough to clear [source]!"))
	// In case the horse is sentient
	to_chat(mount, span_warning("You aren't strong enough to clear [source]!"))*/

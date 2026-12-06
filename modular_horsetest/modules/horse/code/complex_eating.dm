/// Roughly lets a non-carbon mob eat things with the edible component the same way a carbon would.
/datum/component/complex_eating
	/// Weakref to the /datum/reagents that ingested reagents get dumped into.
	var/datum/weakref/stomach_ref
	/// Lazylist of types that this mob will eat from someone if interacted with.
	var/list/eats_willingly = null

/datum/component/complex_eating/Initialize(datum/reagents/stomach, list/eats_willingly = null)
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE
	set_stomach(stomach)
	src.eats_willingly = eats_willingly

/datum/component/complex_eating/RegisterWithParent()
	ADD_TRAIT(parent, TRAIT_COMPLEX_EATER, REF(src))
	RegisterSignal(parent, COMSIG_LIVING_UNARMED_ATTACK, PROC_REF(on_unarmed_attack))
	if(LAZYLEN(eats_willingly)) // Only bother connecting if we have anything in the list we care about
		RegisterSignal(parent, COMSIG_ATOM_ITEM_INTERACTION, PROC_REF(try_feed))

/datum/component/complex_eating/UnregisterFromParent()
	REMOVE_TRAIT(parent, TRAIT_COMPLEX_EATER, REF(src))
	UnregisterSignal(parent, COMSIG_LIVING_UNARMED_ATTACK)
	// If this list changes after we attach, the component is going to try to connect to a signal that doesn't exist.
	// But that would never happen, right?
	if(LAZYLEN(eats_willingly))
		UnregisterFromParent(parent, COMSIG_ATOM_ITEM_INTERACTION, PROC_REF(try_feed))

/datum/component/complex_eating/Destroy(force)
	stomach_ref = null
	return ..()

/datum/component/complex_eating/proc/get_stomach()
	var/datum/reagents/stomach = stomach_ref?.resolve()
	if(QDELETED(stomach))
		return null
	return stomach

/// Swaps out the reagent holder ingested reagents get dumped into.
/datum/component/complex_eating/proc/set_stomach(datum/reagents/new_stomach)
	stomach_ref = istype(new_stomach) ? WEAKREF(new_stomach) : null

/// Lets the mob eat food by clicking on it, the same as a carbon using an empty hand on food.
/datum/component/complex_eating/proc/on_unarmed_attack(mob/living/eater, atom/target, proximity, modifiers)
	SIGNAL_HANDLER
	if(!proximity || eater.combat_mode)
		return NONE
	var/datum/component/edible/food = target.GetComponent(/datum/component/edible)
	if(isnull(food))
		return NONE
	food.TryToEat(eater, eater)
	return COMPONENT_CANCEL_ATTACK_CHAIN

/datum/component/complex_eating/proc/try_feed(atom/source, mob/living/user, atom/possible_food)
	SIGNAL_HANDLER
	if(user.combat_mode || !is_type_in_list(possible_food, eats_willingly))
		return NONE
	var/mob/living/living_source = source
	if(IS_UNCONSCIOUS(living_source))
		return NONE
	var/datum/component/edible/food = possible_food.GetComponent(/datum/component/edible)
	if(isnull(food))
		return NONE

	food.TakeBite(living_source, user)
	return ITEM_INTERACT_SUCCESS

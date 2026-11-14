/*
	Requires scrying. Allows you to get an estimate of range on a target from their blood regardless of whether they are immune or not, at risk of significant backlash.
	I handwave this like this being a more aggressive form of psychic scrying that's exceptionally noticeable by the person being tracked and people around the person scrying.
*/

/datum/power/psyker_power/scrying_forced
	name = "Forced Scrying"
	desc = "For a moderate stress cost, allows you to forcibly estimate your distance from a creature regardless of whether they are immune to scrying or not. \
	Watch out for backlash; scrying-immune subjects will stun you!"
	security_record_text = "Subject can psychically estimate people's distances from themselves using blood samples."
	value = 3
	magic_flags = POWER_MAGIC_STANDARD | POWER_MAGIC_MENTAL | POWER_MAGIC_SCRYING
	action_path = /datum/action/cooldown/power/psyker/scrying_forced
	required_powers = list(/datum/power/psyker_power/scrying)
	required_allow_subtypes = FALSE

/datum/action/cooldown/power/psyker/scrying_forced
	name = "Forced Scrying"
	desc = "Using a sample of a creature's blood, you can estimate your distance from them remotely."
	button_icon = 'icons/mob/actions/actions_animal.dmi'
	button_icon_state = "gaze"
	click_to_activate = TRUE
	cooldown_time = 2 SECONDS
	target_range = 1

//most of the blood discerning stuff is lifted from scrying.dm because this power is derivative,,,,,,,,

/datum/action/cooldown/power/psyker/scrying_forced/use_action(mob/living/user, atom/target)
	var/list/dna_samples = get_blood_dna_list_from_target(target)
	if(!length(dna_samples))
		to_chat(user, span_warning("You need blood to focus your scrying."))
		return FALSE

	// If your list of dna samples has multiples then my man you gotta clean your samples. Chooses a random one.
	var/selected_dna = pick(dna_samples)
	var/mob/living/chosen_target = find_scry_target_from_dna(selected_dna)
	if(!chosen_target)
		to_chat(user, span_warning("No mind to link to."))
		return FALSE

	var/turf/here = get_turf(user)
	var/turf/there = get_turf(chosen_target)

	//try to see if we're in a stack-adjacent Z-level. if this returns anything UP or DOWN, we're close!
	var/combined_dir = get_dir_multiz_exclusive(here, there)
	if(combined_dir == NONE && here.z != there.z)
		to_chat(user, span_warning("You can feel that your target is nowhere near at all..."))
		modify_stress(PSYKER_STRESS_MINOR)
	else
		var/dist_str = ""
		var/dir_str_v = ""
		var/dir_str_h = ""
		var/punct = "."

		var/turf/here_z_amended = get_step_multiz(user, combined_dir)
		var/dist_amended = get_dist_euclidean(here_z_amended,there)

		if(dist_amended < 1)
			dist_str = " extremely close"
			punct = "!"
		else if(dist_amended < 2)
			dist_str = " immediately"
			punct = "!"
		else if(dist_amended < 4)
			dist_str = " very close"
			punct = "!"
		else if(dist_amended < 10)
			dist_str = " near"
			punct = "!"
		else if(dist_amended < 32)
			dist_str = " somewhere"
		else if(dist_amended < 64)
			dist_str = " far"
		else
			dist_str = " vaguely"

		if(combined_dir & UP)
			dir_str_v = " above"
		else if(combined_dir & DOWN)
			dir_str_v = " below"

		var/horiz_dir = combined_dir & (NORTH | SOUTH | EAST | WEST)
		switch(horiz_dir)
			if(NORTH)     dir_str_h = " to the north"
			if(SOUTH)     dir_str_h = " to the south"
			if(EAST)      dir_str_h = " to the east"
			if(WEST)      dir_str_h = " to the west"
			if(NORTHEAST) dir_str_h = " to the northeast"
			if(NORTHWEST) dir_str_h = " to the northwest"
			if(SOUTHEAST) dir_str_h = " to the southeast"
			if(SOUTHWEST) dir_str_h = " to the southwest"
			else          dir_str_h = ""

		do_rebound(user, chosen_target)

		user.adjust_temp_blindness(1 SECONDS)
		user.adjust_eye_blur(1 SECONDS)

		to_chat(user, span_warning("You can feel your target is[dist_str][dir_str_v][dir_str_h][punct]"))
		modify_stress(PSYKER_STRESS_MODERATE)


	playsound(user, SFX_PORTAL_CREATED, 50, TRUE, SHORT_RANGE_SOUND_EXTRARANGE)
	return TRUE


/datum/action/cooldown/power/psyker/scrying_forced/proc/do_rebound(mob/living/user, mob/living/target)
	//bounce off of antimagic with negative effects, but only if we're close enough to glean something
	if(!can_affect_scrying(target))
		to_chat(user, span_userdanger("Your scrying backlashes off of your target!"))
		StartCooldownSelf(10 SECONDS)
		playsound(user, 'sound/effects/magic/blind.ogg', 25, TRUE, SILENCED_SOUND_EXTRARANGE)
		modify_stress(PSYKER_STRESS_MAJOR * 1.5)	//be careful

		if(prob(50))	//50% chance to stun off of backlash! you can find them but it's gonna be bad for you
			user.Stun(6 SECONDS)
			var/append_out = ""
			var/append_in = ""
			if (stunbleed(user))
				append_out = " as blood dribbles from [user.p_their()] nose"
				append_in = " as you feel a bad nosebleed start"
			user.visible_message(
				span_warning("[user] lurches for a moment, [user.p_their()] body locking up[append_out]!"),
				span_alert("Something rings loudly in your head, locking you in place[append_in]!"),
			)
			user.adjust_jitter(6 SECONDS)
			user.adjust_static_vision(1 SECONDS)
			user.adjust_temp_blindness(1 SECONDS)
			user.adjust_eye_blur(7 SECONDS)

		if(prob(60))	//60% chance to warn shielded
			to_chat(target, span_warning("A presence menaces at your shielded mind, seeking you out!"))

	else if(prob(30))	//30% chance to warn conventional targets
		to_chat(target, span_warning("A cold wind rushes through your mind; something is looking for you!"))


//hijacked multiz helper
/datum/action/cooldown/power/psyker/scrying_forced/proc/get_dir_multiz_exclusive(turf/us, turf/them)
	us = get_turf(us)
	them = get_turf(them)
	if(!us || !them)
		return NONE
	if(us.z == them.z)
		return get_dir(us, them)
	else
		var/turf/T = GET_TURF_ABOVE(us)
		var/dir = NONE
		if(T && (T.z == them.z))
			dir = UP
		else
			T = GET_TURF_BELOW(us)
			if(T && (T.z == them.z))
				dir = DOWN
			else
				return NONE	//don't find a direction if too far
		return (dir | get_dir(us, them))

//stun nosebleed, derived from nosebleed.dm
/datum/action/cooldown/power/psyker/scrying_forced/proc/stunbleed(mob/living/carbon/human/user)
	var/obj/item/bodypart/head = user.get_bodypart(BODY_ZONE_HEAD)
	if(isnull(head))
		return FALSE
	if(!user.can_bleed())
		return FALSE
	head.adjustBleedStacks(10)
	return TRUE


//procs lifted from scrying.dm
///	 Checks the blood for a dna match.
/datum/action/cooldown/power/psyker/scrying_forced/proc/find_scry_target_from_dna(selected_dna)
	if(!selected_dna)
		return null

	for(var/mob/living/target in GLOB.mob_list)
		if(isobserver(target))
			continue
		var/list/blood_dna = target.get_blood_dna_list()
		if(blood_dna && blood_dna[selected_dna])
			return target
	return null

/datum/action/cooldown/power/psyker/scrying_forced/proc/get_blood_dna_list_from_target(atom/target)
	if(isnull(target))
		return null

	var/list/dna_list = list()

	if(ismob(target))
		return dna_list

	// Gets dna from a blood decal.
	if(istype(target, /obj/effect/decal/cleanable/blood))
		var/list/blood = GET_ATOM_BLOOD_DNA(target)
		for(var/dna in blood)
			dna_list += dna
		return dna_list

	// Gets dna from blood from reagent containers. Note: There's a bug with scraping blood not saving DNA; so if it acts weirds its likely that (as of 20/02/26)
	if(istype(target, /obj/item/reagent_containers))
		for(var/datum/reagent/present_reagent as anything in target.reagents?.reagent_list)
			if(!istype(present_reagent, /datum/reagent/blood))
				continue
			var/blood_dna = present_reagent.data?["blood_DNA"]
			if(isnull(blood_dna))
				continue
			if(islist(blood_dna))
				for(var/dna in blood_dna)
					dna_list += dna
			else
				dna_list += blood_dna

	// Any non-mob atom with forensics blood on it (e.g. clothes, tools)
	var/list/blood = GET_ATOM_BLOOD_DNA(target)
	if(length(blood))
		for(var/dna in blood)
			dna_list += dna

	return dna_list

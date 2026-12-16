/*
	Requires scrying. Allows you to get an estimate of range on a target from their blood regardless of whether they are immune or not, at risk of significant backlash.
	I handwave this like this being a more aggressive form of psychic scrying that's exceptionally noticeable by the person being tracked and people around the person scrying.
*/

/datum/power/psyker_power/scrying_forced
	name = "Dowsing"
	desc = "For a moderate stress cost, allows you to forcibly estimate your distance from a creature regardless of whether they are immune to scrying or not. \
	Watch out for backlash; scrying-immune targets will cause unpredictable ill effects!"
	security_record_text = "Subject can psychically estimate people's distances from themselves using blood samples."
	value = 3
	magic_flags = POWER_MAGIC_STANDARD | POWER_MAGIC_MENTAL | POWER_MAGIC_SCRYING
	action_path = /datum/action/cooldown/power/psyker/scrying_forced
	required_powers = list(/datum/power/psyker_power/scrying)
	required_allow_subtypes = FALSE

/datum/action/cooldown/power/psyker/scrying_forced
	name = "Dowsing"
	desc = "Using a sample of a creature's blood, you can estimate your distance from them remotely."
	button_icon = 'icons/mob/actions/actions_animal.dmi'	//need me a new icon
	button_icon_state = "gaze"
	click_to_activate = TRUE
	target_range = 1

	var/shielded_messages = list(	"Something menaces at the edge of your mind. As soon as you try to focus on it, it is gone.",
								"You hear a quiet melody. It's impossible to describe.",
								"A horrible chill runs down your spine, leaving you tense.",
								"Something smells like metal and sounds like glass. The scent and sound escape you in an instant.",
								"You hear something echo behind you. It is not a sound.",
								"An unseen hand reaches for your shoulder. It never makes contact.",
								"You spot something in the corner of your vision, but there's nothing there.")

	var/unshielded_messages = list(	"A cold wind rushes through your mind.",
								"An eerie chill rushes over you.",
								"You feel like someone is watching you.",
								"You feel like someone is behind you.",
								"A shiver crawls up your spine.",
								"An imperceptible sound graces your mind.",
								"A presence flits about you invisibly.")

	var/max_resonates = 12	//maximum times a rebounded scry should resonate between target and user

//most of the blood discerning stuff is lifted from scrying.dm because this power is derivative,,,,,,,,

/datum/action/cooldown/power/psyker/scrying_forced/use_action(mob/living/user, atom/target)
	var/list/dna_samples = get_blood_dna_list_from_target(target)
	if(!length(dna_samples))
		to_chat(user, span_warning("You need blood to focus your dowsing."))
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
		var/directional_string = create_directional_string(user, combined_dir, there)

		do_rebound(user, chosen_target)

		user.adjust_temp_blindness(1 SECONDS)
		user.adjust_eye_blur(1 SECONDS)

		to_chat(user, span_warning("You can feel your target is[directional_string]"))
		modify_stress(PSYKER_STRESS_MODERATE)


	playsound(user, SFX_PORTAL_CREATED, 15, TRUE, SILENCED_SOUND_EXTRARANGE)
	return TRUE

/datum/action/cooldown/power/psyker/scrying_forced/proc/create_directional_string(mob/living/user, combined_dir, turf/there)
	//outputs a string formatted like "immediately above to the southwest."
	var/dist_str = ""
	var/dir_str_v = ""
	var/dir_str_h = ""

	var/turf/here_z_amended = get_step_multiz(user, combined_dir)
	var/dist_amended = get_dist_euclidean(here_z_amended, there)

	if(dist_amended < 1)
		dist_str = " extremely close"
	else if(dist_amended < 2)
		dist_str = " immediately"
	else if(dist_amended < 4)
		dist_str = " very close"
	else if(dist_amended < 10)
		dist_str = " near"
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

	return "[dist_str][dir_str_v][dir_str_h]."

/datum/action/cooldown/power/psyker/scrying_forced/proc/do_rebound(mob/living/user, mob/living/target)
	//bounce off of antimagic with negative effects, but only if we're close enough to glean something
	var/picked_index = rand(length(shielded_messages))
	if(!can_affect_scrying(target))
		to_chat(user, span_warning("Your scrying backlashes off of your target!"))
		StartCooldown(10 SECONDS)	//big ouchie cooldown
		playsound(user, 'sound/effects/magic/blind.ogg', 25, TRUE, SILENCED_SOUND_EXTRARANGE)
		modify_stress(PSYKER_STRESS_MAJOR * 1.5)	//be careful

		if(prob(50))	//50% chance to stun off of backlash! you can find them but it's gonna be bad for you.
			user.Stun(6 SECONDS)
			user.visible_message(
				span_warning("[user] lurches for a moment, [user.p_their()] body locking up!"),
				span_userdanger("Something rings loudly in your head, locking you in place!"),
			)
			user.adjust_jitter(10 SECONDS)
			user.adjust_static_vision(1 SECONDS)
			user.adjust_temp_blindness(1 SECONDS)
			user.adjust_eye_blur(12 SECONDS)
			if(prob(70))	//if we were stunned, 70% chance to resonate with a callback (BAD FOR YOU)
				addtimer(CALLBACK(src, PROC_REF(_do_rebound), user, target, 0, 0), 8 SECONDS)
		else //if we're not stunned... warn shielded using one of many messages
			to_chat(target, span_warning(shielded_messages[picked_index]))
	else
		StartCooldown(4 SECONDS) //default cooldown (this always procs)
		if(prob(30))	//30% chance to warn conventional targets using one of many messages
			to_chat(target, span_warning(unshielded_messages[picked_index]))

/datum/action/cooldown/power/psyker/scrying_forced/proc/_do_rebound(mob/living/user, mob/living/target, tick_count, headache_proc_count)
	if(QDELETED(user) || QDELETED(target)) //don't do anything if user or target don't exist
		return

	//resonance should stop if user and target are too far away
	var/turf/here = get_turf(user)
	var/turf/there = get_turf(target)
	var/combined_dir = get_dir_multiz_exclusive(here, there)	//we have our direction, just in case it comes into play
	if(combined_dir == NONE && here.z != there.z)
		if(tick_count != 0)	//only fade if it was there at all
			to_chat(user, span_warning("The ringing in your head fades..."))
		return

	//in case it comes into play; it might and probably will here
	//we'll need a directional_string from target to us
	var/directional_string = create_directional_string(user, combined_dir, there)

	if(tick_count == 0)	//play these on tick 0
		//send sound events
		to_chat(user, span_userdanger("Something resonates terribly like a bell in your mind..."))
		to_chat(target, span_userdanger("You feel like you can hear a bell ringing, but as soon as you focus on it, it's gone..."))

	if(tick_count >= max_resonates)	//each resonation has a chance to cause another, but we shouldn't keep doing this for too long
		to_chat(user, span_warning("The ringing in your head starts to fade away."))
		return

	//every time this rebounds, user gains a bit of stress
	modify_stress(PSYKER_STRESS_MINOR)
	//need a large variety of things that can happen

	//it's not all negative! user will (usually) gain hints on where the target is, as if they're still locked on
	if (prob(90))
		//give a bearing to our target again
		to_chat(user, span_warning("You can still feel your target[directional_string]"))
	else
		to_chat(user, span_warning("Your target must still be nearby, but it's hard to focus on where."))

			//25
	if (prob(25 + (headache_proc_count * 20)) && headache_proc_count <= 2)
		//headache time
		modify_stress(PSYKER_STRESS_MODERATE)
		switch(headache_proc_count)
			if(0)
				user.add_mood_event("dowsing_headache", /datum/mood_event/psyker_dowsing_rebound_pain_low)
				to_chat(user, span_userdanger("Your skull feels like it's ringing like a bell."))
				user.emote("sway")
				user.adjust_stutter(8 SECONDS)
				to_chat(target, span_warning("You feel something out of reach, like a memory tickling at the edge of your mind."))
			if(1)
				user.clear_mood_event("dowsing_headache")
				if(HAS_TRAIT(user, TRAIT_ANALGESIA))
					user.add_mood_event("dowsing_headache", /datum/mood_event/psyker_dowsing_rebound_pain_high_numb)
					to_chat(user, span_userdanger("Your ears start to ring, and your focus falters."))
				else
					user.add_mood_event("dowsing_headache", /datum/mood_event/psyker_dowsing_rebound_pain_high)
					to_chat(user, span_userdanger("Your ears start to ring, and your focus falters as your headache gets worse!"))

				if (prob(50) && stunbleed(user))
					playsound(user, 'sound/effects/meatslap.ogg', 50, FALSE, SHORT_RANGE_SOUND_EXTRARANGE)
					user.visible_message(
						span_warning("[user]'s nose suddenly starts to gush blood!"),
						span_alert("Your nose begins to bleed profusely!"),
						span_hear("You hear something splatter, then drip."),
					)

				var/dir_str_h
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
					else          dir_str_h = " close"

				to_chat(target, span_warning("You feel someone reaching at you[dir_str_h]."))

				user.emote("sway")
				user.adjust_jitter(30 SECONDS)
				user.adjust_stutter(20 SECONDS)
			if(2)
				user.clear_mood_event("dowsing_headache")
				if(HAS_TRAIT(user, TRAIT_ANALGESIA))
					user.add_mood_event("dowsing_headache", /datum/mood_event/psyker_dowsing_rebound_pain_cataclysmic_numb)
					to_chat(user, span_userdanger("Your ears continue to ring; it's difficult to focus on anything at all!"))
				else
					user.add_mood_event("dowsing_headache", /datum/mood_event/psyker_dowsing_rebound_pain_cataclysmic)
					to_chat(user, span_userdanger("Your vision becomes blurry and dark as your ears continue to ring, skull resonating with ghastly pain!"))
					user.adjust_temp_blindness(10 SECONDS)

				if (stunbleed(user))
					playsound(user, 'sound/effects/meatslap.ogg', 50, FALSE, SHORT_RANGE_SOUND_EXTRARANGE)
					user.visible_message(
						span_warning("[user]'s nose suddenly starts to gush blood!"),
						span_alert("Your nose begins to bleed profusely!"),
						span_hear("You hear something splatter, then drip."),
					)
				to_chat(target, span_userdanger("[user.p_Theyre()][directional_string]"))

				user.emote("twitch")
				user.adjust_jitter(60 SECONDS)
				user.adjust_stutter(90 SECONDS)
				user.adjust_eye_blur(15 SECONDS)

		headache_proc_count++

	if(prob(90))
		StartCooldown(16 SECONDS)
		addtimer(CALLBACK(src, PROC_REF(_do_rebound), user, target, tick_count + 1, headache_proc_count), 16 SECONDS)
	else
		to_chat(user, span_warning("The ringing in your head starts to fade away."))

/datum/mood_event/psyker_dowsing_rebound_pain_low
	description = "It feels like my skull is buzzing like a struck bell..."
	mood_change = -7
	timeout = 15 SECONDS	//rebound moodlets will be refreshed and fade quickly

/datum/mood_event/psyker_dowsing_rebound_pain_high
	description = "My ears are ringing and my skull feels like it's going to crack apart!"
	mood_change = -12
	timeout = 30 SECONDS	//rebound moodlets will be refreshed and fade quickly
	event_flags = MOOD_EVENT_PAIN
	special_screen_obj = "mood_happiness_bad"

/datum/mood_event/psyker_dowsing_rebound_pain_cataclysmic
	description = "My head hurts so much. My eyes and ears are going to rattle apart - I can't focus! I can't think!"
	mood_change = -25
	timeout = 1 MINUTES		//rebound moodlets will be refreshed and fade fairly quickly
	event_flags = MOOD_EVENT_PAIN
	special_screen_obj = "mood_despair"

/datum/mood_event/psyker_dowsing_rebound_pain_high_numb
	description = "My ears are ringing and there is a strange pressure in my head."
	mood_change = -10
	timeout = 30 SECONDS	//rebound moodlets will be refreshed and fade quickly

/datum/mood_event/psyker_dowsing_rebound_pain_cataclysmic_numb
	description = "My skull is rattling and ringing like a bell. Something's really wrong!"
	mood_change = -16
	timeout = 1 MINUTES		//rebound moodlets will be refreshed and fade fairly quickly
	event_flags = MOOD_EVENT_PAIN
	special_screen_obj = "mood_happiness_bad"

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

//nosebleed proc
/datum/action/cooldown/power/psyker/scrying_forced/proc/stunbleed(mob/living/carbon/human/user)
	var/obj/item/bodypart/head = user.get_bodypart(BODY_ZONE_HEAD)
	if(isnull(head))		//no head? no nose
		return FALSE
	if(!user.can_bleed())	//can't bleed? no nosebleed
		return FALSE
	if(user.is_bleeding())	//don't overstack this
		return FALSE
	head.adjustBleedStacks(15)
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

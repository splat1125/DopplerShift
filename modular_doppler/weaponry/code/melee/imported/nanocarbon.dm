//imported as in "not particularly cultural, but not easy to make locally either"
//i'd bet pretty much everywhere with a focus on weaponry could make these, provided they know the patterns
//its just a pretty big investment of infrastructure into something so. almost frivolous!

/obj/item/knife/nanocarbon_dagger
	name = "nanocarbon dagger"
	desc = "A lightweight, extremely sharp blade made from a monolithic piece of fused and sintered nanocarbon alloy.\
	Its handle is wrapped in a soft polymer string, and it's finely balanced for throwing. There's not a single piece\
	of metal in this entire thing, and yet it feels solid as any dagger could. It's immaculate.\n\
	The facilities to make blades like this are astonishingly difficult to scrounge together, \
	requiring extensive heat, pressure, care, and an entrepreneurial spirit that is somehow not \
	quenched by the use of those very same facilities for ship repairs."

	icon = 'modular_doppler/weaponry/icons/obj/nanocarbon_blades.dmi'
	icon_state = "dagger"
	lefthand_file = 'icons/mob/inhands/equipment/kitchen_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/equipment/kitchen_righthand.dmi'
	inhand_icon_state = "knife"
	worn_icon_state = "knife"
	icon_angle = -180

	w_class = WEIGHT_CLASS_SMALL

	//this thing will fuck you up
	force = 23
	throwforce = 33
	wound_bonus = 12
	exposed_wound_bonus = 25
	armour_penetration = 15
	block_chance = 4 		//it's not very good at blocking but you can certainly try to parry with it
	demolition_mod = 0.50	//don't use it like a sledge man

	embed_type = /datum/embedding/nanocarbon_dagger

	hitsound = 'sound/items/weapons/bladeslice.ogg'
	throw_speed = 3
	throw_range = 9

	custom_materials = list(/datum/material/nanocarbon = SHEET_MATERIAL_AMOUNT * 4)
	attack_verb_continuous = list("cuts", "lacerates", "chops", "slashes", "rips", "tears")
	attack_verb_simple = list("cut", "lacerate", "chop", "slash", "rip", "tear")

/datum/embedding/nanocarbon_dagger
	pain_mult = 1	//it's too light to do much damage jostling. you are genuinely probably better off leaving it in because of how perfect the blade is
	impact_pain_mult = 4	//enough to make three daggers deal over 100 damage
	remove_pain_mult = 8	//even the slightest mis-pull will ruin you
	rip_time = 1 SECONDS //rips out easily
	embed_chance = 70 //embed city
	fall_chance = 3
	ignore_throwspeed_threshold = TRUE

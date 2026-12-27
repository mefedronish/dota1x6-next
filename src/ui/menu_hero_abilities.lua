local HERO_ABILITIES = {
	queenofpain = {
		items = {
			{ "q", "panorama/images/spellicons/queenofpain_shadow_strike_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/queenofpain_blink_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/queenofpain_scream_of_pain_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/queenofpain_sonic_wave_png.vtex_c", true },
		},
		map = {
			custom_queenofpain_shadow_strike = "q",
			custom_queenofpain_blink = "w",
			custom_queenofpain_scream_of_pain = "e",
			custom_queenofpain_sonic_wave = "r",
		},
		legendaries = {
			{ ab = "custom_queenofpain_scepter", key = "x6_qop_scepter", field = "use_scepter", def = true },
			{ ab = "custom_queenofpain_blood_pact", key = "x6_qop_blood_pact", field = "use_blood_pact", def = true },
		},
	},
	arc_warden = {
		items = {
			{ "q", "panorama/images/spellicons/arc_warden_flux_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/arc_warden_magnetic_field_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/arc_warden_spark_wraith_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/arc_warden_tempest_double_png.vtex_c", true },
		},
		map = {
			arc_warden_flux_custom = "q",
			arc_warden_magnetic_field_custom = "w",
			arc_warden_spark_wraith_custom = "e",
			arc_warden_tempest_double_custom = "r",
		},
		legendaries = {
			{ ab = "arc_warden_magnetic_field_custom_legendary", key = "x6_aw_w_leg", field = "use_w_leg", def = true },
			{ ab = "arc_warden_spark_wraith_custom_legendary", key = "x6_aw_cascade", field = "use_cascade", def = true },
			{ ab = "arc_warden_tempest_double_custom_legendary", key = "x6_aw_r_leg", field = "use_r_leg", def = false, tip = "x6_aw_r_leg_tip" },
		},
	},
	furion = {
		items = {
			{ "q", "panorama/images/spellicons/furion_sprout_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/furion_teleportation_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/furion_force_of_nature_png.vtex_c", true },
			{ "in", "panorama/images/spellicons/furion_spirit_of_the_forest_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/furion_wrath_of_nature_png.vtex_c", true },
		},
		map = {
			furion_sprout_custom = "q",
			furion_teleportation_custom = "w",
			furion_force_of_nature_custom = "e",
			furion_innate_custom = "in",
			furion_blooming_flare_custom = "r",
		},
		legendaries = {
			{ ab = "furion_sprout_custom_legendary", key = "x6_np_q_leg", field = "use_q_leg", def = true },
			{ ab = "furion_wrath_of_nature_custom", key = "x6_np_scepter", field = "use_scepter", def = true },
		},
	},
	razor = {
		items = {
			{ "q", "panorama/images/spellicons/razor_plasma_field_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/razor_static_link_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/razor_eye_of_the_storm_png.vtex_c", true },
		},
		map = {
			razor_plasma_field_custom = "q",
			razor_static_link_custom = "w",
			razor_eye_of_the_storm_custom = "r",
		},
		legendaries = {
			{ ab = "razor_plasma_field_custom_clone", key = "x6_rz_q_clone", field = "use_q_clone", def = true },
			{ ab = "razor_static_link_custom_legendary", key = "x6_rz_w_leg", field = "use_w_leg", def = true },
			{ ab = "razor_unstable_current_custom", key = "x6_rz_e_leg", field = "use_e_leg", def = false, tip = "x6_rz_e_leg_tip" },
			{ ab = "razor_eye_of_the_storm_custom_legendary", key = "x6_rz_r_leg", field = "use_r_leg", def = true },
		},
	},
	tinker = {
		items = {
			{ "q", "panorama/images/spellicons/tinker_laser_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/tinker_march_of_the_machines_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/tinker_defense_matrix_png.vtex_c", true },
			{ "m", "panorama/images/spellicons/tinker_heat_seeking_missile_png.vtex_c", true },
			{ "sh", "panorama/images/spellicons/tinker_warp_grenade_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/tinker_rearm_png.vtex_c", true },
		},
		map = {
			tinker_laser_custom = "q",
			tinker_march_of_the_machines_custom = "w",
			tinker_deploy_turrets_custom = "e",
			tinker_heat_seeking_missile_custom = "m",
			tinker_warp_grenade_custom = "sh",
			tinker_rearm_custom = "r",
		},
	},
	zuus = {
		items = {
			{ "q", "panorama/images/spellicons/zuus_arc_lightning_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/zuus_lightning_bolt_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/zuus_heavenly_jump_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/zuus_thundergods_wrath_png.vtex_c", true },
		},
		map = {
			zuus_arc_lightning_custom = "q",
			zuus_lightning_bolt_custom = "w",
			zuus_heavenly_jump_custom = "e",
			zuus_thundergods_wrath_custom = "r",
		},
		legendaries = {
			{ ab = "zuus_stormkeeper_custom", key = "x6_zu_storm", field = "use_storm", def = true },
			{ ab = "zuus_cloud_custom", key = "x6_zu_cloud", field = "use_cloud", def = true },
			{ ab = "zuus_thundergods_wrath_custom_legendary", key = "x6_zu_r_leg", field = "use_r_leg", def = false },
		},
	},
	lina = {
		items = {
			{ "q", "panorama/images/spellicons/lina_dragon_slave_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/lina_light_strike_array_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/lina_laguna_blade_png.vtex_c", true },
		},
		map = {
			lina_dragon_slave_custom = "q",
			lina_light_strike_array_custom = "w",
			lina_laguna_blade_custom = "r",
		},
		legendaries = {
			{ ab = "lina_light_strike_array_custom_legendary", key = "x6_ln_w_leg", field = "use_w_leg", def = true },
			{ ab = "lina_scepter_custom", key = "x6_ln_scepter", field = "use_scepter", def = true },
		},
	},
	skywrath_mage = {
		items = {
			{ "q", "panorama/images/spellicons/skywrath_mage_arcane_bolt_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/skywrath_mage_concussive_shot_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/skywrath_mage_ancient_seal_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/skywrath_mage_mystic_flare_png.vtex_c", true },
		},
		map = {
			skywrath_mage_arcane_bolt_custom = "q",
			skywrath_mage_concussive_shot_custom = "w",
			skywrath_mage_ancient_seal_custom = "e",
			skywrath_mage_mystic_flare_custom = "r",
		},
		legendaries = {
			{ ab = "skywrath_mage_arcane_bolt_custom_legendary", key = "x6_sky_q_leg", field = "use_q_leg", def = true },
			{ ab = "skywrath_mage_ancient_seal_custom_legendary", key = "x6_sky_e_leg", field = "use_e_leg", def = true },
			{ ab = "skywrath_mage_mystic_flare_custom_legendary", key = "x6_sky_r_leg", field = "use_r_leg", def = true },
			{ ab = "skywrath_mage_scepter_shield_custom", key = "x6_sky_scepter", field = "use_scepter", def = true },
		},
	},
	leshrac = {
		items = {
			{ "q", "panorama/images/spellicons/leshrac_split_earth_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/leshrac_diabolic_edict_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/leshrac_lightning_storm_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/leshrac_pulse_nova_png.vtex_c", true },
		},
		map = {
			leshrac_split_earth_custom = "q",
			leshrac_diabolic_edict_custom = "w",
			leshrac_lightning_storm_custom = "e",
			leshrac_pulse_nova_custom = "r",
		},
		legendaries = {
			{ ab = "leshrac_pulse_nova_custom_legendary", key = "x6_ls_r_leg", field = "use_r_leg", def = true },
			{ ab = "leshrac_nihilism_custom", key = "x6_ls_scepter", field = "use_scepter", def = true },
		},
	},
	monkey_king = {
		items = {
			{ "q", "panorama/images/spellicons/monkey_king_boundless_strike_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/monkey_king_wukongs_command_png.vtex_c", true },
		},
		map = {
			monkey_king_boundless_strike_custom = "q",
			monkey_king_wukongs_command_custom = "r",
		},
		legendaries = {
			{ ab = "monkey_king_primal_spring_custom", key = "x6_mk_spring", field = "use_spring", def = true },
		},
	},
	phantom_assassin = {
		items = {
			{ "q", "panorama/images/spellicons/phantom_assassin_stifling_dagger_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/phantom_assassin_phantom_strike_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/phantom_assassin_blur_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/phantom_assassin_coup_de_grace_png.vtex_c", true },
		},
		map = {
			custom_phantom_assassin_stifling_dagger = "q",
			custom_phantom_assassin_phantom_strike = "w",
			custom_phantom_assassin_blur = "e",
			custom_phantom_assassin_coup_de_grace = "r",
		},
		legendaries = {
			{ ab = "custom_phantom_assassin_stifling_dagger_legendary", key = "x6_pa_q_leg", field = "use_q_leg", def = true },
			{ ab = "custom_phantom_assassin_coup_de_grace_legendary", key = "x6_pa_r_leg", field = "use_r_leg", def = true },
			{ ab = "custom_phantom_assassin_fan_of_knives", key = "x6_pa_shard", field = "use_shard", def = true },
		},
	},
	drow_ranger = {
		items = {
			{ "q", "panorama/images/spellicons/drow_ranger_frost_arrows_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/drow_ranger_wave_of_silence_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/drow_ranger_multishot_png.vtex_c", true },
		},
		map = {
			drow_ranger_frost_arrows_custom = "q",
			drow_ranger_wave_of_silence_custom = "w",
			drow_ranger_multishot_custom = "e",
		},
		legendaries = {
			{ ab = "drow_ranger_glacier_custom", key = "x6_dr_shard", field = "use_shard", def = true },
			{ ab = "drow_ranger_wave_of_silence_custom_blink", key = "x6_dr_w_leg", field = "use_w_leg", def = false },
		},
	},
	slark = {
		items = {
			{ "q", "panorama/images/spellicons/slark_dark_pact_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/slark_pounce_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/slark_shadow_dance_png.vtex_c", true },
		},
		map = {
			slark_dark_pact_custom = "q",
			slark_pounce_custom = "w",
			slark_shadow_dance_custom = "r",
		},
		legendaries = {
			{ ab = "slark_pounce_custom_legendary", key = "x6_sl_w_leg", field = "use_w_leg", def = true },
		},
	},
	bloodseeker = {
		items = {
			{ "q", "panorama/images/spellicons/bloodseeker_bloodrage_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/bloodseeker_blood_bath_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/bloodseeker_rupture_png.vtex_c", true },
		},
		map = {
			bloodseeker_bloodrage_custom = "q",
			bloodseeker_blood_bath_custom = "w",
			bloodseeker_rupture_custom = "r",
			bloodseeker_rupture_custom_recast = "r",
		},
		legendaries = {
			{ ab = "bloodseeker_blood_mist_custom", key = "x6_bs_mist", field = "use_mist", def = true },
			{ ab = "bloodseeker_thirst_custom", key = "x6_bs_e_leg", field = "use_e_leg", def = true },
			{ ab = "bloodseeker_rupture_custom_legendary", key = "x6_bs_r_leg", field = "use_r_leg", def = true },
		},
	},
	pudge = {
		items = {
			{ "q", "panorama/images/spellicons/pudge_meat_hook_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/pudge_rot_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/pudge_flesh_heap_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/pudge_dismember_png.vtex_c", true },
		},
		map = {
			custom_pudge_meat_hook = "q",
			custom_pudge_rot = "w",
			custom_pudge_flesh_heap = "e",
			custom_pudge_dismember = "r",
		},
		legendaries = {
			{ ab = "custom_pudge_rot_legendary", key = "x6_pd_w_leg", field = "use_w_leg", def = true },
			{ ab = "custom_pudge_dismember_legendary", key = "x6_pd_r_leg", field = "use_r_leg", def = true },
		},
	},
	legion_commander = {
		items = {
			{ "q", "panorama/images/spellicons/legion_commander_overwhelming_odds_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/legion_commander_press_the_attack_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/legion_commander_duel_png.vtex_c", true },
		},
		map = {
			custom_legion_commander_overwhelming_odds = "q",
			custom_legion_commander_press_the_attack = "w",
			custom_legion_commander_duel = "r",
		},
		legendaries = {
			{ ab = "custom_legion_commander_duel_scepter", key = "x6_lc_scepter", field = "use_scepter", def = true },
		},
	},
	kunkka = {
		items = {
			{ "q", "panorama/images/spellicons/kunkka_torrent_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/kunkka_tidebringer_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/kunkka_x_marks_the_spot_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/kunkka_ghostship_png.vtex_c", true },
		},
		map = {
			kunkka_torrent_custom = "q",
			kunkka_tidebringer_custom = "w",
			kunkka_x_marks_the_spot_custom = "e",
			kunkka_ghostship_custom = "r",
		},
		legendaries = {
			{ ab = "kunkka_tidal_wave_custom", key = "x6_kk_wave", field = "use_wave", def = true },
			{ ab = "kunkka_cannon_custom", key = "x6_kk_cannon", field = "use_cannon", def = true },
		},
	},
	muerta = {
		items = {
			{ "q", "panorama/images/spellicons/muerta_dead_shot_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/muerta_the_calling_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/muerta_pierce_the_veil_png.vtex_c", true },
		},
		map = {
			muerta_dead_shot_custom = "q",
			muerta_the_calling_custom = "w",
			muerta_pierce_the_veil_custom = "r",
		},
		legendaries = {
			{ ab = "muerta_the_calling_custom_shard", key = "x6_mu_shard", field = "use_shard", def = true },
		},
	},
	hoodwink = {
		items = {
			{ "q", "panorama/images/spellicons/hoodwink_acorn_shot_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/hoodwink_bushwhack_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/hoodwink_scurry_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/hoodwink_sharpshooter_png.vtex_c", true },
		},
		map = {
			hoodwink_acorn_shot_custom = "q",
			hoodwink_bushwhack_custom = "w",
			hoodwink_scurry_custom = "e",
			hoodwink_sharpshooter_custom = "r",
		},
		legendaries = {
			{ ab = "hoodwink_hunters_boomerang_custom", key = "x6_hw_boom", field = "use_boom", def = true },
			{ ab = "hoodwink_decoy_custom", key = "x6_hw_decoy", field = "use_decoy", def = true },
		},
	},
	ember_spirit = {
		items = {
			{ "q", "panorama/images/spellicons/ember_spirit_searing_chains_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/ember_spirit_sleight_of_fist_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/ember_spirit_flame_guard_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/ember_spirit_fire_remnant_png.vtex_c", true },
		},
		map = {
			ember_spirit_searing_chains_custom = "q",
			ember_spirit_sleight_of_fist_custom = "w",
			ember_spirit_flame_guard_custom = "e",
			ember_spirit_fire_remnant_custom = "r",
			ember_spirit_activate_fire_remnant_custom = "r",
		},
		legendaries = {
			{ ab = "ember_spirit_fire_remnant_custom_scepter_ability", key = "x6_em_scepter", field = "use_scepter", def = true },
			{ ab = "ember_spirit_fire_remnant_burst", key = "x6_em_burst", field = "use_burst", def = true },
		},
	},
	puck = {
		items = {
			{ "q", "panorama/images/spellicons/puck_illusory_orb_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/puck_waning_rift_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/puck_dream_coil_png.vtex_c", true },
		},
		map = {
			custom_puck_illusory_orb = "q",
			custom_puck_waning_rift = "w",
			custom_puck_dream_coil = "r",
		},
		legendaries = {
			{ ab = "custom_puck_illusory_barrier", key = "x6_pk_barrier", field = "use_q_leg", def = true },
		},
	},
	nevermore = {
		items = {
			{ "q", "panorama/images/spellicons/nevermore_shadowraze1_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/nevermore_shadowraze2_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/nevermore_shadowraze3_png.vtex_c", true },
			{ "f", "panorama/images/spellicons/nevermore_frenzy_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/nevermore_requiem_png.vtex_c", true },
		},
		map = {
			custom_nevermore_shadowraze_close = "q",
			custom_nevermore_shadowraze_medium = "w",
			custom_nevermore_shadowraze_far = "e",
			nevermore_frenzy_custom = "f",
			custom_nevermore_requiem = "r",
		},
		legendaries = {
			{ ab = "custom_nevermore_dark_lord", key = "x6_sf_dark_lord", field = "use_dark_lord", def = true },
		},
	},
	morphling = {
		items = {
			{ "q", "panorama/images/spellicons/morphling_waveform_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/morphling_adaptive_strike_agi_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/morphling_replicate_png.vtex_c", false },
		},
		map = {
			morphling_waveform_custom = "q",
			morphling_adaptive_strike_custom = "w",
			morphling_replicate_custom = "r",
		},
		legendaries = {
			{ ab = "morphling_attribute_legendary_custom", key = "x6_mp_attr_leg", field = "use_attr_leg", def = true },
		},
	},
	invoker = {
		items = {
			{ "torn", "panorama/images/spellicons/invoker_tornado_png.vtex_c", true },
			{ "emp", "panorama/images/spellicons/invoker_emp_png.vtex_c", true },
			{ "met", "panorama/images/spellicons/invoker_chaos_meteor_png.vtex_c", true },
			{ "sun", "panorama/images/spellicons/invoker_sun_strike_png.vtex_c", true },
			{ "blst", "panorama/images/spellicons/invoker_deafening_blast_png.vtex_c", true },
			{ "snap", "panorama/images/spellicons/invoker_cold_snap_png.vtex_c", true },
			{ "alac", "panorama/images/spellicons/invoker_alacrity_png.vtex_c", true },
			{ "frg", "panorama/images/spellicons/invoker_forge_spirit_png.vtex_c", true },
			{ "wall", "panorama/images/spellicons/invoker_ice_wall_png.vtex_c", true },
		},
		map = {
			invoker_tornado_custom = "torn",
			invoker_emp_custom = "emp",
			invoker_chaos_meteor_custom = "met",
			invoker_sun_strike_custom = "sun",
			invoker_deafening_blast_custom = "blst",
			invoker_cold_snap_custom = "snap",
			invoker_alacrity_custom = "alac",
			invoker_forge_spirit_custom = "frg",
			invoker_ice_wall_custom = "wall",
		},
	},
	antimage = {
		items = {
			{ "w", "panorama/images/spellicons/antimage_blink_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/antimage_counterspell_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/antimage_mana_void_png.vtex_c", true },
		},
		map = {
			antimage_blink_custom = "w",
			antimage_counterspell_custom = "e",
			antimage_mana_void_custom = "r",
		},
		legendaries = {
			{ ab = "antimage_spell_seal_custom", key = "x6_am_seal", field = "use_seal", def = true },
			{ ab = "antimage_mana_overload_custom", key = "x6_am_overload", field = "use_overload", def = true },
		},
	},
	juggernaut = {
		items = {
			{ "q", "panorama/images/spellicons/juggernaut_blade_fury_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/juggernaut_healing_ward_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/juggernaut_omni_slash_png.vtex_c", true },
		},
		map = {
			custom_juggernaut_blade_fury = "q",
			custom_juggernaut_healing_ward = "w",
			custom_juggernaut_omnislash = "r",
		},
		legendaries = {
			{ ab = "custom_juggernaut_whirling_blade_custom", key = "x6_jg_q_leg", field = "use_q_leg", def = true },
			{ ab = "custom_juggernaut_swift_slash", key = "x6_jg_swift", field = "use_swift", def = true },
		},
	},
	primal_beast = {
		items = {
			{ "q", "panorama/images/spellicons/primal_beast_onslaught_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/primal_beast_trample_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/primal_beast_uproar_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/primal_beast_pulverize_png.vtex_c", true },
		},
		map = {
			primal_beast_onslaught_custom = "q",
			primal_beast_trample_custom = "w",
			primal_beast_uproar_custom = "e",
			primal_beast_pulverize_custom = "r",
		},
		legendaries = {
			{ ab = "primal_beast_rock_throw_custom", key = "x6_pb_shard", field = "use_shard", def = true },
		},
	},
	crystal_maiden = {
		items = {
			{ "q", "panorama/images/spellicons/crystal_maiden_crystal_nova_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/crystal_maiden_frostbite_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/crystal_maiden_freezing_field_png.vtex_c", true },
		},
		map = {
			crystal_maiden_crystal_nova_custom = "q",
			crystal_maiden_frostbite_custom = "w",
			crystal_maiden_freezing_field_custom = "r",
		},
		legendaries = {
			{ ab = "crystal_maiden_crystal_nova_custom_legendary", key = "x6_cm_q_leg", field = "use_q_leg", def = true },
			{ ab = "crystal_maiden_freezing_field_legendary", key = "x6_cm_r_leg", field = "use_r_leg", def = true },
		},
	},
	nyx_assassin = {
		items = {
			{ "q", "panorama/images/spellicons/nyx_assassin_impale_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/nyx_assassin_mana_burn_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/nyx_assassin_spiked_carapace_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/nyx_assassin_vendetta_png.vtex_c", true },
		},
		map = {
			nyx_assassin_impale_custom = "q",
			nyx_assassin_jolt_custom = "w",
			nyx_assassin_spiked_carapace_custom = "e",
			nyx_assassin_vendetta_custom = "r",
		},
		legendaries = {
			{ ab = "nyx_assassin_impale_custom_legendary", key = "x6_nx_q_leg", field = "use_q_leg", def = true },
			{ ab = "nyx_assassin_jolt_custom_legendary", key = "x6_nx_w_leg", field = "use_w_leg", def = true },
			{ ab = "nyx_assassin_burrow_custom", key = "x6_nx_burrow", field = "use_burrow", def = false },
		},
	},
	huskar = {
		items = {
			{ "q", "panorama/images/spellicons/huskar_inner_fire_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/huskar_burning_spear_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/huskar_life_break_png.vtex_c", true },
		},
		map = {
			custom_huskar_inner_fire = "q",
			custom_huskar_burning_spear = "w",
			custom_huskar_life_break = "r",
		},
		legendaries = {
			{ ab = "custom_huskar_burning_spear_legendary", key = "x6_hs_w_leg", field = "use_w_leg", def = true },
		},
	},
	marci = {
		items = {
			{ "q", "panorama/images/spellicons/marci_grapple_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/marci_companion_run_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/marci_guardian_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/marci_unleash_png.vtex_c", true },
		},
		map = {
			marci_grapple_custom = "q",
			marci_companion_run_custom = "w",
			marci_guardian_custom = "e",
			marci_unleash_custom = "r",
		},
		legendaries = {
			{ ab = "marci_dispose_hits", key = "x6_mc_q_leg", field = "use_q_leg", def = true },
			{ ab = "marci_summon_custom_wisp", key = "x6_mc_wisp", field = "use_wisp", def = true },
			{ ab = "marci_innate_custom", key = "x6_mc_innate", field = "use_innate", def = true },
		},
	},
	mars = {
		items = {
			{ "q", "panorama/images/spellicons/mars_spear_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/mars_gods_rebuke_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/mars_arena_of_blood_png.vtex_c", true },
		},
		map = {
			mars_spear_custom = "q",
			mars_gods_rebuke_custom = "w",
			mars_arena_of_blood_custom = "r",
		},
		legendaries = {
			{ ab = "mars_avatar_custom", key = "x6_mr_avatar", field = "use_avatar", def = true },
			{ ab = "mars_revenge_custom", key = "x6_mr_revenge", field = "use_revenge", def = true },
			{ ab = "mars_wall_custom", key = "x6_mr_wall", field = "use_wall", def = true },
		},
	},
	void_spirit = {
		items = {
			{ "q", "panorama/images/spellicons/void_spirit_aether_remnant_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/void_spirit_dissimilate_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/void_spirit_resonant_pulse_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/void_spirit_astral_step_png.vtex_c", true },
		},
		map = {
			void_spirit_aether_remnant_custom = "q",
			void_spirit_dissimilate_custom = "w",
			void_spirit_resonant_pulse_custom = "e",
			void_spirit_astral_step_custom = "r",
		},
		legendaries = {
			{ ab = "void_spirit_aether_remnant_custom_legendary", key = "x6_vs_q_leg", field = "use_q_leg", def = true },
			{ ab = "void_spirit_astral_replicant", key = "x6_vs_r_leg", field = "use_r_leg", def = true },
		},
	},
	alchemist = {
		items = {
			{ "q", "panorama/images/spellicons/alchemist_acid_spray_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/alchemist_unstable_concoction_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/alchemist_chemical_rage_png.vtex_c", true },
		},
		map = {
			alchemist_acid_spray_custom = "q",
			alchemist_acid_spray_red_custom = "q",
			alchemist_acid_spray_purple_custom = "q",
			alchemist_unstable_concoction_custom = "w",
			alchemist_chemical_rage_custom = "r",
		},
		legendaries = {
			{ ab = "alchemist_acid_spray_mixing", key = "x6_al_mix", field = "use_mix", def = true },
			{ ab = "alchemist_enrage_potion", key = "x6_al_pot", field = "use_potion", def = true },
		},
	},
	life_stealer = {
		items = {
			{ "q", "panorama/images/spellicons/life_stealer_rage_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/life_stealer_open_wounds_png.vtex_c", true },
		},
		map = {
			life_stealer_rage_custom = "q",
			life_stealer_open_wounds_custom = "w",
		},
		legendaries = {
			{ ab = "life_stealer_unfettered_custom", key = "x6_naix_q_leg", field = "use_q_leg", def = true },
			{ ab = "life_stealer_open_wounds_custom_legendary", key = "x6_naix_w_leg", field = "use_w_leg", def = true },
		},
	},
	skeleton_king = {
		items = {
			{ "q", "panorama/images/spellicons/skeleton_king_hellfire_blast_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/skeleton_king_bone_guard_png.vtex_c", true },
		},
		map = {
			skeleton_king_hellfire_blast_custom = "q",
			skeleton_king_vampiric_aura_custom = "w",
		},
		legendaries = {
			{ ab = "skeleton_king_hellfire_blast_custom_legendary", key = "x6_wk_q_leg", field = "use_q_leg", def = true },
			{ ab = "skeleton_king_reincarnation_custom_legendary", key = "x6_wk_r_leg", field = "use_r_leg", def = true },
		},
	},
	pangolier = {
		items = {
			{ "q", "panorama/images/spellicons/pangolier_swashbuckle_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/pangolier_shield_crash_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/pangolier_gyroshell_png.vtex_c", true },
		},
		map = {
			pangolier_swashbuckle_custom = "q",
			pangolier_shield_crash_custom = "w",
			pangolier_gyroshell_custom = "r",
		},
		legendaries = {
			{ ab = "pangolier_heartpiercer_custom", key = "x6_pg_e_leg", field = "use_e_leg", def = true },
			{ ab = "pangolier_gyroshell_custom_legendary", key = "x6_pg_r_leg", field = "use_r_leg", def = true },
		},
	},
	ogre_magi = {
		items = {
			{ "q", "panorama/images/spellicons/ogre_magi_fireblast_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/ogre_magi_ignite_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/ogre_magi_bloodlust_png.vtex_c", true },
		},
		map = {
			ogre_magi_fireblast_custom = "q",
			ogre_magi_ignite_custom = "w",
			ogre_magi_bloodlust_custom = "e",
		},
		legendaries = {
			{ ab = "ogre_magi_unrefined_fireblast_custom", key = "x6_om_scepter", field = "use_scepter", def = true },
			{ ab = "ogre_magi_shield_custom", key = "x6_om_shard", field = "use_shard", def = true },
			{ ab = "ogre_magi_bloodlust_custom_charge", key = "x6_om_e_leg", field = "use_e_leg", def = true },
		},
	},
	night_stalker = {
		items = {
			{ "q", "panorama/images/spellicons/night_stalker_void_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/night_stalker_crippling_fear_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/night_stalker_hunter_in_the_night_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/night_stalker_darkness_png.vtex_c", true },
		},
		map = {
			night_stalker_void_custom = "q",
			night_stalker_crippling_fear_custom = "w",
			night_stalker_midnight_feast_custom = "e",
			night_stalker_darkness_custom = "r",
		},
		legendaries = {
			{ ab = "night_stalker_void_custom_legendary", key = "x6_ns_q_leg", field = "use_q_leg", def = true },
			{ ab = "night_stalker_midnight_feast_custom_charge", key = "x6_ns_e_leg", field = "use_e_leg", def = true },
			{ ab = "night_stalker_darkness_custom_legendary", key = "x6_ns_r_leg", field = "use_r_leg", def = true },
		},
	},
	abaddon = {
		items = {
			{ "q", "panorama/images/spellicons/abaddon_death_coil_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/abaddon_aphotic_shield_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/abaddon_borrowed_time_png.vtex_c", true },
		},
		map = {
			abaddon_death_coil_custom = "q",
			abaddon_aphotic_shield_custom = "w",
			abaddon_borrowed_time_custom = "r",
		},
		legendaries = {
			{ ab = "abaddon_death_coil_custom_legendary", key = "x6_ab_q_leg", field = "use_q_leg", def = true },
			{ ab = "abaddon_aphotic_shield_custom_legendary", key = "x6_ab_w_leg", field = "use_w_leg", def = true },
			{ ab = "abaddon_borrowed_time_custom_legendary", key = "x6_ab_r_leg", field = "use_r_leg", def = true },
		},
	},
	jakiro = {
		items = {
			{ "q", "panorama/images/spellicons/jakiro_dual_breath_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/jakiro_ice_path_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/jakiro_liquid_fire_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/jakiro_macropyre_png.vtex_c", true },
		},
		map = {
			jakiro_dual_breath_custom = "q",
			jakiro_ice_path_custom = "w",
			jakiro_liquid_fire_custom = "e",
			jakiro_macropyre_custom = "r",
		},
		legendaries = {
			{ ab = "jakiro_liquid_fire_custom_legendary", key = "x6_jk_e_leg", field = "use_e_leg", def = true },
		},
		extra_managed = { "jakiro_innate_custom" },
	},
	centaur = {
		items = {
			{ "q", "panorama/images/spellicons/centaur_hoof_stomp_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/centaur_double_edge_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/centaur_stampede_png.vtex_c", true },
		},
		map = {
			centaur_hoof_stomp_custom = "q",
			centaur_double_edge_custom = "w",
			centaur_stampede_custom = "r",
		},
		legendaries = {
			{ ab = "centaur_double_edge_custom_legendary", key = "x6_ct_w_leg", field = "use_w_leg", def = true },
			{ ab = "centaur_stampede_custom_legendary", key = "x6_ct_r_leg", field = "use_r_leg", def = true },
		},
	},
	bane = {
		items = {
			{ "q", "panorama/images/spellicons/bane_enfeeble_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/bane_brain_sap_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/bane_nightmare_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/bane_fiends_grip_png.vtex_c", true },
		},
		map = {
			bane_enfeeble_custom = "q",
			bane_brain_sap_custom = "w",
			bane_nightmare_custom = "e",
			bane_fiends_grip_custom = "r",
		},
		legendaries = {
			{ ab = "bane_brain_sap_custom_legendary", key = "x6_bn_w_leg", field = "use_w_leg", def = true },
			{ ab = "bane_nightmare_custom_legendary", key = "x6_bn_e_leg", field = "use_e_leg", def = true },
		},
	},
	bristleback = {
		items = {
			{ "q", "panorama/images/spellicons/bristleback_viscous_nasal_goo_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/bristleback_quill_spray_png.vtex_c", true },
		},
		map = {
			bristleback_viscous_nasal_goo_custom = "q",
			bristleback_quill_spray_custom = "w",
		},
		legendaries = {
			{ ab = "bristleback_hairball_custom", key = "x6_bb_shard", field = "use_shard", def = true },
			{ ab = "bristleback_quill_spray_custom_legendary", key = "x6_bb_w_leg", field = "use_w_leg", def = true },
		},
	},
	sniper = {
		items = {
			{ "q", "panorama/images/spellicons/sniper_shrapnel_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/sniper_take_aim_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/sniper_assassinate_png.vtex_c", true },
		},
		map = {
			sniper_shrapnel_custom = "q",
			sniper_shrapnel_custom_4 = "q",
			sniper_take_aim_custom = "e",
			sniper_assassinate_custom = "r",
		},
		legendaries = {
			{ ab = "sniper_concussive_grenade", key = "x6_sn_shard", field = "use_shard", def = true },
			{ ab = "sniper_assassinate_custom_legendary", key = "x6_sn_r_leg", field = "use_r_leg", def = true },
		},
	},
	troll_warlord = {
		items = {
			{ "wr", "panorama/images/spellicons/troll_warlord_whirling_axes_ranged_png.vtex_c", true },
			{ "wm", "panorama/images/spellicons/troll_warlord_whirling_axes_melee_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/troll_warlord_battle_trance_png.vtex_c", true },
		},
		map = {
			troll_warlord_whirling_axes_ranged_custom = "wr",
			troll_warlord_whirling_axes_melee_custom = "wm",
			troll_warlord_battle_trance_custom = "r",
		},
		legendaries = {
			{ ab = "troll_warlord_rampage_custom", key = "x6_tw_ramp", field = "use_ramp", def = true },
		},
	},
	axe = {
		items = {
			{ "q", "panorama/images/spellicons/axe_berserkers_call_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/axe_battle_hunger_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/axe_culling_blade_png.vtex_c", true },
		},
		map = {
			axe_berserkers_call_custom = "q",
			axe_battle_hunger_custom = "w",
			axe_culling_blade_custom = "r",
		},
		legendaries = {
			{ ab = "axe_berserkers_call_custom_legendary", key = "x6_ax_q_leg", field = "use_q_leg", def = true },
			{ ab = "axe_culling_blade_custom_legendary", key = "x6_ax_r_leg", field = "use_r_leg", def = true },
		},
	},
	enigma = {
		items = {
			{ "q", "panorama/images/spellicons/enigma_malefice_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/enigma_demonic_conversion_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/enigma_midnight_pulse_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/enigma_black_hole_png.vtex_c", true },
		},
		map = {
			enigma_malefice_custom = "q",
			enigma_demonic_conversion_custom = "w",
			enigma_midnight_pulse_custom = "e",
			enigma_black_hole_custom = "r",
		},
		legendaries = {
			{ ab = "enigma_demonic_conversion_custom_legendary", key = "x6_en_w_leg", field = "use_w_leg", def = true },
			{ ab = "enigma_black_hole_custom_legendary", key = "x6_en_r_leg", field = "use_r_leg", def = true },
		},
	},
	witch_doctor = {
		items = {
			{ "q", "panorama/images/spellicons/witch_doctor_paralyzing_cask_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/witch_doctor_voodoo_restoration_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/witch_doctor_maledict_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/witch_doctor_death_ward_png.vtex_c", true },
		},
		map = {
			witch_doctor_paralyzing_cask_custom = "q",
			witch_doctor_voodoo_restoration_custom = "w",
			witch_doctor_maledict_custom = "e",
			witch_doctor_death_ward_custom = "r",
			witch_doctor_death_ward_custom_legendary = "r",
		},
		legendaries = {
			{ ab = "witch_doctor_maledict_custom_legendary", key = "x6_wd_e_leg", field = "use_e_leg", def = true },
			{ ab = "witch_doctor_voodoo_switcheroo_custom", key = "x6_wd_shard", field = "use_shard", def = true },
			{ ab = "witch_doctor_scepter_ability_custom", key = "x6_wd_scepter", field = "use_scepter", def = true },
		},
	},
	sven = {
		items = {
			{ "q", "panorama/images/spellicons/sven_storm_bolt_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/sven_warcry_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/sven_gods_strength_png.vtex_c", true },
		},
		map = {
			sven_storm_bolt_custom = "q",
			sven_warcry_custom = "e",
			sven_gods_strength_custom = "r",
		},
		legendaries = {
			{ ab = "sven_storm_bolt_custom_legendary", key = "x6_sv_q_leg", field = "use_q_leg", def = true },
			{ ab = "sven_great_cleave_custom_legendary", key = "x6_sv_w_leg", field = "use_w_leg", def = true },
			{ ab = "sven_gods_strength_custom_legendary", key = "x6_sv_r_leg", field = "use_r_leg", def = true },
		},
	},
	terrorblade = {
		items = {
			{ "q", "panorama/images/spellicons/terrorblade_reflection_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/terrorblade_conjure_image_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/terrorblade_metamorphosis_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/terrorblade_sunder_png.vtex_c", true },
		},
		map = {
			custom_terrorblade_reflection = "q",
			custom_terrorblade_conjure_image = "w",
			custom_terrorblade_metamorphosis = "e",
			custom_terrorblade_sunder = "r",
		},
		legendaries = {
			{ ab = "terrorblade_demon_zeal_custom", key = "x6_tb_zeal", field = "use_zeal", def = true },
			{ ab = "custom_terrorblade_terror_wave", key = "x6_tb_wave", field = "use_wave", def = true },
		},
	},
	broodmother = {
		items = {
			{ "q", "panorama/images/spellicons/broodmother_insatiable_hunger_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/broodmother_spin_web_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/broodmother_spawn_spiderlings_png.vtex_c", true },
		},
		map = {
			broodmother_insatiable_hunger_custom = "q",
			broodmother_spin_web_custom = "w",
			broodmother_spawn_spiderlings_custom = "r",
		},
		legendaries = {
			{ ab = "broodmother_shard_ability_custom", key = "x6_bm_shard", field = "use_shard", def = true },
			{ ab = "broodmother_spin_web_custom_legendary", key = "x6_bm_w_leg", field = "use_w_leg", def = true },
		},
	},
	snapfire = {
		items = {
			{ "q", "panorama/images/spellicons/snapfire_scatterblast_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/snapfire_firesnap_cookie_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/snapfire_lil_shredder_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/snapfire_mortimer_kisses_png.vtex_c", true },
		},
		map = {
			snapfire_scatterblast_custom = "q",
			snapfire_firesnap_cookie_custom = "w",
			snapfire_firesnap_cookie_custom_2 = "w",
			snapfire_lil_shredder_custom = "e",
			snapfire_mortimer_kisses_custom = "r",
		},
		legendaries = {
			{ ab = "snapfire_mortimer_kisses_custom_legendary", key = "x6_snf_r_leg", field = "use_r_leg", def = true },
		},
	},
	sand_king = {
		items = {
			{ "q", "panorama/images/spellicons/sandking_burrowstrike_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/sandking_sand_storm_png.vtex_c", true },
			{ "e", "panorama/images/spellicons/sandking_scorpion_strike_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/sandking_epicenter_png.vtex_c", true },
		},
		map = {
			sandking_burrowstrike_custom = "q",
			sandking_burrowstrike_custom_reverse = "q",
			sandking_sand_storm_custom = "w",
			sandking_scorpion_strike_custom = "e",
			sandking_epicenter_custom = "r",
		},
		legendaries = {
			{ ab = "sandking_burrowstrike_custom_legendary", key = "x6_sk_q_leg", field = "use_q_leg", def = true },
			{ ab = "sandking_sand_storm_custom_legendary", key = "x6_sk_w_leg", field = "use_w_leg", def = true },
			{ ab = "sandking_epicenter_custom_legendary", key = "x6_sk_r_leg", field = "use_r_leg", def = true },
		},
	},
	templar_assassin = {
		items = {
			{ "q", "panorama/images/spellicons/templar_assassin_refraction_png.vtex_c", true },
			{ "w", "panorama/images/spellicons/templar_assassin_meld_png.vtex_c", true },
			{ "r", "panorama/images/spellicons/templar_assassin_psionic_trap_png.vtex_c", true },
		},
		map = {
			templar_assassin_refraction_custom = "q",
			templar_assassin_meld_custom = "w",
			templar_assassin_psionic_trap_custom = "r",
			templar_assassin_trap_custom = "r",
		},
	},
}

local CAMP_TIER_ITEMS = {
	{ "easy", "panorama/images/spellicons/kobold_taskmaster_speed_aura_png.vtex_c", true },
	{ "medium", "panorama/images/spellicons/satyr_trickster_purge_png.vtex_c", true },
	{ "hard", "panorama/images/spellicons/centaur_khan_war_stomp_png.vtex_c", true },
	{ "ancient", "panorama/images/spellicons/black_dragon_fireball_png.vtex_c", false },
}

local CLONE_FARM_ITEMS = {
	{ "midas", "panorama/images/items/hand_of_midas_png.vtex_c", true },
	{ "dagon", "panorama/images/items/dagon_png.vtex_c", true },
	{ "octarine", "panorama/images/items/octarine_core_png.vtex_c", true },
	{ "mjollnir", "panorama/images/items/mjollnir_png.vtex_c", true },
	{ "shivas", "panorama/images/items/shivas_guard_png.vtex_c", true },
	{ "mom", "panorama/images/items/mask_of_madness_png.vtex_c", true },
	{ "gungir", "panorama/images/items/gungir_png.vtex_c", true },
	{ "starforge", "panorama/images/items/starforge_png.vtex_c", true },
	{ "meteor", "panorama/images/items/meteor_hammer_png.vtex_c", true },
	{ "manta", "panorama/images/items/manta_png.vtex_c", true },
	{ "blink", "panorama/images/items/blink_png.vtex_c", true },
}

return {
	HERO_ABILITIES = HERO_ABILITIES,
	CAMP_TIER_ITEMS = CAMP_TIER_ITEMS,
	CLONE_FARM_ITEMS = CLONE_FARM_ITEMS,
}

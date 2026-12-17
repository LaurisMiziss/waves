class_name KnockBackData
extends Resource

enum Types {
	NONE, # Poison, burning, continuous damage
	VERY_LIGHT, # Rapid thrusts, small projectiles
	LIGHT, # Basic sword swings, bites
	MODERATE, # Arrows, regular melee attacks
	MEDIUM, # Thrusts, magic missiles
	STRONG, # Heavy swings, wind attacks
	HEAVY, # Dash attacks, hammer strikes
	EXTREME, # Explosions, powerful special attacks
	DEVASTETING, # Ultimate attacks, boss abilities
	OVERWHELMING # 	Exceptional boss attacks, shockwaves
}

const KNOCKBACK_POWERS: Dictionary[Types, float] = {
	Types.NONE: 0.0,
	Types.VERY_LIGHT: 1.0,
	Types.LIGHT: 3.0,
	Types.MODERATE: 6.0,
	Types.MEDIUM: 9.0,
	Types.STRONG: 13.0,
	Types.HEAVY: 18.0,
	Types.EXTREME: 24.0,
	Types.DEVASTETING: 32.0,
	Types.OVERWHELMING: 45.0
}

const ENTITY_WEIGHTS : Dictionary[Types, float] = {
	Types.NONE: 0.64,
	Types.VERY_LIGHT: 1.0,
	Types.LIGHT: 1.44,
	Types.MODERATE: 2.25,
	Types.MEDIUM: 4.0,
	Types.STRONG: 6.25,
	Types.HEAVY: 9.0,
	Types.EXTREME: 16.0,
	Types.DEVASTETING: 25.0,
	Types.OVERWHELMING: 49.0
}

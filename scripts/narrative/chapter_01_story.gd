class_name Chapter01Story
extends RefCounted
## Narrative slides, boss sanctum dialogue whispers, and epilogue copy for v0.1 Chapter I.

const PROLOGUE_SLIDES: Array[Dictionary] = [
	{
		"tag": "2086  ◆  VAKA-İ HAYRİYE II",
		"title": "THE EXTINGUISHED HEARTH",
		"body": "When the Immortal Sultan decreed the second purge from his undying throne, the Janissary Ocak fell in a single night of thunder and plasma fire. His Nizam Directorate replaced ancient oaths with obsidian steel and watchful drones.",
		"accent": Color("D9B062"),
	},
	{
		"tag": "THE CURSED REGIMENT",
		"title": "THE 65TH ORTA",
		"body": "Not all fell. The infamous 65th Orta knelt to the Immortal Throne—collaborators who sold their brothers' names for gilded armor, crimson steel, and dominion over the sealed Grand Bazaar.",
		"accent": Color("E8294B"),
	},
	{
		"tag": "THE OATHBREAKER",
		"title": "HAİN BÖLÜKBAŞI",
		"body": "Holding the Kapalıçarşı Sanctum is one of their commanders—a Turncoat Bölükbaşı who traded his white börk for the Sultan's leash and a crimson kılıç.",
		"accent": Color("FFB224"),
	},
	{
		"tag": "CHAPTER I  ◆  KAPALIÇARŞI VAULTS",
		"title": "ONE BLADE REMAINS",
		"body": "Sixty-four regiments burned. One oath remains unbroken. Tonight, the Grand Bazaar answers to turquoise steel.",
		"accent": Color("72FFF9"),
	},
]

const EPILOGUE_HEADER: String = "CHAPTER I COMPLETE"
const EPILOGUE_SUBTITLE: String = "THE TRAITOR FALLS"
const EPILOGUE_BODY: String = "The 65th Orta's commander lies cold beneath the rain-slick arches of Kapalıçarşı. Beyond the sealed floodgates, black smoke rises across the Golden Horn—the Immortal Sultan's Tersane Foundry awaits."
const EPILOGUE_NEXT_TEASE: String = "NEXT: CHAPTER II  —  TERSANE FOUNDRY  (COMING SOON)"


static func get_whisper(key: Variant) -> Dictionary:
	match key:
		"SANCTUM OF THE TURNCOAT":
			return {"speaker": "HAİN BÖLÜKBAŞI", "text": "Still wearing the white börk? The Ocak is ash—kneel to the Nizam, or die with it!", "accent": OttomanUIStyle.CRIMSON}
		&"phase2":
			return {"speaker": "HAİN BÖLÜKBAŞI", "text": "Enough of your old tricks! Burn with the Hearth you cling to!", "accent": OttomanUIStyle.CRIMSON}
		&"boss_fallen":
			return {"speaker": "BÖLÜKBAŞI", "text": "Tell your Immortal Sultan the Hearth still burns.", "accent": OttomanUIStyle.TURQUOISE_BRIGHT}
		_:
			return {}

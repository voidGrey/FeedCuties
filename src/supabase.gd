extends RefCounted


static func valid_level_path(path: Variant) -> bool:
	return path is String and path.length() == 37 and path.ends_with(".json") and path.left(32).is_valid_hex_number(false)

const HOST := "https://poqoskaoxnbyifpnratf.supabase.co"
const KEY := "sb_publishable_1FnwSon2hs-niPyrrmXxFQ_q6mMuY4j"

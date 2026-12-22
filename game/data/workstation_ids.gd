class_name WorkstationIds

## The id of every workstation a record can belong to.
## Pisonet East and West share one record pool, so both use PISONET here.

const BARANGAY_HALL := &"barangay_hall"
const PRINT_SHOP := &"print_shop"
const PISONET := &"pisonet"
const SARI_SARI_STORE := &"sari_sari_store"
const RADIO_BOOTH := &"radio_booth"
const HEALTH_CENTER := &"health_center"
const SUPERMARKET := &"supermarket"
const BARANGAY_GYM := &"barangay_gym"

const ALL: Array[StringName] = [
	BARANGAY_HALL,
	PRINT_SHOP,
	PISONET,
	SARI_SARI_STORE,
	RADIO_BOOTH,
	HEALTH_CENTER,
	SUPERMARKET,
	BARANGAY_GYM,
]

class_name SocketSystem
extends RefCounted

enum Kind {
	SIGN_SLOT, AWNING_SLOT, BALCONY_SLOT, ROOF_SLOT, CHIMNEY_SLOT, FIRE_ESCAPE_SLOT,
	BANNER_SLOT, BILLBOARD_SLOT, LIGHT_MOUNT, FLOWERBOX_SLOT, ALLEY_CLUTTER, INTERIOR_ANCHOR
}

static func socket(kind:Kind,local:Transform3D,span:Vector3)->Dictionary:
	assert(local.is_finite() and span.is_finite() and span==span.abs())
	return {"kind":kind,"local":local,"span":span}

static func snap(parent:Transform3D,local:Transform3D,plug:Transform3D=Transform3D.IDENTITY)->Transform3D:
	return parent*local*plug.affine_inverse()

static func fits(slot:Dictionary,kind:Kind,size:Vector3)->bool:
	var span:Vector3=slot.span
	return slot.kind==kind and size.abs().min(span)==size

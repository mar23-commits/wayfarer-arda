## How joints may bend (Marcus, 19 Dec 2026: "make sure that things like this make sense
## anatomically"). Hinge joints (knees, elbows, a wolf's hocks and wrists) bend one way only, within
## a range, and hardly at all sideways. Ball joints (shoulders, hips, wrists, neck) only so far.
## Angles are measured from the rest pose, in degrees. Pure maths, no nodes: tests and the model
## tools measure poses with it.
class_name Anatomy
extends RefCounted

## Hinges: [upper bone, lower bone, end bone (tip of the lower segment), flex direction, most
## extension past straight, most flexion, most sideways bend]. Flex is measured from a straight
## limb. Flex direction +1: bending moves the lower segment toward the front of the body
## (elbows); -1: toward the back (knees).
const HUMAN_HINGES := [
	["LeftArm", "LeftForeArm", "LeftHand", 1, 8.0, 150.0, 25.0],
	["RightArm", "RightForeArm", "RightHand", 1, 8.0, 150.0, 25.0],
	["LeftUpLeg", "LeftLeg", "LeftFoot", -1, 8.0, 155.0, 20.0],
	["RightUpLeg", "RightLeg", "RightFoot", -1, 8.0, 155.0, 20.0],
]
## A wolf (as a dog): the elbow points back and bends forward; the wrist (carpus) folds back and
## can sag a little past straight when the paw takes the weight; the knee (stifle) points forward
## and bends back, never straight; the hock points back and bends forward, never straight.
## Negative "extension" means the joint never straightens that far.
const WOLF_HINGES := [
	["UpperArm.L", "ForeArm.L", "Wrist.L", 1, 0.0, 140.0, 15.0],
	["UpperArm.R", "ForeArm.R", "Wrist.R", 1, 0.0, 140.0, 15.0],
	["ForeArm.L", "Wrist.L", "FrontPaw.L", -1, 30.0, 150.0, 15.0],
	["ForeArm.R", "Wrist.R", "FrontPaw.R", -1, 30.0, 150.0, 15.0],
	["Thigh.L", "Shin.L", "Hock.L", -1, -10.0, 135.0, 15.0],
	["Thigh.R", "Shin.R", "Hock.R", -1, -10.0, 135.0, 15.0],
	["Shin.L", "Hock.L", "HindPaw.L", 1, -10.0, 135.0, 15.0],
	["Shin.R", "Hock.R", "HindPaw.R", 1, -10.0, 135.0, 15.0],
]
## A horse (the ponies): the stifle points forward and bends back, never straight; the hock
## points back and bends forward, never straight; the front elbow bends forward; the knee
## (carpus) folds back only and locks straight under weight; the fetlocks sink past straight
## when the hoof takes the weight and fold back when it lifts. Measured on the pony's own moves
## after tools/creatures/make_pony.py straightened its front knees.
const HORSE_HINGES := [
	["rearUpr.L", "rearLwr.L", "rearHorselink.L", -1, -30.0, 120.0, 20.0],
	["rearUpr.R", "rearLwr.R", "rearHorselink.R", -1, -30.0, 120.0, 20.0],
	["rearLwr.L", "rearHorselink.L", "rearLeg.L_04", 1, -5.0, 120.0, 20.0],
	["rearLwr.R", "rearHorselink.R", "rearLeg.R_04", 1, -5.0, 120.0, 20.0],
	["rearHorselink.L", "rearLeg.L_04", "rearFoot.L", -1, 70.0, 120.0, 20.0],
	["rearHorselink.R", "rearLeg.R_04", "rearFoot.R", -1, 70.0, 120.0, 20.0],
	["frontUpr.L", "frontLwr.L", "frontLeg.L_04", 1, 25.0, 120.0, 25.0],
	["frontUpr.R", "frontLwr.R", "frontLeg.R_04", 1, 25.0, 120.0, 25.0],
	["frontLwr.L", "frontLeg.L_04", "frontHorselink.L", -1, 8.0, 140.0, 15.0],
	["frontLwr.R", "frontLeg.R_04", "frontHorselink.R", -1, 8.0, 140.0, 15.0],
	["frontLeg.L_04", "frontHorselink.L", "frontFoot.L", -1, 70.0, 120.0, 20.0],
	["frontLeg.R_04", "frontHorselink.R", "frontFoot.R", -1, 70.0, 120.0, 20.0],
]
const HORSE_BALLS := [
	["neck_06", "head", "", 60.0],
]

## A red deer stag: the same joints as a horse (stifle, hock, fetlocks back; elbow forward; the
## knee folds back only).
const DEER_HINGES := [
	["rearUpr.L", "rearLwr.L", "rearHorselink.L", -1, -30.0, 120.0, 30.0],
	["rearUpr.R", "rearLwr.R", "rearHorselink.R", -1, -30.0, 120.0, 30.0],
	["rearLwr.L", "rearHorselink.L", "rearFoot.L", 1, -5.0, 120.0, 25.0],
	["rearLwr.R", "rearHorselink.R", "rearFoot.R", 1, -5.0, 120.0, 25.0],
	["rearHorselink.L", "rearFoot.L", "rearToe.L", -1, 45.0, 120.0, 35.0],
	["rearHorselink.R", "rearFoot.R", "rearToe.R", -1, 45.0, 120.0, 35.0],
	["frontUpr.L", "frontLwr.L", "frontHorselink.L", 1, 0.0, 125.0, 20.0],
	["frontUpr.R", "frontLwr.R", "frontHorselink.R", 1, 0.0, 125.0, 20.0],
	["frontLwr.L", "frontHorselink.L", "frontFoot.L", -1, 10.0, 140.0, 20.0],
	["frontLwr.R", "frontHorselink.R", "frontFoot.R", -1, 10.0, 140.0, 20.0],
	["frontHorselink.L", "frontFoot.L", "frontToe.L", -1, 45.0, 140.0, 20.0],
	["frontHorselink.R", "frontFoot.R", "frontToe.R", -1, 45.0, 140.0, 20.0],
]
const DEER_BALLS := [
	["neck2", "head", "", 60.0],
]
## A wild boar: short legs; its rig joins forearm and cannon in one bone, so the front joints are
## the elbow and the fetlock. Stifle and hock never straight. The hoof's toe bone is short and
## splays, so the fetlocks' sideways reading is looser.
const BOAR_HINGES := [
	["rearLwr.L", "rearLeg.L_02", "rearHorselink.L", -1, -10.0, 120.0, 15.0],
	["rearLwr.R", "rearLeg.R_02", "rearHorselink.R", -1, -10.0, 120.0, 15.0],
	["rearLeg.L_02", "rearHorselink.L", "rearFoot.L", 1, 0.0, 120.0, 15.0],
	["rearLeg.R_02", "rearHorselink.R", "rearFoot.R", 1, 0.0, 120.0, 15.0],
	["rearHorselink.L", "rearFoot.L", "rearToe.L", -1, 50.0, 110.0, 50.0],
	["rearHorselink.R", "rearFoot.R", "rearToe.R", -1, 50.0, 110.0, 50.0],
	["clavicle.L", "frontLwr.L", "frontHorselink.L", 1, 15.0, 120.0, 25.0],
	["clavicle.R", "frontLwr.R", "frontHorselink.R", 1, 15.0, 120.0, 25.0],
	["frontLwr.L", "frontHorselink.L", "frontToe.L", -1, 60.0, 110.0, 35.0],
	["frontLwr.R", "frontHorselink.R", "frontToe.R", -1, 60.0, 110.0, 35.0],
]
const BOAR_BALLS := [
	["neck2", "head", "", 50.0],
]

## Ball joints and spines: [parent bone, bone, end bone, most turn from rest].
const HUMAN_BALLS := [
	["LeftForeArm", "LeftHand", "LeftHandMiddle1", 85.0],
	["RightForeArm", "RightHand", "RightHandMiddle1", 85.0],
	["LeftLeg", "LeftFoot", "LeftToeBase", 60.0],
	["RightLeg", "RightFoot", "RightToeBase", 60.0],
	["Spine1", "Neck", "Head", 70.0],
	["Neck", "Head", "", 70.0],
]
const WOLF_BALLS := [
	["Chest", "Neck", "Head", 60.0],
	["Neck", "Head", "Snout", 50.0],
	["Head", "Jaw", "", 40.0],
]

## Flexion and sideways bend of a hinge, in degrees. `d0` and `d` are the lower segment's
## direction at rest and now, both in the upper bone's own frame; `fwd` is the body's forward at
## rest in that frame; `upper_dir` the upper segment's direction in that frame.
static func hinge(d0: Vector3, d: Vector3, upper_dir: Vector3, fwd: Vector3, flex_dir: int) -> Vector2:
	# The hinge axis lies across the limb, at right angles to the body's forward: turning the
	# lower segment about it moves it forward (positive) or back.
	var axis := upper_dir.cross(fwd)
	if axis.length() < 0.2:
		axis = d0.cross(fwd)
	axis = axis.normalized()
	# Measured from the straight line of the upper segment, so 0 is a straight limb.
	var p0 := (upper_dir - axis * upper_dir.dot(axis)).normalized()
	var p := (d - axis * d.dot(axis)).normalized()
	var flex := rad_to_deg(atan2(axis.dot(p0.cross(p)), p0.dot(p))) * flex_dir
	var dev := rad_to_deg(absf(asin(clampf(d.dot(axis), -1.0, 1.0))))
	return Vector2(flex, dev)

## True when a hinge reading is within its limits.
static func hinge_ok(reading: Vector2, joint: Array) -> bool:
	return reading.x >= -float(joint[4]) and reading.x <= float(joint[5]) and reading.y <= float(joint[6])

## How far a ball joint has turned from rest, in degrees (directions in the parent's frame).
static func turn(d0: Vector3, d: Vector3) -> float:
	return rad_to_deg(d0.normalized().angle_to(d.normalized()))

## The hinge and ball tables for a skeleton, told apart by their bone names.
static func tables_for(skel: Skeleton3D) -> Array:
	if skel.find_bone("rearLeg.L_02") >= 0:
		return [BOAR_HINGES, BOAR_BALLS]
	if skel.find_bone("ear.L") >= 0 and skel.find_bone("frontUpr.L") >= 0:
		return [DEER_HINGES, DEER_BALLS]
	if skel.find_bone("rearHorselink.L") >= 0:
		return [HORSE_HINGES, HORSE_BALLS]
	if skel.find_bone("Hock.L") >= 0:
		return [WOLF_HINGES, WOLF_BALLS]
	return [HUMAN_HINGES, HUMAN_BALLS]

## Made by tools/plans/plan_to_gd.py from docs/town_plans/plans/rivendell.svg; do not edit by hand.
## The town as Marcus's plan draws it: metres from the plan's origin, x east, y south.
class_name RivendellSketch
extends RefCounted

## [kind, id, width, points]
const LINES := [
	["water", "W1", 14.0, [Vector2(700.0, 120.0), Vector2(576.9, 128.4), Vector2(420.0, 140.0), Vector2(385.4, 143.1), Vector2(213.0, 160.7), Vector2(180.8, 163.3), Vector2(150.0, 165.0), Vector2(94.0, 166.0), Vector2(43.1, 164.7), Vector2(-87.5, 158.8), Vector2(-197.0, 151.4), Vector2(-262.1, 149.6), Vector2(-300.0, 150.0), Vector2(-345.1, 151.6), Vector2(-455.9, 157.9), Vector2(-700.0, 175.0)]],
	["water", "", 4.0, [Vector2(-320.0, -520.0), Vector2(-307.6, -389.2), Vector2(-300.0, -300.0), Vector2(-293.1, -207.5), Vector2(-290.2, -142.2), Vector2(-290.3, -96.9), Vector2(-291.1, -72.9), Vector2(-293.8, -24.4), Vector2(-301.3, 76.2), Vector2(-305.6, 116.2), Vector2(-310.0, 150.0)]],
	["water", "", 4.0, [Vector2(260.0, -520.0), Vector2(272.4, -389.2), Vector2(280.0, -300.0), Vector2(286.9, -207.5), Vector2(289.8, -142.2), Vector2(289.7, -96.9), Vector2(288.9, -72.9), Vector2(286.2, -24.4), Vector2(278.7, 76.2), Vector2(274.4, 116.2), Vector2(270.0, 150.0)]],
	["lane", "R1", 3.0, [Vector2(-470.0, 520.0), Vector2(-360.0, 480.0), Vector2(-480.0, 445.0), Vector2(-340.0, 410.0), Vector2(-470.0, 370.0), Vector2(-320.0, 335.0), Vector2(-440.0, 300.0), Vector2(-280.0, 265.0), Vector2(-360.0, 235.0), Vector2(-200.0, 205.0), Vector2(-140.0, 160.0)]],
	["lane", "R2", 3.5, [Vector2(-140.0, 160.0), Vector2(-128.1, 133.1), Vector2(-119.6, 115.7), Vector2(-110.0, 100.0), Vector2(-104.7, 93.2), Vector2(-98.9, 86.6), Vector2(-86.2, 73.8), Vector2(-53.4, 44.2), Vector2(-10.0, 10.0)]],
]

## [kind, outline]
const AREAS := [
	["wood", [Vector2(-700.0, -520.0), Vector2(-415.6, -545.1), Vector2(0.0, -553.1), Vector2(415.6, -544.6), Vector2(700.0, -520.0), Vector2(831.2, -467.4), Vector2(875.0, -390.6), Vector2(831.2, -313.5), Vector2(700.0, -260.0), Vector2(415.6, -233.4), Vector2(0.0, -221.9), Vector2(-415.6, -227.0), Vector2(-700.0, -250.0), Vector2(-831.2, -304.1), Vector2(-875.0, -384.4), Vector2(-831.2, -464.9)]],
	["wood", [Vector2(-700.0, 520.0), Vector2(-663.4, 541.3), Vector2(-610.0, 548.1), Vector2(-556.6, 540.9), Vector2(-520.0, 520.0), Vector2(-503.1, 475.5), Vector2(-497.5, 410.6), Vector2(-503.1, 345.4), Vector2(-520.0, 300.0), Vector2(-556.6, 277.1), Vector2(-610.0, 266.9), Vector2(-663.4, 270.7), Vector2(-700.0, 290.0), Vector2(-716.9, 336.0), Vector2(-722.5, 404.4), Vector2(-716.9, 473.0)]],
	["wood", [Vector2(-380.0, 520.0), Vector2(-160.6, 537.1), Vector2(160.0, 543.1), Vector2(480.6, 537.6), Vector2(700.0, 520.0), Vector2(801.2, 481.2), Vector2(835.0, 424.4), Vector2(801.2, 367.9), Vector2(700.0, 330.0), Vector2(480.6, 314.5), Vector2(160.0, 311.9), Vector2(-160.6, 320.9), Vector2(-380.0, 340.0), Vector2(-481.2, 377.3), Vector2(-515.0, 430.6), Vector2(-481.2, 483.7)]],
	["garden", [Vector2(-120.0, 30.0), Vector2(-64.1, 17.4), Vector2(18.8, 10.6), Vector2(102.2, 11.0), Vector2(160.0, 20.0), Vector2(188.3, 43.7), Vector2(200.0, 79.4), Vector2(194.2, 115.4), Vector2(170.0, 140.0), Vector2(114.1, 151.0), Vector2(31.2, 154.4), Vector2(-52.2, 150.5), Vector2(-110.0, 140.0), Vector2(-138.3, 117.9), Vector2(-150.0, 85.6), Vector2(-144.2, 53.0)]],
	["orchard", [Vector2(180.0, 20.0), Vector2(209.3, 7.7), Vector2(253.1, 1.2), Vector2(297.9, 1.7), Vector2(330.0, 10.0), Vector2(348.4, 31.4), Vector2(359.4, 63.8), Vector2(360.7, 96.7), Vector2(350.0, 120.0), Vector2(319.1, 132.3), Vector2(271.9, 138.8), Vector2(223.7, 138.3), Vector2(190.0, 130.0), Vector2(173.2, 108.6), Vector2(165.6, 76.2), Vector2(167.7, 43.3)]],
]

## [kind, id, centre, size (width along the street, depth), facing]
const BUILDINGS := [
	["elf", "1", Vector2(0.0, -25.0), Vector2(80.0, 30.0), -0.000],
	["elf", "", Vector2(-55.0, -5.0), Vector2(22.0, 46.0), -0.000],
	["elf", "", Vector2(55.0, -10.0), Vector2(26.0, 40.0), -0.000],
	["elf", "", Vector2(10.0, -60.0), Vector2(40.0, 18.0), -0.000],
	["porch", "3", Vector2(82.0, -10.0), Vector2(8.0, 24.0), -0.000],
	["stable", "5", Vector2(-170.0, 0.0), Vector2(30.0, 12.0), -0.175],
	["smithy", "6", Vector2(-200.0, -45.0), Vector2(14.0, 10.0), -0.175],
	["elf", "7", Vector2(140.0, -75.0), Vector2(18.0, 12.0), 0.140],
	["bridge", "B1", Vector2(-140.0, 160.0), Vector2(24.0, 3.0), -1.396],
]

## The plots behind the houses: [centre, size, facing]
const PLOTS := [
]

## The doors of the hobbit-holes.
const HOLES := []

const GATES := []

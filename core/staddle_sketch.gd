## Made by tools/plans/plan_to_gd.py from docs/town_plans/plans/staddle.svg; do not edit by hand.
## The town as Marcus's plan draws it: metres from the plan's origin, x east, y south.
class_name StaddleSketch
extends RefCounted

## [kind, id, width, points]
const LINES := [
	["lane", "R1", 5.0, [Vector2(140.0, 470.0), Vector2(124.0, 370.5), Vector2(114.9, 321.9), Vector2(104.7, 279.1), Vector2(92.7, 236.6), Vector2(73.0, 175.5), Vector2(60.0, 140.0), Vector2(53.5, 124.2), Vector2(39.5, 95.5), Vector2(14.3, 49.2), Vector2(6.8, 31.9), Vector2(2.9, 18.8), Vector2(0.0, 0.0)]],
	["path", "", 2.5, [Vector2(-21.3, -375.0), Vector2(-31.7, -329.0), Vector2(-36.3, -311.9), Vector2(-41.3, -296.4), Vector2(-49.5, -273.5), Vector2(-58.7, -251.0), Vector2(-72.6, -221.7), Vector2(-80.2, -207.3), Vector2(-92.4, -186.2), Vector2(-114.7, -152.3), Vector2(-139.4, -120.2), Vector2(-166.5, -90.0), Vector2(-183.8, -72.9), Vector2(-195.8, -61.9), Vector2(-208.0, -51.3), Vector2(-227.0, -36.0), Vector2(-260.1, -12.5), Vector2(-294.8, 8.4), Vector2(-323.6, 23.3), Vector2(-345.8, 33.3), Vector2(-368.5, 42.4), Vector2(-383.7, 47.8), Vector2(-400.7, 53.0), Vector2(-446.3, 65.0)]],
	["path", "", 2.5, [Vector2(55.9, -383.4), Vector2(44.8, -326.1), Vector2(36.9, -295.2), Vector2(31.0, -276.0), Vector2(20.9, -247.6), Vector2(13.4, -229.0), Vector2(1.1, -201.5), Vector2(-12.6, -174.6), Vector2(-27.5, -148.5), Vector2(-43.7, -123.1), Vector2(-55.2, -106.6), Vector2(-67.2, -90.5), Vector2(-86.1, -67.1), Vector2(-106.2, -44.6), Vector2(-120.2, -30.2), Vector2(-134.6, -16.2), Vector2(-157.1, 3.9), Vector2(-180.5, 22.8), Vector2(-196.6, 34.8), Vector2(-213.1, 46.3), Vector2(-238.5, 62.5), Vector2(-264.6, 77.4), Vector2(-291.5, 91.1), Vector2(-319.0, 103.4), Vector2(-337.6, 110.9), Vector2(-366.0, 121.0), Vector2(-385.2, 126.9), Vector2(-416.1, 134.8), Vector2(-473.4, 145.9)]],
	["path", "", 2.5, [Vector2(126.7, -324.0), Vector2(111.3, -265.5), Vector2(104.5, -243.8), Vector2(97.5, -224.2), Vector2(90.0, -204.8), Vector2(77.5, -176.1), Vector2(63.8, -148.0), Vector2(54.0, -129.7), Vector2(43.6, -111.6), Vector2(27.1, -85.1), Vector2(9.4, -59.4), Vector2(-3.1, -42.6), Vector2(-22.6, -18.3), Vector2(-36.3, -2.6), Vector2(-50.4, 12.8), Vector2(-72.3, 35.0), Vector2(-95.3, 56.2), Vector2(-111.1, 69.7), Vector2(-127.3, 82.8), Vector2(-152.3, 101.5), Vector2(-178.2, 119.1), Vector2(-195.8, 130.2), Vector2(-213.8, 140.7), Vector2(-241.3, 155.5), Vector2(-260.0, 164.7), Vector2(-288.5, 177.4), Vector2(-317.6, 188.8), Vector2(-337.3, 195.7), Vector2(-357.1, 202.0), Vector2(-379.0, 208.0), Vector2(-438.1, 221.3)]],
	["lane", "R2", 3.0, [Vector2(0.0, 0.0), Vector2(-64.5, 8.0), Vector2(-84.6, 9.8), Vector2(-103.5, 10.3), Vector2(-119.6, 9.1), Vector2(-131.8, 5.6), Vector2(-139.6, -0.5), Vector2(-144.5, -8.9), Vector2(-147.2, -19.0), Vector2(-148.5, -30.4), Vector2(-149.5, -54.6), Vector2(-150.8, -66.5), Vector2(-153.6, -77.5), Vector2(-157.9, -88.5), Vector2(-168.6, -112.6), Vector2(-192.3, -161.5)]],
	["path", "R3", 2.0, [Vector2(-192.3, -161.5), Vector2(-202.6, -152.9), Vector2(-249.3, -110.1), Vector2(-268.5, -94.3), Vector2(-288.7, -79.9), Vector2(-309.3, -68.0), Vector2(-330.0, -60.0), Vector2(-352.5, -56.0), Vector2(-378.3, -54.9), Vector2(-405.8, -56.0), Vector2(-433.6, -58.7), Vector2(-505.0, -68.5), Vector2(-520.0, -70.0)]],
	["lane", "R4", 3.5, [Vector2(40.0, 10.0), Vector2(143.1, -21.2), Vector2(195.3, -34.8), Vector2(220.0, -40.0), Vector2(268.6, -48.0), Vector2(293.5, -51.5), Vector2(344.1, -56.7), Vector2(394.9, -59.6), Vector2(420.0, -60.0), Vector2(446.4, -59.3), Vector2(503.8, -54.6), Vector2(620.0, -40.0)]],
]

## [kind, outline]
const AREAS := [
	["field", [Vector2(140.0, 120.0), Vector2(192.9, 95.0), Vector2(274.4, 77.5), Vector2(358.7, 71.2), Vector2(420.0, 80.0), Vector2(456.6, 112.8), Vector2(480.6, 165.0), Vector2(486.8, 219.7), Vector2(470.0, 260.0), Vector2(415.5, 285.0), Vector2(330.6, 302.5), Vector2(242.9, 308.8), Vector2(180.0, 300.0), Vector2(144.9, 267.2), Vector2(124.4, 215.0), Vector2(121.6, 160.3)]],
	["field", [Vector2(-120.0, 230.0), Vector2(-70.5, 206.0), Vector2(-0.6, 193.1), Vector2(69.6, 193.7), Vector2(120.0, 210.0), Vector2(149.8, 253.0), Vector2(168.1, 318.1), Vector2(169.9, 384.1), Vector2(150.0, 430.0), Vector2(92.7, 452.4), Vector2(5.6, 461.9), Vector2(-81.8, 457.9), Vector2(-140.0, 440.0), Vector2(-162.0, 398.5), Vector2(-163.1, 336.9), Vector2(-147.7, 274.3)]],
	["pasture", [Vector2(250.0, -240.0), Vector2(306.4, -275.9), Vector2(397.5, -301.9), Vector2(492.3, -312.0), Vector2(560.0, -300.0), Vector2(596.2, -252.6), Vector2(616.2, -176.9), Vector2(618.1, -97.7), Vector2(600.0, -40.0), Vector2(549.8, -5.7), Vector2(472.5, 16.9), Vector2(391.4, 23.5), Vector2(330.0, 10.0), Vector2(287.5, -35.9), Vector2(253.8, -108.1), Vector2(238.1, -183.8)]],
	["pasture", [Vector2(-460.0, 200.0), Vector2(-407.2, 173.4), Vector2(-331.2, 160.0), Vector2(-254.7, 161.6), Vector2(-200.0, 180.0), Vector2(-168.6, 226.9), Vector2(-150.0, 297.5), Vector2(-148.9, 369.4), Vector2(-170.0, 420.0), Vector2(-229.1, 446.6), Vector2(-318.8, 460.0), Vector2(-409.1, 458.4), Vector2(-470.0, 440.0), Vector2(-495.2, 393.1), Vector2(-500.0, 322.5), Vector2(-487.3, 250.6)]],
	["wood", [Vector2(470.0, 150.0), Vector2(497.7, 116.0), Vector2(539.4, 96.9), Vector2(581.3, 96.8), Vector2(610.0, 120.0), Vector2(622.9, 182.9), Vector2(626.9, 278.1), Vector2(622.4, 374.3), Vector2(610.0, 440.0), Vector2(583.8, 469.3), Vector2(545.6, 478.1), Vector2(507.1, 467.9), Vector2(480.0, 440.0), Vector2(465.5, 381.8), Vector2(458.1, 296.9), Vector2(459.1, 211.0)]],
	["orchard", [Vector2(-150.0, -60.0), Vector2(-133.6, -74.8), Vector2(-107.5, -86.9), Vector2(-80.2, -93.0), Vector2(-60.0, -90.0), Vector2(-47.5, -72.3), Vector2(-38.8, -43.1), Vector2(-35.6, -12.4), Vector2(-40.0, 10.0), Vector2(-56.4, 23.2), Vector2(-82.5, 31.9), Vector2(-109.8, 34.6), Vector2(-130.0, 30.0), Vector2(-142.5, 13.8), Vector2(-151.2, -11.9), Vector2(-154.4, -39.1)]],
	["green", [Vector2(-30.0, -20.0), Vector2(-15.5, -26.6), Vector2(4.4, -31.6), Vector2(24.6, -33.2), Vector2(40.0, -30.0), Vector2(50.4, -19.0), Vector2(58.1, -1.9), Vector2(61.8, 16.2), Vector2(60.0, 30.0), Vector2(50.2, 38.9), Vector2(33.8, 45.3), Vector2(15.5, 49.1), Vector2(0.0, 50.0), Vector2(-12.6, 47.4), Vector2(-24.4, 41.6), Vector2(-34.0, 33.7), Vector2(-40.0, 25.0), Vector2(-42.4, 14.3), Vector2(-41.9, 1.6), Vector2(-37.9, -10.7)]],
]

## [kind, id, centre, size (width along the street, depth), facing]
const BUILDINGS := [
	["hobbit_house", "", Vector2(70.0, 60.0), Vector2(9.0, 7.0), -0.349],
	["hobbit_house", "", Vector2(95.0, 100.0), Vector2(9.0, 7.0), -0.436],
	["hobbit_house", "", Vector2(-60.0, 70.0), Vector2(9.0, 7.0), -2.967],
	["hobbit_house", "", Vector2(60.0, 175.0), Vector2(9.0, 7.0), 2.880],
	["hobbit_house", "", Vector2(-70.0, 130.0), Vector2(9.0, 7.0), 3.142],
	["barn", "6", Vector2(130.0, 40.0), Vector2(12.0, 7.0), 2.967],
	["well", "1", Vector2(10.0, 8.0), Vector2(4.0, 4.0), -0.000],
]

## The plots behind the houses: [centre, size, facing]
const PLOTS := [
]

## The doors of the hobbit-holes.
const HOLES := [Vector2(-11.5, -373.3), Vector2(-16.2, -351.8), Vector2(-21.1, -330.4), Vector2(-26.8, -309.1), Vector2(-41.1, -267.5), Vector2(-49.5, -247.2), Vector2(-58.7, -227.2), Vector2(-68.7, -207.6), Vector2(-79.4, -188.4), Vector2(-90.9, -169.6), Vector2(-103.2, -151.4), Vector2(-116.1, -133.6), Vector2(-129.7, -116.3), Vector2(-144.0, -99.6), Vector2(-174.6, -67.9), Vector2(-190.7, -53.0), Vector2(-207.5, -38.7), Vector2(-224.8, -25.2), Vector2(-242.6, -12.3), Vector2(-260.9, -0.1), Vector2(-318.6, 32.0), Vector2(-338.6, 41.1), Vector2(-359.0, 49.4), Vector2(-379.6, 57.0), Vector2(-421.9, 69.1), Vector2(-443.2, 74.6), Vector2(65.8, -382.0), Vector2(61.8, -360.4), Vector2(53.1, -317.3), Vector2(41.1, -275.0), Vector2(34.0, -254.2), Vector2(26.1, -233.6), Vector2(17.5, -213.4), Vector2(-23.7, -135.7), Vector2(-35.6, -117.2), Vector2(-48.2, -99.2), Vector2(-61.5, -81.6), Vector2(-75.3, -64.5), Vector2(-89.7, -47.9), Vector2(-104.7, -31.7), Vector2(-120.2, -16.2), Vector2(-136.2, -1.1), Vector2(-152.8, 13.3), Vector2(-205.4, 53.1), Vector2(-223.8, 65.2), Vector2(-242.7, 76.6), Vector2(-261.9, 87.3), Vector2(-281.5, 97.3), Vector2(-301.4, 106.6), Vector2(-321.6, 115.3), Vector2(-342.1, 123.2), Vector2(-362.9, 130.5), Vector2(-383.9, 137.0), Vector2(-426.7, 147.2), Vector2(-448.3, 151.4), Vector2(-469.9, 155.4), Vector2(136.4, -322.0), Vector2(131.0, -300.7), Vector2(125.4, -279.4), Vector2(112.9, -237.2), Vector2(105.3, -216.5), Vector2(97.2, -196.1), Vector2(88.4, -175.9), Vector2(79.0, -156.0), Vector2(69.0, -136.4), Vector2(58.4, -117.2), Vector2(-17.2, -9.2), Vector2(-46.7, 23.4), Vector2(-78.2, 54.2), Vector2(-94.6, 68.8), Vector2(-111.5, 82.9), Vector2(-128.8, 96.5), Vector2(-146.5, 109.6), Vector2(-201.9, 145.4), Vector2(-240.6, 166.3), Vector2(-260.4, 175.9), Vector2(-300.9, 193.1), Vector2(-363.4, 214.2), Vector2(-384.7, 219.6), Vector2(-406.1, 224.5), Vector2(-427.6, 229.2), Vector2(-219.5, -34.2)]

const GATES := []

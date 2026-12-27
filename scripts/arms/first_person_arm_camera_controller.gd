extends RefCounted
## FirstPersonArmCameraController: menempatkan bahu pada tubuh di luar layar, badan condong saat menjangkau jauh.
var lean := Vector3.ZERO; var yaw := 0.0; var lv := Vector3.ZERO; var breath := 0.0

func shoulder(cam_pos: Vector3, pitch: float, side: float, sc: float) -> Vector3:
	var dn := clampf(-pitch / 1.0, 0.0, 1.0); var b := Basis(Vector3.UP, yaw)
	return cam_pos + b * Vector3(side * .182 * sc, -.225 + .004 * sin(breath), .055 + .07 * dn)

func tick(dt: float, cam_yaw: float, base: Vector3, pitch: float, wrists: Array, reach: float, sc: float) -> void:
	breath += dt * 1.5; yaw = lerp_angle(yaw, cam_yaw, 1.0 - exp(-7.0 * dt)); var need := Vector3.ZERO
	for i in wrists.size():
		if wrists[i] == null: continue
		var s := shoulder(base, pitch, 1.0 if i == 0 else -1.0, sc); var v: Vector3 = wrists[i] - s; var ex := v.length() - reach * .93
		if ex > 0.0: var q := v.normalized() * ex; if q.length() > need.length(): need = q
	need = need.limit_length(.75); var ns := maxi(1, ceili(dt * 60.0)); var h := dt / ns
	for i in ns: lv += ((need - lean) * 90.0 - lv * 19.0) * h; lean = (lean + lv * h).limit_length(.8)     # pegas teredam: tubuh punya massa

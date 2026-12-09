class_name IanAnimCatalog
extends RefCounted

# Master catalog of Ian's reusable foundation animations (GDD Sections 3A-3D, 4, 5)
# Shared across Ian, NPCs, 8 part-time jobs, daily life, comedy, and slapstick combat.

const GROUPS := [
	{"id": "A", "name": "A. Di chuyển (P0)"},
	{"id": "B", "name": "B. Tương tác đồ (P0)"},
	{"id": "C", "name": "C. Sinh hoạt (P0)"},
	{"id": "D", "name": "D. Nghề nghiệp (8 nghề)"},
	{"id": "E", "name": "E. Hài hước (Comedy)"},
	{"id": "F", "name": "F. Đánh nhau hài"},
]

# Each entry: {id, group, label, prop ("" = none, or prop_id), hand (0=R, 1=L, 2=Both)}
const ANIMATIONS: Array[Dictionary] = [
	# === A. Di chuyển cơ bản — P0 ===
	{"id": "AN_TPOSE", "group": "A", "label": "T-pose chuẩn rig", "prop": "", "hand": 0},
	{"id": "AN_IDLE", "group": "A", "label": "Đứng bình thường", "prop": "", "hand": 0},
	{"id": "AN_WALK", "group": "A", "label": "Đi bộ", "prop": "", "hand": 0},
	{"id": "AN_RUN", "group": "A", "label": "Chạy nhanh", "prop": "", "hand": 0},
	{"id": "AN_TURN_LEFT", "group": "A", "label": "Xoay trái tại chỗ", "prop": "", "hand": 0},
	{"id": "AN_TURN_RIGHT", "group": "A", "label": "Xoay phải tại chỗ", "prop": "", "hand": 0},
	{"id": "AN_WALK_BACK", "group": "A", "label": "Đi lùi", "prop": "", "hand": 0},
	{"id": "AN_STRAFE_LEFT", "group": "A", "label": "Đi ngang trái", "prop": "", "hand": 0},
	{"id": "AN_STRAFE_RIGHT", "group": "A", "label": "Đi ngang phải", "prop": "", "hand": 0},
	{"id": "AN_JUMP", "group": "A", "label": "Nhảy lên", "prop": "", "hand": 0},
	{"id": "AN_LAND", "group": "A", "label": "Tiếp đất giảm chấn", "prop": "", "hand": 0},
	{"id": "AN_CROUCH", "group": "A", "label": "Ngồi xổm", "prop": "", "hand": 0},
	{"id": "AN_CROUCH_WALK", "group": "A", "label": "Đi khom / cúi người", "prop": "", "hand": 0},

	# === B. Tương tác đồ vật — P0 ===
	{"id": "AN_PICKUP_LOW", "group": "B", "label": "Cúi nhặt đồ dưới đất", "prop": "", "hand": 0},
	{"id": "AN_PICKUP_MID", "group": "B", "label": "Nhặt đồ trên bàn", "prop": "", "hand": 0},
	{"id": "AN_REACH_HIGH", "group": "B", "label": "Với đồ trên kệ cao", "prop": "", "hand": 0},
	{"id": "AN_HOLD_ONE_HAND", "group": "B", "label": "Cầm đồ một tay", "prop": "mug", "hand": 0},
	{"id": "AN_HOLD_TWO_HANDS", "group": "B", "label": "Ôm đồ hai tay", "prop": "box", "hand": 2},
	{"id": "AN_CARRY_WALK", "group": "B", "label": "Đi bộ khi bê thùng", "prop": "box", "hand": 2},
	{"id": "AN_PLACE", "group": "B", "label": "Đặt đồ xuống", "prop": "box", "hand": 2},
	{"id": "AN_DROP", "group": "B", "label": "Thả rơi đồ", "prop": "", "hand": 0},
	{"id": "AN_THROW", "group": "B", "label": "Ném đồ về trước", "prop": "can", "hand": 0},
	{"id": "AN_PUSH", "group": "B", "label": "Đẩy đồ vật / xe", "prop": "", "hand": 2},
	{"id": "AN_PULL", "group": "B", "label": "Kéo đồ vật nặng", "prop": "", "hand": 2},
	{"id": "AN_OPEN_DOOR", "group": "B", "label": "Mở cửa", "prop": "", "hand": 0},
	{"id": "AN_CLOSE_DOOR", "group": "B", "label": "Đóng cửa", "prop": "", "hand": 0},
	{"id": "AN_HANDOFF", "group": "B", "label": "Đưa / nhận đồ", "prop": "trash_bag", "hand": 0},
	{"id": "AN_PRESS_BUTTON", "group": "B", "label": "Bấm nút / công tắc", "prop": "", "hand": 0},

	# === C. Sinh hoạt hằng ngày — P0 ===
	{"id": "AN_SIT_DOWN", "group": "C", "label": "Ngồi xuống ghế", "prop": "", "hand": 0},
	{"id": "AN_SIT_IDLE", "group": "C", "label": "Ngồi bình thường", "prop": "", "hand": 0},
	{"id": "AN_STAND_UP", "group": "C", "label": "Đứng dậy", "prop": "", "hand": 0},
	{"id": "AN_LIE_DOWN", "group": "C", "label": "Nằm xuống giường", "prop": "", "hand": 0},
	{"id": "AN_SLEEP", "group": "C", "label": "Ngủ say", "prop": "", "hand": 0},
	{"id": "AN_WAKE_UP", "group": "C", "label": "Thức dậy vươn vai", "prop": "", "hand": 0},
	{"id": "AN_EAT", "group": "C", "label": "Ăn cơm", "prop": "bowl", "hand": 1},
	{"id": "AN_EAT_NOODLES", "group": "C", "label": "Ăn mì gói", "prop": "bowl", "hand": 1},
	{"id": "AN_DRINK", "group": "C", "label": "Uống nước / cà phê", "prop": "mug", "hand": 0},
	{"id": "AN_COOK", "group": "C", "label": "Nấu ăn đảo chảo", "prop": "broom", "hand": 0},
	{"id": "AN_WASH_HANDS", "group": "C", "label": "Rửa tay", "prop": "", "hand": 2},
	{"id": "AN_SHOWER", "group": "C", "label": "Tắm gội", "prop": "", "hand": 2},
	{"id": "AN_PHONE", "group": "C", "label": "Cầm & bấm điện thoại", "prop": "phone", "hand": 0},
	{"id": "AN_TYPE", "group": "C", "label": "Gõ bàn phím 10 ngón", "prop": "", "hand": 2},
	{"id": "AN_MOUSE", "group": "C", "label": "Rê & click chuột", "prop": "", "hand": 0},
	{"id": "AN_INSTALL_PC", "group": "C", "label": "Lắp linh kiện PC", "prop": "screwdriver", "hand": 0},

	# === D. Động tác nghề nghiệp — P0/P1 (8 nghề + Máy Scan 3D!) ===
	{"id": "AN_JOB_SCANNER", "group": "D", "label": "Quét mã (Model 3D SCAN)", "prop": "scanner", "hand": 0},
	{"id": "AN_JOB_SWEEP", "group": "D", "label": "Quét chổi (Lao công)", "prop": "broom", "hand": 2},
	{"id": "AN_JOB_PICKUP_TRASH", "group": "D", "label": "Nhặt rác dưới đất", "prop": "", "hand": 0},
	{"id": "AN_JOB_CARRY_TRASH", "group": "D", "label": "Xách túi rác đi bộ", "prop": "trash_bag", "hand": 0},
	{"id": "AN_JOB_DUMP_TRASH", "group": "D", "label": "Ném / đổ túi rác", "prop": "trash_bag", "hand": 0},
	{"id": "AN_JOB_WASH_DISH", "group": "D", "label": "Cọ rửa bát (Rửa bát)", "prop": "plate", "hand": 1},
	{"id": "AN_JOB_RINSE_DISH", "group": "D", "label": "Tráng nước đĩa", "prop": "plate", "hand": 1},
	{"id": "AN_JOB_STACK_DISH", "group": "D", "label": "Xếp đĩa lên chồng", "prop": "plate", "hand": 2},
	{"id": "AN_JOB_WIPE_TABLE", "group": "D", "label": "Lau bàn quán cafe", "prop": "", "hand": 0},
	{"id": "AN_JOB_CARRY_BOX", "group": "D", "label": "Bê thùng kho (che mặt)", "prop": "box", "hand": 2},
	{"id": "AN_JOB_PUSH_CART", "group": "D", "label": "Đẩy xe hàng kho", "prop": "", "hand": 2},
	{"id": "AN_JOB_STACK_BRICK", "group": "D", "label": "Xếp gạch (Phụ hồ)", "prop": "brick", "hand": 2},
	{"id": "AN_JOB_SHOVEL", "group": "D", "label": "Xúc vật liệu công trường", "prop": "broom", "hand": 2},
	{"id": "AN_JOB_WHEELBARROW", "group": "D", "label": "Đẩy xe rùa phụ hồ", "prop": "", "hand": 2},
	{"id": "AN_JOB_KNOCK_DOOR", "group": "D", "label": "Gõ cửa giao đồ ăn", "prop": "trash_bag", "hand": 1},
	{"id": "AN_JOB_SCREWDRIVER", "group": "D", "label": "Vặn ốc sửa PC", "prop": "screwdriver", "hand": 0},

	# === E. Animation hài hước — Comedy ===
	{"id": "AN_RAGE", "group": "E", "label": "Ôm đầu tức giận (thua lỗ)", "prop": "", "hand": 2},
	{"id": "AN_VICTORY_DANCE", "group": "E", "label": "Nhảy ăn mừng (có lời!)", "prop": "", "hand": 2},
	{"id": "AN_FACEPALM", "group": "E", "label": "Đập tay lên trán (sai lệnh)", "prop": "", "hand": 0},
	{"id": "AN_CRY", "group": "E", "label": "Khóc hoạt hình (cháy TK)", "prop": "", "hand": 2},
	{"id": "AN_SLIP", "group": "E", "label": "Trượt chân té ngửa", "prop": "", "hand": 2},
	{"id": "AN_HIDE", "group": "E", "label": "Nép trốn chủ nhà đòi tiền", "prop": "", "hand": 2},
	{"id": "AN_DESK_SLEEP", "group": "E", "label": "Ngủ gục trước máy tính", "prop": "", "hand": 2},
	{"id": "AN_EMPTY_POCKET", "group": "E", "label": "Lộn túi quần hết tiền", "prop": "", "hand": 2},
	{"id": "AN_FLEX", "group": "E", "label": "Tạo dáng khoe giàu", "prop": "", "hand": 2},
	{"id": "AN_DESK_SLAM", "group": "E", "label": "Đập bàn (giá đảo chiều!)", "prop": "", "hand": 2},

	# === F. Đánh nhau & tranh giành hài — Slapstick Combat ===
	{"id": "AN_FIGHT_IDLE", "group": "F", "label": "Thủ thế đánh nhau", "prop": "", "hand": 2},
	{"id": "AN_PUNCH_LEFT", "group": "F", "label": "Đấm tay trái", "prop": "", "hand": 2},
	{"id": "AN_PUNCH_RIGHT", "group": "F", "label": "Đấm tay phải", "prop": "", "hand": 2},
	{"id": "AN_SHOVE", "group": "F", "label": "Đẩy người về trước", "prop": "", "hand": 2},
	{"id": "AN_GRAB_ITEM", "group": "F", "label": "Giật đồ", "prop": "", "hand": 2},
	{"id": "AN_TUG_ITEM", "group": "F", "label": "Giằng co đồ vật", "prop": "", "hand": 2},
	{"id": "AN_BLOCK", "group": "F", "label": "Đưa tay che chắn", "prop": "", "hand": 2},
	{"id": "AN_HIT_FRONT", "group": "F", "label": "Bị đánh trúng mặt/ngực", "prop": "", "hand": 2},
	{"id": "AN_HIT_BACK", "group": "F", "label": "Bị đẩy từ phía sau", "prop": "", "hand": 2},
	{"id": "AN_STUMBLE", "group": "F", "label": "Loạng choạng sắp ngã", "prop": "", "hand": 2},
	{"id": "AN_FALL_FRONT", "group": "F", "label": "Ngã sấp về trước", "prop": "", "hand": 2},
	{"id": "AN_FALL_BACK", "group": "F", "label": "Ngã ngửa về sau", "prop": "", "hand": 2},
	{"id": "AN_GET_UP", "group": "F", "label": "Lồm cồm đứng dậy", "prop": "", "hand": 2},
	{"id": "AN_SURRENDER", "group": "F", "label": "Giơ 2 tay đầu hàng", "prop": "", "hand": 2},
	{"id": "AN_ESCORT", "group": "F", "label": "Bị bảo vệ dẫn ra ngoài", "prop": "", "hand": 2},
]

static func get_by_group(group_id: String) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for a in ANIMATIONS:
		if a.group == group_id:
			res.append(a)
	return res

static func find_anim(anim_id: String) -> Dictionary:
	for a in ANIMATIONS:
		if a.id == anim_id:
			return a
	return {}

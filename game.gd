extends Node3D

const LANES := [-2.2, 0.0, 2.2]
const PLAYER_Z := 5.0
const SPAWN_Z := -38.0
const DESPAWN_Z := 12.0

var player: CharacterBody3D
var camera: Camera3D
var world_root: Node3D
var ui: CanvasLayer
var title_label: Label
var info_label: Label
var score_label: Label
var message_label: Label
var lane := 1
var speed := 15.0
var score := 0.0
var coins := 0
var running := false
var jumping := false
var sliding := false
var vertical_velocity := 0.0
var swipe_start := Vector2.ZERO
var spawn_timer := 0.0
var slide_timer := 0.0
var jump_cooldown := 0.0
var objects: Array[Node3D] = []

func _ready() -> void:
    _build_world()
    _build_player()
    _build_ui()
    _show_title()

func _build_world() -> void:
    world_root = Node3D.new()
    add_child(world_root)
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.035, 0.055, 0.09)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.65, 0.72, 0.9)
    environment.ambient_light_energy = 0.8
    env.environment = environment
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.4
    add_child(sun)
    _make_box(Vector3(0, -0.35, -13), Vector3(8, 0.5, 60), Color(0.12, 0.16, 0.2), world_root)
    for x in [-1.1, 1.1]:
        _make_box(Vector3(x, -0.08, -13), Vector3(0.055, 0.03, 60), Color(0.3, 0.75, 0.95), world_root)
    for side in [-1, 1]:
        _make_box(Vector3(side * 4.3, 0.2, -13), Vector3(0.5, 0.8, 60), Color(0.08, 0.24, 0.23), world_root)
    camera = Camera3D.new()
    camera.position = Vector3(0, 6.2, 11.5)
    camera.rotation_degrees = Vector3(-18, 0, 0)
    camera.current = true
    add_child(camera)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.position = Vector3(0, 0.9, PLAYER_Z)
    add_child(player)
    var body := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.42
    mesh.height = 1.5
    body.mesh = mesh
    body.name = "RunnerBody"
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12, 0.75, 0.95)
    mat.metallic = 0.2
    body.material_override = mat
    player.add_child(body)
    var collider := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.42
    shape.height = 1.5
    collider.shape = shape
    player.add_child(collider)

func _build_ui() -> void:
    ui = CanvasLayer.new()
    add_child(ui)
    title_label = _label("TRAMINO FOR DOMINICAN MEMBERS", 34, Vector2(24, 210), Vector2(672, 100))
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ui.add_child(title_label)
    info_label = _label("A new endless-running adventure\n\nSwipe or use arrow keys to move\nCollect coins. Avoid obstacles.", 24, Vector2(45, 350), Vector2(630, 180))
    info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ui.add_child(info_label)
    message_label = _label("TAP TO START", 30, Vector2(80, 790), Vector2(560, 70))
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ui.add_child(message_label)
    score_label = _label("SCORE 0     COINS 0", 25, Vector2(24, 30), Vector2(672, 55))
    score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    score_label.visible = false
    ui.add_child(score_label)

func _label(text_value: String, size: int, pos: Vector2, dimensions: Vector2) -> Label:
    var label := Label.new()
    label.text = text_value
    label.position = pos
    label.size = dimensions
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", Color(0.93, 0.97, 1.0))
    return label

func _show_title() -> void:
    running = false
    title_label.visible = true
    info_label.visible = true
    message_label.visible = true
    message_label.text = "TAP TO START"
    score_label.visible = false

func _start_game() -> void:
    for item in objects:
        if is_instance_valid(item):
            item.queue_free()
    objects.clear()
    lane = 1
    player.position = Vector3(0, 0.9, PLAYER_Z)
    player.scale = Vector3.ONE
    score = 0
    coins = 0
    speed = 15.0
    spawn_timer = 0.5
    jumping = false
    sliding = false
    running = true
    title_label.visible = false
    info_label.visible = false
    message_label.visible = false
    score_label.visible = true
    _update_score()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            swipe_start = event.position
            if not running:
                _start_game()
        else:
            var delta := event.position - swipe_start
            if running and delta.length() > 35:
                if abs(delta.x) > abs(delta.y):
                    _change_lane(sign(delta.x))
                elif delta.y < 0:
                    _jump()
                else:
                    _slide()
    elif event is InputEventMouseButton and event.pressed and not running:
        _start_game()
    elif event is InputEventKey and event.pressed:
        if not running and event.keycode == KEY_ENTER:
            _start_game()
        elif running:
            if event.keycode in [KEY_LEFT, KEY_A]:
                _change_lane(-1)
            elif event.keycode in [KEY_RIGHT, KEY_D]:
                _change_lane(1)
            elif event.keycode in [KEY_UP, KEY_SPACE, KEY_W]:
                _jump()
            elif event.keycode in [KEY_DOWN, KEY_S]:
                _slide()

func _change_lane(direction: float) -> void:
    lane = clampi(lane + int(direction), 0, 2)

func _jump() -> void:
    if not jumping and player.position.y <= 0.95:
        jumping = true
        vertical_velocity = 9.0

func _slide() -> void:
    if not sliding:
        sliding = true
        slide_timer = 0.65
        player.scale = Vector3(1, 0.55, 1)

func _process(delta: float) -> void:
    if not running:
        return
    score += delta * speed
    speed = minf(speed + delta * 0.12, 28.0)
    spawn_timer -= delta
    if spawn_timer <= 0:
        _spawn_object()
        spawn_timer = randf_range(0.8, 1.35)
    player.position.x = lerpf(player.position.x, LANES[lane], delta * 12.0)
    if jumping:
        vertical_velocity -= 22.0 * delta
        player.position.y += vertical_velocity * delta
        if player.position.y <= 0.9:
            player.position.y = 0.9
            jumping = false
            vertical_velocity = 0
    if sliding:
        slide_timer -= delta
        if slide_timer <= 0:
            sliding = false
            player.scale = Vector3.ONE
    for item in objects.duplicate():
        item.position.z += speed * delta
        if item.position.z > DESPAWN_Z:
            objects.erase(item)
            item.queue_free()
            continue
        if abs(item.position.z - PLAYER_Z) < 0.8 and abs(item.position.x - player.position.x) < 0.8:
            if item.is_in_group("coin"):
                coins += 1
                objects.erase(item)
                item.queue_free()
            elif not (jumping and item.is_in_group("low")) and not (sliding and item.is_in_group("high")):
                _game_over()
    _update_score()

func _spawn_object() -> void:
    var lane_index := randi_range(0, 2)
    if randf() < 0.28:
        var coin := _make_box(Vector3(LANES[lane_index], 1.1, SPAWN_Z), Vector3(0.48, 0.48, 0.18), Color(1.0, 0.78, 0.12), world_root)
        coin.add_to_group("coin")
        objects.append(coin)
    else:
        var low := randf() < 0.5
        var obstacle := _make_box(Vector3(LANES[lane_index], 0.7 if low else 1.5, SPAWN_Z), Vector3(1.1, 1.3 if low else 0.5, 0.8), Color(0.95, 0.25, 0.22) if low else Color(0.65, 0.25, 0.95), world_root)
        obstacle.add_to_group("low" if low else "high")
        objects.append(obstacle)

func _make_box(pos: Vector3, dimensions: Vector3, tint: Color, parent: Node3D) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    node.mesh = box
    node.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.75
    node.material_override = material
    parent.add_child(node)
    return node

func _update_score() -> void:
    score_label.text = "SCORE %d     COINS %d" % [int(score), coins]

func _game_over() -> void:
    running = false
    title_label.visible = true
    title_label.text = "TRAMINO RUN OVER"
    info_label.visible = true
    info_label.text = "Score: %d     Coins: %d\nSwipe or tap to play again." % [int(score), coins]
    message_label.visible = true
    message_label.text = "TAP TO RESTART"
    score_label.visible = false

extends Node
# Sonido (Autoload): reproduce la música de fondo y los efectos del juego.
# La música sale por el bus "Musica" y los efectos por el bus "Efectos".

const EFECTOS := {
	"cristal": preload("res://audio/cristal.wav"),
	"eco": preload("res://audio/eco.wav"),
	"salto": preload("res://audio/salto.wav"),
	"disparo": preload("res://audio/disparo.wav"),
	"impacto": preload("res://audio/impacto.wav"),
	"golpe": preload("res://audio/golpe.wav"),
	"sombra": preload("res://audio/sombra.wav"),
	"compra": preload("res://audio/compra.wav"),
	"error": preload("res://audio/error.wav"),
	"portal": preload("res://audio/portal.wav"),
	"vida": preload("res://audio/vida.wav"),
	"boton": preload("res://audio/boton.wav"),
	# Penumbra 2.0: sonidos de las armas, generados para el proyecto
	"pistola": preload("res://audio/pistola.wav"),
	"rifle": preload("res://audio/rifle.wav"),
	"escopeta": preload("res://audio/escopeta.wav"),
	"francotirador": preload("res://audio/francotirador.wav"),
	"vacio": preload("res://audio/vacio.wav"),
	"recarga": preload("res://audio/recarga.wav"),
	"caja": preload("res://audio/caja.wav"),
}

var musica: AudioStreamPlayer
var canales: Array[AudioStreamPlayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # suena también en pausa y en los menús
	musica = AudioStreamPlayer.new()
	musica.bus = "Musica"
	add_child(musica)
	for i in 16:  # canales para que varios efectos suenen al mismo tiempo
		var canal := AudioStreamPlayer.new()
		canal.bus = "Efectos"
		add_child(canal)
		canales.append(canal)


func reproducir(nombre: String, variar_tono := true) -> void:
	for canal in canales:
		if not canal.playing:
			canal.stream = EFECTOS[nombre]
			canal.pitch_scale = randf_range(0.92, 1.08) if variar_tono else 1.0
			canal.play()
			return


func reproducir_musica(pista: AudioStreamWAV) -> void:
	if musica.stream == pista and musica.playing:
		return
	# La pista se repite sin fin desde el inicio hasta el final
	pista.loop_mode = AudioStreamWAV.LOOP_FORWARD
	pista.loop_begin = 0
	pista.loop_end = int(pista.get_length() * pista.mix_rate)
	musica.stream = pista
	musica.volume_db = -30.0
	musica.play()
	create_tween().tween_property(musica, "volume_db", -6.0, 1.5)

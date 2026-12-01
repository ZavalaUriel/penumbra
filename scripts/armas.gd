class_name Armas
extends RefCounted
# Datos de las armas de Penumbra (versión 2.0).
#  dano:        daño de cada bala (una Sombra común aguanta 4)
#  cadencia:    segundos entre disparos
#  automatica:  si dispara mientras se mantiene el botón
#  cargador:    balas por cargador
#  reserva_max: máximo de balas de reserva que se pueden cargar
#  recarga:     segundos que tarda en recargar
#  balas:       proyectiles por disparo (la escopeta dispara perdigones)
#  disp_cadera / disp_mira: dispersión en grados sin apuntar y apuntando
#  alcance:     metros
#  zoom:        campo de visión de la cámara al apuntar
#  municion:    tipo de munición que usa (las cajas de munición son de un tipo)
#  modelo, escala, mano: modelo 3D (Quaternius, CC0), su escala y si se toma con 1 o 2 manos

const ORDEN := ["pistola", "revolver", "escopeta", "subfusil", "rifle", "francotirador"]

const DATOS := {
	"pistola": {"nombre": "Pistola", "dano": 1, "cadencia": 0.26, "automatica": false,
		"cargador": 12, "reserva_max": 96, "recarga": 1.1, "balas": 1, "disp_cadera": 2.5,
		"disp_mira": 0.4, "alcance": 60.0, "zoom": 55.0, "municion": "ligera",
		"modelo": "res://modelos/armas/Pistol_1.fbx", "escala": 0.13, "mano": 1},
	"revolver": {"nombre": "Revólver", "dano": 3, "cadencia": 0.55, "automatica": false,
		"cargador": 6, "reserva_max": 36, "recarga": 1.8, "balas": 1, "disp_cadera": 2.0,
		"disp_mira": 0.25, "alcance": 70.0, "zoom": 50.0, "municion": "magnum",
		"modelo": "res://modelos/armas/Revolver_1.fbx", "escala": 0.14, "mano": 1},
	"escopeta": {"nombre": "Escopeta", "dano": 1, "cadencia": 0.85, "automatica": false,
		"cargador": 6, "reserva_max": 30, "recarga": 2.0, "balas": 7, "disp_cadera": 8.0,
		"disp_mira": 5.0, "alcance": 22.0, "zoom": 60.0, "municion": "cartuchos",
		"modelo": "res://modelos/armas/Shotgun_1.fbx", "escala": 0.19, "mano": 2},
	"subfusil": {"nombre": "Subfusil", "dano": 1, "cadencia": 0.09, "automatica": true,
		"cargador": 30, "reserva_max": 150, "recarga": 1.6, "balas": 1, "disp_cadera": 4.5,
		"disp_mira": 1.6, "alcance": 45.0, "zoom": 55.0, "municion": "ligera",
		"modelo": "res://modelos/armas/SubmachineGun_1.fbx", "escala": 0.2, "mano": 2},
	"rifle": {"nombre": "Rifle de asalto", "dano": 2, "cadencia": 0.13, "automatica": true,
		"cargador": 25, "reserva_max": 125, "recarga": 1.9, "balas": 1, "disp_cadera": 3.5,
		"disp_mira": 0.7, "alcance": 80.0, "zoom": 45.0, "municion": "rifle",
		"modelo": "res://modelos/armas/AssaultRifle_1.fbx", "escala": 0.27, "mano": 2},
	"francotirador": {"nombre": "Francotirador", "dano": 8, "cadencia": 1.2, "automatica": false,
		"cargador": 5, "reserva_max": 20, "recarga": 2.4, "balas": 1, "disp_cadera": 6.0,
		"disp_mira": 0.0, "alcance": 120.0, "zoom": 22.0, "municion": "rifle",
		"modelo": "res://modelos/armas/SniperRifle_1.fbx", "escala": 0.16, "mano": 2},
}

# Nombre visible de cada tipo de munición, cuántas balas trae una caja y el máximo de reserva
const MUNICIONES := {
	"ligera": {"nombre": "Munición ligera", "caja": 24, "max": 150},
	"magnum": {"nombre": "Balas magnum", "caja": 6, "max": 36},
	"cartuchos": {"nombre": "Cartuchos", "caja": 6, "max": 30},
	"rifle": {"nombre": "Munición de rifle", "caja": 20, "max": 125},
}


static func dato(arma: String, clave: String) -> Variant:
	return DATOS[arma][clave]

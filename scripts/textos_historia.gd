class_name TextosHistoria
extends RefCounted
# Guion de las escenas de historia de Penumbra (versión 2.0).
# Cada diapositiva indica el texto, quién habla (vacío = narrador), qué se ve en
# el escenario 3D de fondo y, si aplica, un título grande.
# Escenarios: reino, aurora, velara, sombras, dormida, despertar, bosque, ciudadela, final.

const ESCENAS := {
	"intro": [
		{"escena": "reino", "titulo": "Penumbra",
			"texto": "Hace mucho tiempo, el reino de Alba vivía bajo una luz que nunca se apagaba: la Aurora Eterna."},
		{"escena": "aurora",
			"texto": "La protegían los cazadores de la Guardia del Alba. La más joven de ellos se llamaba Aurora."},
		{"escena": "velara",
			"texto": "Su maestra, Velara, había perdido a su familia en el último eclipse. Desde entonces temía que la luz se agotara..."},
		{"escena": "velara",
			"texto": "...y una noche decidió guardarla solo para ella. Su miedo se volvió sombra, y la sombra la convirtió en la Matriarca."},
		{"escena": "sombras",
			"texto": "La Matriarca devoró los recuerdos del reino. Los cazadores que intentaron detenerla se volvieron Sombras sin nombre."},
		{"escena": "dormida",
			"texto": "Aurora cayó en un sueño profundo. Los recuerdos de su gente se rompieron en fragmentos de luz: los Ecos."},
		{"escena": "despertar", "quien": "Nix",
			"texto": "Despierta, cazadora. Soy Nix, el último espíritu del amanecer. Todavía podemos devolverle la luz a Alba."},
		{"escena": "despertar", "titulo": "Capítulo 1\nRuinas del Amanecer", "texto": ""},
	],
	"interludio_bosque": [
		{"escena": "aurora",
			"texto": "Los cinco Ecos de las ruinas encendieron de nuevo la llama del santuario."},
		{"escena": "velara",
			"texto": "En ellos, Aurora vio a Velara enseñándole a disparar: «Cada bala es una promesa. No la desperdicies»."},
		{"escena": "bosque", "quien": "Nix",
			"texto": "La Matriarca ya sabe que despertaste. Sus Sombras más fuertes nos esperan en el Bosque Susurrante."},
		{"escena": "bosque", "quien": "Aurora",
			"texto": "Entonces iremos por el bosque. Si los árboles todavía recuerdan a mi gente, yo también puedo hacerlo."},
		{"escena": "bosque", "titulo": "Capítulo 2\nBosque Susurrante", "texto": ""},
	],
	"interludio_corazon": [
		{"escena": "bosque",
			"texto": "Cuando la Sombra Mayor cayó, el bosque volvió a susurrar los nombres de los aldeanos."},
		{"escena": "ciudadela",
			"texto": "Con el Amuleto de Doble Salto, Aurora llegó al Corazón de la Sombra: la ciudadela donde la Matriarca guarda la última luz."},
		{"escena": "ciudadela", "quien": "Nix",
			"texto": "Ahí dentro el aire pesa. Revisa tu munición antes de entrar: no habrá vuelta atrás."},
		{"escena": "aurora", "quien": "Aurora",
			"texto": "Si todavía queda algo de mi maestra en esa oscuridad... voy a encontrarlo."},
		{"escena": "ciudadela", "titulo": "Capítulo 3\nCorazón de la Sombra", "texto": ""},
	],
	"epilogo": [
		{"escena": "velara",
			"texto": "Cuando la Matriarca cayó, el último Eco brilló en las manos de Aurora. Era el recuerdo de Velara."},
		{"escena": "velara", "quien": "Velara",
			"texto": "Quise proteger la luz encerrándola... y solo conseguí que todos la perdieran. Perdóname, Aurora."},
		{"escena": "final", "quien": "Aurora",
			"texto": "La luz no se toma, se comparte. Tú me lo enseñaste, maestra."},
		{"escena": "final",
			"texto": "La Aurora Eterna volvió a encenderse sobre Alba. Las Sombras recuperaron sus nombres y los aldeanos, sus recuerdos."},
		{"escena": "final", "quien": "Nix",
			"texto": "Descansa, cazadora. Esta vez, el amanecer es de todos."},
		{"escena": "final", "titulo": "Fin", "texto": "Gracias por jugar «Penumbra»."},
	],
}

# Recuerdos que Aurora recupera al tomar cada Eco, por capítulo
const RECUERDOS_RUINAS := [
	"Un mercado lleno de faroles: la gente de Alba celebraba cada amanecer con música.",
	"Una niña te regalaba flores en la puerta del santuario. Se llamaba Lía.",
	"Velara te enseñaba a disparar en el patio del santuario: «Cada bala es una promesa».",
	"El día que entraste a la Guardia del Alba, todo el reino cantó tu nombre.",
	"La última noche, Velara miraba el cielo con miedo... y tú no le preguntaste por qué.",
]
const RECUERDOS_BOSQUE := [
	"Los leñadores colgaban lámparas en los árboles para guiar a los viajeros perdidos.",
	"Antes de ser espíritu, Nix era un zorro pequeño que dormía en tu ventana.",
	"Los hongos del bosque brillaban porque la Aurora Eterna los alimentaba de noche.",
	"Velara plantó el árbol más viejo del bosque el día que tú naciste.",
	"Una voz entre las ramas: «Si la luz se apaga, nadie sufrirá por perderla»... era Velara.",
]
const RECUERDOS_CORAZON := [
	"La ciudadela era una biblioteca de luz: ahí se guardaban los recuerdos más valiosos del reino.",
	"Velara perdió a su familia en el último eclipse. Nunca volvió a dormir con la luz apagada.",
	"Un juramento grabado en el muro: «Protegeré la luz aunque tenga que quedarme sola».",
]
const RECUERDO_FINAL := "Velara sonríe y te entrega su viejo revólver: «Ahora te toca a ti, Aurora. Cuida la luz... y compártela»."

# Übungsposten in der Welt: Hier macht man die Kurse (Fenster LessonPanel). Jeder Posten kann alle Themen, sein eigenes
# steht zuerst da.
# Ob man wirklich hier steht, prüft der Server (Server.request_lesson).
class_name LessonPost
extends StaticBody3D

const GROUP: StringName = &"lesson_posts"

## Kennung aus LessonData.TOPICS.
@export var topic: String = "erste_hilfe"


func _ready() -> void:
	add_to_group(GROUP)


func _on_interactable_interacted(user: Node3D) -> void:
	if user is Player:
		Events.lessons_requested.emit(topic)

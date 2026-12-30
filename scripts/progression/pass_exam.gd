# Unterschriften im Pfadi-Pass (E-157): Welche Wissensfragen nimmt eine Figur jetzt ab?
# Gefragt wird nur, was für ein Abzeichen der eigenen Stufe noch fehlt. Reine Rechnung: Server und Anzeige rechnen gleich.
class_name PassExam
extends RefCounted


## Alle offenen Fragen dieser Stufe, die npc_id abnimmt («» = egal wer). Reihenfolge wie im Album.
static func open_questions(progression: Progression, npc_id: String = "") -> Array[KnowledgeData]:
	var result: Array[KnowledgeData] = []
	for badge: BadgeData in GameData.get_all_badges():
		if badge.stage.is_empty() or not progression.is_stage_open(badge.stage) or progression.has_badge(badge.id):
			continue
		for task: BadgeTask in badge.tasks:
			var knowledge: KnowledgeData = GameData.get_knowledge(task.question_id()) if not task.question_id().is_empty() else null
			if knowledge != null and progression.get_stat(task.stat) < task.amount and not result.has(knowledge) \
					and (npc_id.is_empty() or knowledge.examiner == npc_id):
				result.append(knowledge)
	return result


## Figur, die eine Frage abnimmt (null = es gibt sie nicht).
static func examiner_of(knowledge: KnowledgeData) -> NpcData:
	return GameData.get_npc(knowledge.examiner)

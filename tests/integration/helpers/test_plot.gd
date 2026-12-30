# Hilfe für Tests: stellt ein kleines, leeres Grundstück in die Welt, ohne Kosten und ohne Prüfung des Bauplatzes.
# Benutzung: const TestPlot = preload("res://tests/integration/helpers/test_plot.gd")
extends RefCounted


## at: Mitte des Grundstücks. cells: Kantenlänge in Feldern zu 2 m. kind: Eigenheim oder Pfadiheim.
static func place(tree: SceneTree, owner_text: String, at: Vector3, cells: int = 4, stage: int = 1,
		building_id: String = "grundstueck_eigenheim") -> HomePlot:
	var world := tree.get_first_node_in_group(GameWorld.GROUP) as GameWorld
	var container := tree.get_first_node_in_group(BuildRules.CONTAINER_GROUP) as Node3D
	var plot := Server._spawn_building(container, GameData.get_building(building_id),
		Transform3D(Basis(), world.ground_position(at)), Uuid.v4(), owner_text) as HomePlot
	plot.set_project({"stage": stage, "cells": cells, "rooms": {}, "store": {}, "name": "Test", "village": "", "path": []})
	return plot

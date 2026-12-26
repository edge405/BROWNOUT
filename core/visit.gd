class_name Visit
extends RefCounted
## One person, or one thing, at the window. Plain facts; no nodes.

var index := 0
var person := ""
var tell := ""            ## "" means human. Otherwise a key of Nights.TELLS.
var style := "wrong"      ## How a third hand looks.
var latent := false       ## The third hand arrives only after the player looks away.
var hides_hands := false  ## Hands stay under the counter until asked.
var order: Array[String] = []
var patience := 40.0
var side := 1.0
var finale := false

func is_human() -> bool:
	return tell == ""

func is_wet() -> bool:
	return tell != "dry"

func pays_with_leaves() -> bool:
	return tell == "leaf"

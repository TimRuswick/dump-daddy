class_name Receipt
extends RefCounted
## What a delivery paid, line by line.

enum Rating { FRESH, RIPE, ROTTEN }

const RATING_KEYS: Array[String] = ["RATING_FRESH", "RATING_RIPE", "RATING_ROTTEN"]

var job: JobDef
var pieces: int = 0
var rating: Rating = Rating.FRESH
## Pay for the pieces, with chain bonuses.
var load_pay: int = 0
## Added or taken by the rating.
var rating_pay: int = 0
## Taken for broken goods and for smashing up Snob Hill. Both are positive numbers.
var broken: int = 0
var fines: int = 0
var total: int = 0
## Seconds back on the clock.
var seconds: float = 0.0

; MultiZenoTravel as a numeric planning domain with clocks (PDDL 2.1 level 1, linear numeric planning).
;
; The temporal domain (solver, pddl/multi-zeno-travel.pddl) with time made explicit:
; every plane and every person has a clock, zero at the start. A plane's clock is the time at which it
; is free at its current city; a person's clock is the time from which it is waiting at its city.
;   fly        adds the flight time to the plane's clock (the cost as in the temporal domain);
;   debark     sets the person's clock to the plane's;
;   board-now  for a plane whose clock is not earlier than the person's;
;   board-wait for a plane that arrived first: it waits, its clock becomes the person's.
; Planes never share a resource other than the people they carry, so these clocks give every action
; the earliest start the temporal domain allows. The problem sets (horizon) to a makespan M and fly
; may only land by then, so every clock stays <= M (and the state space is finite: without the bound,
; zero-cost flights between the hubs would let a clock grow for ever at no cost). The least total cost
; of a plan is then the least cost of a temporal plan of makespan <= M.
; That claim is what experiments/b4-numeric-spike tests; it is not proved here.

(define (domain multi-zeno-clock)
  (:requirements :typing :numeric-fluents :negative-preconditions :action-costs)
  (:types city locatable - object
          aircraft person - locatable)

  (:predicates
    (at ?x - locatable ?c - city)
    (in ?p - person ?a - aircraft)
    (libre ?a - aircraft)
    (route ?from ?to - city))

  (:functions
    (timeTerre ?from ?to - city)
    (citythreat ?c - city)
    (clock ?a - aircraft)
    (pclock ?p - person)
    (horizon)
    (total-cost))

  (:action board-now
    :parameters (?p - person ?a - aircraft ?c - city)
    :precondition (and (at ?p ?c) (at ?a ?c) (libre ?a) (>= (clock ?a) (pclock ?p)))
    :effect (and (not (at ?p ?c)) (in ?p ?a) (not (libre ?a))))

  (:action board-wait
    :parameters (?p - person ?a - aircraft ?c - city)
    :precondition (and (at ?p ?c) (at ?a ?c) (libre ?a) (> (pclock ?p) (clock ?a)))
    :effect (and (not (at ?p ?c)) (in ?p ?a) (not (libre ?a)) (assign (clock ?a) (pclock ?p))))

  (:action debark
    :parameters (?p - person ?a - aircraft ?c - city)
    :precondition (and (in ?p ?a) (at ?a ?c))
    :effect (and (not (in ?p ?a)) (libre ?a) (at ?p ?c) (assign (pclock ?p) (clock ?a))))

  (:action fly
    :parameters (?a - aircraft ?from ?to - city)
    :precondition (and (at ?a ?from) (route ?from ?to)
                       (<= (+ (clock ?a) (timeTerre ?from ?to)) (horizon)))
    :effect (and (not (at ?a ?from)) (at ?a ?to)
                 (increase (clock ?a) (timeTerre ?from ?to))
                 (increase (total-cost) (citythreat ?to)))))

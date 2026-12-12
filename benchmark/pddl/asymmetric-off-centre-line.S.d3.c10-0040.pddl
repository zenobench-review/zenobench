(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 - person
            city0 city1 city2 city3 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 10)
         (= (citythreat city2) 0)
         (= (citythreat city3) 0)
         
; city1
         (= (timeTerre city0 city1) 1472)
         (route city0 city1)
         (= (timeTerre city1 city0) 1472)
         (route city1 city0)
         (= (timeTerre city3 city1) 2273)
         (route city3 city1)
         (= (timeTerre city1 city3) 2273)
         (route city1 city3)
         (= (timeTerre city1 city2) 1397)
         (route city1 city2)
         
; city2
         (= (timeTerre city0 city2) 2671)
         (route city0 city2)
         (= (timeTerre city2 city0) 2671)
         (route city2 city0)
         (= (timeTerre city3 city2) 3184)
         (route city3 city2)
         (= (timeTerre city2 city3) 3184)
         (route city2 city3)
         (= (timeTerre city2 city1) 1397)
         (route city2 city1)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         
)
(:goal (and 
         (at person1 city3)
         (at person2 city3)
         (at person3 city3)
         (at person4 city3)
         (at person5 city3)
         (at plane1 city3)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 1472 2671 
; Durations (C_G side) : 
; 2273 3184 
; Costs : 
; 10 0 
; Central flights : 
; 0 1397 
; 1397 0 
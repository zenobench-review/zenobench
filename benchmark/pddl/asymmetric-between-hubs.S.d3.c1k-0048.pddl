(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 135)
         (= (citythreat city2) 887)
         (= (citythreat city3) 0)
         
; city1
         (= (timeTerre city0 city1) 2504)
         (route city0 city1)
         (= (timeTerre city1 city0) 2504)
         (route city1 city0)
         (= (timeTerre city3 city1) 1172)
         (route city3 city1)
         (= (timeTerre city1 city3) 1172)
         (route city1 city3)
         (= (timeTerre city1 city2) 1549)
         (route city1 city2)
         
; city2
         (= (timeTerre city0 city2) 1153)
         (route city0 city2)
         (= (timeTerre city2 city0) 1153)
         (route city2 city0)
         (= (timeTerre city3 city2) 2389)
         (route city3 city2)
         (= (timeTerre city2 city3) 2389)
         (route city2 city3)
         (= (timeTerre city2 city1) 1549)
         (route city2 city1)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
; person init
         (at person1 city0)
         (at person2 city0)
         
)
(:goal (and 
         (at person1 city3)
         (at person2 city3)
         (at plane1 city3)
         (at plane2 city3)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 2504 1153 
; Durations (C_G side) : 
; 1172 2389 
; Costs : 
; 135 887 
; Central flights : 
; 0 1549 
; 1549 0 
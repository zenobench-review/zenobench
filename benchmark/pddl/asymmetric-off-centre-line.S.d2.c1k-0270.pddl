(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 474)
         (= (citythreat city2) 19)
         (= (citythreat city3) 3)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 102)
         (route city0 city1)
         (= (timeTerre city1 city0) 102)
         (route city1 city0)
         (= (timeTerre city4 city1) 201)
         (route city4 city1)
         (= (timeTerre city1 city4) 201)
         (route city1 city4)
         (= (timeTerre city1 city2) 13)
         (route city1 city2)
         (= (timeTerre city1 city3) 190)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 105)
         (route city0 city2)
         (= (timeTerre city2 city0) 105)
         (route city2 city0)
         (= (timeTerre city4 city2) 203)
         (route city4 city2)
         (= (timeTerre city2 city4) 203)
         (route city2 city4)
         (= (timeTerre city2 city1) 13)
         (route city2 city1)
         (= (timeTerre city2 city3) 203)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 197)
         (route city0 city3)
         (= (timeTerre city3 city0) 197)
         (route city3 city0)
         (= (timeTerre city4 city3) 262)
         (route city4 city3)
         (= (timeTerre city3 city4) 262)
         (route city3 city4)
         (= (timeTerre city3 city1) 190)
         (route city3 city1)
         (= (timeTerre city3 city2) 203)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at plane1 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 102 105 197 
; Durations (C_G side) : 
; 201 203 262 
; Costs : 
; 474 19 3 
; Central flights : 
; 0 13 190 
; 13 0 203 
; 190 203 0 
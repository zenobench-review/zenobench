(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 1)
         (= (citythreat city2) 8)
         (= (citythreat city3) 8)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 387)
         (route city0 city1)
         (= (timeTerre city1 city0) 387)
         (route city1 city0)
         (= (timeTerre city4 city1) 188)
         (route city4 city1)
         (= (timeTerre city1 city4) 188)
         (route city1 city4)
         (= (timeTerre city1 city2) 21)
         (route city1 city2)
         (= (timeTerre city1 city3) 66)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 380)
         (route city0 city2)
         (= (timeTerre city2 city0) 380)
         (route city2 city0)
         (= (timeTerre city4 city2) 183)
         (route city4 city2)
         (= (timeTerre city2 city4) 183)
         (route city2 city4)
         (= (timeTerre city2 city1) 21)
         (route city2 city1)
         (= (timeTerre city2 city3) 85)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 385)
         (route city0 city3)
         (= (timeTerre city3 city0) 385)
         (route city3 city0)
         (= (timeTerre city4 city3) 188)
         (route city4 city3)
         (= (timeTerre city3 city4) 188)
         (route city3 city4)
         (= (timeTerre city3 city1) 66)
         (route city3 city1)
         (= (timeTerre city3 city2) 85)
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
; 387 380 385 
; Durations (C_G side) : 
; 188 183 188 
; Costs : 
; 1 8 8 
; Central flights : 
; 0 21 66 
; 21 0 85 
; 66 85 0 
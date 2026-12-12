(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 532)
         (= (citythreat city2) 983)
         (= (citythreat city3) 0)
         
; city1
         (= (timeTerre city0 city1) 3039)
         (route city0 city1)
         (= (timeTerre city1 city0) 3039)
         (route city1 city0)
         (= (timeTerre city3 city1) 3498)
         (route city3 city1)
         (= (timeTerre city1 city3) 3498)
         (route city1 city3)
         (= (timeTerre city1 city2) 2579)
         (route city1 city2)
         
; city2
         (= (timeTerre city0 city2) 1041)
         (route city0 city2)
         (= (timeTerre city2 city0) 1041)
         (route city2 city0)
         (= (timeTerre city3 city2) 2021)
         (route city3 city2)
         (= (timeTerre city2 city3) 2021)
         (route city2 city3)
         (= (timeTerre city2 city1) 2579)
         (route city2 city1)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         
)
(:goal (and 
         (at person1 city3)
         (at person2 city3)
         (at plane1 city3)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 3039 1041 
; Durations (C_G side) : 
; 3498 2021 
; Costs : 
; 532 983 
; Central flights : 
; 0 2579 
; 2579 0 
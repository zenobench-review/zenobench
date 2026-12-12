(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 - aircraft
            person1 person2 person3 person4 person5 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 472)
         (= (citythreat city2) 430)
         (= (citythreat city3) 376)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 1305)
         (route city0 city1)
         (= (timeTerre city1 city0) 1305)
         (route city1 city0)
         (= (timeTerre city4 city1) 2169)
         (route city4 city1)
         (= (timeTerre city1 city4) 2169)
         (route city1 city4)
         (= (timeTerre city1 city2) 2077)
         (route city1 city2)
         (= (timeTerre city1 city3) 2535)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 1591)
         (route city0 city2)
         (= (timeTerre city2 city0) 1591)
         (route city2 city0)
         (= (timeTerre city4 city2) 2352)
         (route city4 city2)
         (= (timeTerre city2 city4) 2352)
         (route city2 city4)
         (= (timeTerre city2 city1) 2077)
         (route city2 city1)
         (= (timeTerre city2 city3) 458)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 1969)
         (route city0 city3)
         (= (timeTerre city3 city0) 1969)
         (route city3 city0)
         (= (timeTerre city4 city3) 2622)
         (route city4 city3)
         (= (timeTerre city3 city4) 2622)
         (route city3 city4)
         (= (timeTerre city3 city1) 2535)
         (route city3 city1)
         (= (timeTerre city3 city2) 458)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (at plane5 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         (libre plane5)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at person3 city4)
         (at person4 city4)
         (at person5 city4)
         (at plane1 city4)
         (at plane2 city4)
         (at plane3 city4)
         (at plane4 city4)
         (at plane5 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 1305 1591 1969 
; Durations (C_G side) : 
; 2169 2352 2622 
; Costs : 
; 472 430 376 
; Central flights : 
; 0 2077 2535 
; 2077 0 458 
; 2535 458 0 
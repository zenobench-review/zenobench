(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 plane6 plane7 plane8 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 66)
         (= (citythreat city2) 64)
         (= (citythreat city3) 89)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 27)
         (route city0 city1)
         (= (timeTerre city1 city0) 27)
         (route city1 city0)
         (= (timeTerre city4 city1) 32)
         (route city4 city1)
         (= (timeTerre city1 city4) 32)
         (route city1 city4)
         (= (timeTerre city1 city2) 51)
         (route city1 city2)
         (= (timeTerre city1 city3) 19)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 28)
         (route city0 city2)
         (= (timeTerre city2 city0) 28)
         (route city2 city0)
         (= (timeTerre city4 city2) 33)
         (route city4 city2)
         (= (timeTerre city2 city4) 33)
         (route city2 city4)
         (= (timeTerre city2 city1) 51)
         (route city2 city1)
         (= (timeTerre city2 city3) 32)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 12)
         (route city0 city3)
         (= (timeTerre city3 city0) 12)
         (route city3 city0)
         (= (timeTerre city4 city3) 21)
         (route city4 city3)
         (= (timeTerre city3 city4) 21)
         (route city3 city4)
         (= (timeTerre city3 city1) 19)
         (route city3 city1)
         (= (timeTerre city3 city2) 32)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (at plane5 city0)
         (at plane6 city0)
         (at plane7 city0)
         (at plane8 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         (libre plane5)
         (libre plane6)
         (libre plane7)
         (libre plane8)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         (at person8 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at person3 city4)
         (at person4 city4)
         (at person5 city4)
         (at person6 city4)
         (at person7 city4)
         (at person8 city4)
         (at plane1 city4)
         (at plane2 city4)
         (at plane3 city4)
         (at plane4 city4)
         (at plane5 city4)
         (at plane6 city4)
         (at plane7 city4)
         (at plane8 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 27 28 12 
; Durations (C_G side) : 
; 32 33 21 
; Costs : 
; 66 64 89 
; Central flights : 
; 0 51 19 
; 51 0 32 
; 19 32 0 
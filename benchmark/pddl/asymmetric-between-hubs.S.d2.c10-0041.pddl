(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 person5 person6 person7 - person
            city0 city1 city2 city3 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 9)
         (= (citythreat city2) 9)
         (= (citythreat city3) 0)
         
; city1
         (= (timeTerre city0 city1) 126)
         (route city0 city1)
         (= (timeTerre city1 city0) 126)
         (route city1 city0)
         (= (timeTerre city3 city1) 178)
         (route city3 city1)
         (= (timeTerre city1 city3) 178)
         (route city1 city3)
         (= (timeTerre city1 city2) 41)
         (route city1 city2)
         
; city2
         (= (timeTerre city0 city2) 125)
         (route city0 city2)
         (= (timeTerre city2 city0) 125)
         (route city2 city0)
         (= (timeTerre city3 city2) 201)
         (route city3 city2)
         (= (timeTerre city2 city3) 201)
         (route city2 city3)
         (= (timeTerre city2 city1) 41)
         (route city2 city1)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         
)
(:goal (and 
         (at person1 city3)
         (at person2 city3)
         (at person3 city3)
         (at person4 city3)
         (at person5 city3)
         (at person6 city3)
         (at person7 city3)
         (at plane1 city3)
         (at plane2 city3)
         (at plane3 city3)
         (at plane4 city3)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 126 125 
; Durations (C_G side) : 
; 178 201 
; Costs : 
; 9 9 
; Central flights : 
; 0 41 
; 41 0 
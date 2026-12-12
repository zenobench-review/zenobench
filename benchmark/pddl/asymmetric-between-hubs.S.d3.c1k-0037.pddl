(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 person5 - person
            city0 city1 city2 city3 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 416)
         (= (citythreat city2) 140)
         (= (citythreat city3) 0)
         
; city1
         (= (timeTerre city0 city1) 2165)
         (route city0 city1)
         (= (timeTerre city1 city0) 2165)
         (route city1 city0)
         (= (timeTerre city3 city1) 1260)
         (route city3 city1)
         (= (timeTerre city1 city3) 1260)
         (route city1 city3)
         (= (timeTerre city1 city2) 2019)
         (route city1 city2)
         
; city2
         (= (timeTerre city0 city2) 1247)
         (route city0 city2)
         (= (timeTerre city2 city0) 1247)
         (route city2 city0)
         (= (timeTerre city3 city2) 2294)
         (route city3 city2)
         (= (timeTerre city2 city3) 2294)
         (route city2 city3)
         (= (timeTerre city2 city1) 2019)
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
         
)
(:goal (and 
         (at person1 city3)
         (at person2 city3)
         (at person3 city3)
         (at person4 city3)
         (at person5 city3)
         (at plane1 city3)
         (at plane2 city3)
         (at plane3 city3)
         (at plane4 city3)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 2165 1247 
; Durations (C_G side) : 
; 1260 2294 
; Costs : 
; 416 140 
; Central flights : 
; 0 2019 
; 2019 0 
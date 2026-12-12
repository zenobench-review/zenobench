(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 - aircraft
            person1 person2 person3 person4 person5 person6 person7 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 829)
         (= (citythreat city2) 476)
         (= (citythreat city3) 147)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 346)
         (route city0 city1)
         (= (timeTerre city1 city0) 346)
         (route city1 city0)
         (= (timeTerre city4 city1) 346)
         (route city4 city1)
         (= (timeTerre city1 city4) 346)
         (route city1 city4)
         (= (timeTerre city1 city2) 14)
         (route city1 city2)
         (= (timeTerre city1 city3) 53)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 332)
         (route city0 city2)
         (= (timeTerre city2 city0) 332)
         (route city2 city0)
         (= (timeTerre city4 city2) 332)
         (route city4 city2)
         (= (timeTerre city2 city4) 332)
         (route city2 city4)
         (= (timeTerre city2 city1) 14)
         (route city2 city1)
         (= (timeTerre city2 city3) 39)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 295)
         (route city0 city3)
         (= (timeTerre city3 city0) 295)
         (route city3 city0)
         (= (timeTerre city4 city3) 295)
         (route city4 city3)
         (= (timeTerre city3 city4) 295)
         (route city3 city4)
         (= (timeTerre city3 city1) 53)
         (route city3 city1)
         (= (timeTerre city3 city2) 39)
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
         (at person6 city0)
         (at person7 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at person3 city4)
         (at person4 city4)
         (at person5 city4)
         (at person6 city4)
         (at person7 city4)
         (at plane1 city4)
         (at plane2 city4)
         (at plane3 city4)
         (at plane4 city4)
         (at plane5 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 346 332 295 
; Costs : 
; 829 476 147 
; Central flights : 
; 0 14 53 
; 14 0 39 
; 53 39 0 
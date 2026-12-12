(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 plane5 - aircraft
            person1 person2 person3 person4 person5 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 111)
         (= (citythreat city2) 634)
         (= (citythreat city3) 607)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 37)
         (route city0 city1)
         (= (timeTerre city1 city0) 37)
         (route city1 city0)
         (= (timeTerre city4 city1) 37)
         (route city4 city1)
         (= (timeTerre city1 city4) 37)
         (route city1 city4)
         (= (timeTerre city1 city2) 48)
         (route city1 city2)
         (= (timeTerre city1 city3) 5)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 16)
         (route city0 city2)
         (= (timeTerre city2 city0) 16)
         (route city2 city0)
         (= (timeTerre city4 city2) 16)
         (route city4 city2)
         (= (timeTerre city2 city4) 16)
         (route city2 city4)
         (= (timeTerre city2 city1) 48)
         (route city2 city1)
         (= (timeTerre city2 city3) 43)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 33)
         (route city0 city3)
         (= (timeTerre city3 city0) 33)
         (route city3 city0)
         (= (timeTerre city4 city3) 33)
         (route city4 city3)
         (= (timeTerre city3 city4) 33)
         (route city3 city4)
         (= (timeTerre city3 city1) 5)
         (route city3 city1)
         (= (timeTerre city3 city2) 43)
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

; Durations : 
; 37 16 33 
; Costs : 
; 111 634 607 
; Central flights : 
; 0 48 5 
; 48 0 43 
; 5 43 0 